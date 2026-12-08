-- Annonces : nouveaux types (défi, challenge d'innovation, événement, partenariat, innovation, financement, collaboration),
-- « demander des corrections » par l'équipe, renvoi par l'organisateur, et historique des décisions.
-- Additif : les listes autorisées sont seulement élargies ; aucune annonce existante n'est modifiée.
-- Retour arrière : drop trigger trg_ann_history on contest_announcements ; drop function _ann_history(), ann_history(uuid), ann_request_changes(uuid, text),
--   ann_resubmit(uuid, jsonb, text, text) ; drop table contest_ann_history ; (les contraintes élargies peuvent rester).

alter table contest_announcements drop constraint if exists contest_announcements_kind_check;
alter table contest_announcements add constraint contest_announcements_kind_check
  check (kind in ('contest', 'scholarship', 'hackathon', 'call', 'internship', 'job', 'training',
                  'challenge', 'innovation_challenge', 'event', 'partnership', 'innovation', 'funding', 'collaboration'));
alter table contest_announcements drop constraint if exists contest_announcements_status_check;
alter table contest_announcements add constraint contest_announcements_status_check
  check (status in ('pending', 'published', 'rejected', 'closed', 'changes'));

-- La définition EN VIGUEUR d'ann_save est complétée sur place (échec si le motif a disparu).
do $patch$
declare v_def text := replace(pg_get_functiondef('public.ann_save(jsonb, uuid)'::regprocedure), chr(13), '');
  v_old text := $m$'job', 'training') then raise exception 'Type inconnu'$m$;
  v_new text := $m$'job', 'training', 'challenge', 'innovation_challenge', 'event', 'partnership', 'innovation', 'funding', 'collaboration') then raise exception 'Type inconnu'$m$;
begin
  if position(v_new in v_def) > 0 then return; end if;
  if position(v_old in v_def) = 0 then raise exception 'annonces : motif introuvable dans ann_save'; end if;
  execute replace(v_def, v_old, v_new);
end $patch$;

create table if not exists contest_ann_history (
  id bigint generated always as identity primary key,
  announcement_id uuid not null references contest_announcements(id) on delete cascade,
  actor_id uuid references profiles(id) on delete set null,
  action text not null check (action in ('submitted', 'approved', 'published', 'rejected', 'changes', 'resubmitted', 'closed')),
  note text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists contest_ann_history_announcement_id_idx on contest_ann_history (announcement_id, id);
create index if not exists contest_ann_history_actor_id_idx on contest_ann_history (actor_id);
alter table contest_ann_history enable row level security;
revoke all on contest_ann_history from anon, authenticated;

-- Chaque changement d'état est inscrit, quel que soit le chemin qui le provoque.
create or replace function _ann_history() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_action text;
begin
  if tg_op = 'INSERT' then v_action := 'submitted';
  elsif new.status is distinct from old.status then
    v_action := case new.status when 'published' then 'published' when 'rejected' then 'rejected' when 'closed' then 'closed' when 'changes' then 'changes'
                     else case when old.status in ('changes', 'rejected') then 'resubmitted' end end;
  elsif new.approved_at is not null and old.approved_at is null then v_action := 'approved';
  end if;
  if v_action is not null then
    insert into contest_ann_history (announcement_id, actor_id, action, note)
    values (new.id, (select id from profiles where id = auth.uid()), v_action,
            case when v_action in ('rejected', 'changes', 'approved', 'published') then coalesce(new.review_note, '') else '' end);
  end if;
  return null;
end $$;
revoke all on function _ann_history() from public, anon, authenticated;
drop trigger if exists trg_ann_history on contest_announcements;
create trigger trg_ann_history after insert or update of status, approved_at on contest_announcements for each row execute function _ann_history();

create or replace function ann_history(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_staff boolean := coalesce(current_role_name()::text, '') in ('admin', 'dept');
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into a from contest_announcements where id = p_id;
  if not found or not (a.poster_id = auth.uid() or (v_staff and _dept_visible(a.poster_id))) then raise exception 'Annonce introuvable'; end if;
  -- l'organisateur voit les décisions, pas le nom de la personne de l'équipe qui les a prises
  return coalesce((select jsonb_agg(jsonb_build_object('action', h.action, 'note', h.note, 'at', h.created_at,
                      'by', case when v_staff and h.actor_id is not null then display_name(h.actor_id) end) order by h.id)
                     from contest_ann_history h where h.announcement_id = p_id), '[]'::jsonb);
end $$;

create or replace function ann_request_changes(p_id uuid, p_note text) returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_note text := left(btrim(coalesce(p_note, '')), 500);
begin
  if coalesce(current_role_name()::text, '') not in ('admin', 'dept') then raise exception 'Réservé à l''équipe de la plateforme'; end if;
  perform _assert_active();
  select * into a from contest_announcements where id = p_id for update;
  if not found then raise exception 'Annonce introuvable'; end if;
  if not _dept_visible(a.poster_id) then raise exception 'Cette annonce ne relève pas de votre département : seule l''administration peut la décider'; end if;
  if a.status <> 'pending' or a.prize_status = 'held' then raise exception 'Cette annonce n''attend pas de décision'; end if;
  if char_length(v_note) < 10 then raise exception 'Dites ce qu''il faut corriger (10 caractères au moins)'; end if;
  update contest_announcements set status = 'changes', approved_at = null, verified = false, review_note = v_note where id = p_id;
  perform notify_user(a.poster_id, 'contest_review', 'Corrections demandées', left('« ' || a.title || ' » : ' || v_note, 400), jsonb_build_object('announcement', p_id));
  perform _h13_audit('Corrections demandées sur une annonce', 'id=' || p_id::text, 'Modération');
  return 'changes';
end $$;

-- Renvoi après corrections. Seuls les champs fournis changent ; le type et la récompense en argent restent ceux du dépôt.
create or replace function ann_resubmit(p_id uuid, p jsonb, p_path text default null, p_kind text default null) returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; r record; v_title text; v_url text; v_deadline date;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  perform _assert_active();
  select * into a from contest_announcements where id = p_id for update;
  if not found then raise exception 'Annonce introuvable'; end if;
  if a.poster_id <> auth.uid() then perform company_effective_owner(a.poster_id); end if;
  if a.status <> 'changes' then raise exception 'Aucune correction n''est demandée sur cette annonce'; end if;
  v_title := btrim(coalesce(p->>'title', a.title));
  v_url := btrim(coalesce(p->>'official_url', a.official_url));
  if char_length(v_title) not between 3 and 140 then raise exception 'Titre : 3 à 140 caractères'; end if;
  if v_url !~* '^https?://[^ ]+\.[^ ]+' then raise exception 'Indiquez le lien officiel (commençant par http)'; end if;
  begin
    v_deadline := case when p ? 'deadline' then nullif(p->>'deadline', '')::date else a.deadline end;
  exception when invalid_datetime_format or datetime_field_overflow then raise exception 'Date invalide : utilisez le format AAAA-MM-JJ';
  end;
  if v_deadline < current_date then raise exception 'La date limite doit être dans le futur'; end if;
  if p_path is not null then
    if coalesce(p_kind, '') not in ('image', 'video') then raise exception 'Ajoutez une image ou une vidéo à l''annonce'; end if;
    if split_part(p_path, '/', 1) <> auth.uid()::text or length(p_path) > 300 then raise exception 'Fichier invalide : déposez-le d''abord dans votre dossier'; end if;
  end if;
  update contest_announcements set title = v_title, official_url = v_url, deadline = v_deadline,
    description = left(coalesce(p->>'description', description), 4000), reward = left(coalesce(p->>'reward', reward), 200),
    media_path = coalesce(p_path, media_path), media_kind = case when p_path is null then media_kind else p_kind end,
    status = 'pending', review_note = null where id = p_id;
  for r in select id from profiles where role::text = 'admin' loop
    perform notify_user(r.id, 'contest_review', 'Annonce corrigée à revoir', '« ' || v_title || ' » a été renvoyée.', jsonb_build_object('announcement', p_id));
  end loop;
  return 'pending';
end $$;

revoke all on function ann_history(uuid), ann_request_changes(uuid, text), ann_resubmit(uuid, jsonb, text, text) from public, anon;
grant execute on function ann_history(uuid), ann_request_changes(uuid, text), ann_resubmit(uuid, jsonb, text, text) to authenticated;
