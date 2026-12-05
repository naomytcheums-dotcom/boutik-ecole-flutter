-- H14b · lot ORGA (1/2) : cycle de vie des besoins (F-017, F-019), objectif en nombre de personnes (F-020), médias d'un besoin (F-018), catégorie et filière.
--
-- Règles posées ici (aucune suppression de données ; tout est additif et rejouable) :
--  * Échéance dépassée : un besoin PUBLIÉ passe à « expired » (archivé, consultable, jamais supprimé) ; son auteur et les talents qui avaient proposé sont prévenus.
--    Le propriétaire ou un administrateur de l'organisation peut le republier avec une nouvelle date (need_reopen).
--  * Retrait : need_archive(…, 'withdraw') passe un besoin non attribué à « cancelled » (archive, motif « withdrawn » ou « deleted » pour un brouillon) ; les propositions en
--    attente sont déclinées avec un message aux auteurs (confirmation exigée s'il y en a) ; un besoin déjà attribué ne se retire pas ici (département) ; un besoin
--    collectif dont des personnes sont déjà retenues se CLÔTURE (need_archive(…, 'close') → « completed », motif « closed_by_owner »).
--  * Objectif : missions.target_count (1 à 10 000). Compteur « déjà atteints » = propositions acceptées. Avec target_count = 1 le circuit reste celui d'avant (jalons, accord).
--    Avec target_count > 1 (besoin collectif) l'acceptation retient une personne SANS jalon ni accord (aucune règle financière) ; à l'objectif, le besoin passe à
--    « completed » (motif « goal_reached ») et les propositions restantes sont déclinées avec message.
--  * Médias : table need_media + compartiment privé « need-media » (dépôt dans <uid>/…, lecture selon le besoin) ; liens https acceptés ; retrait = horodatage removed_at.
--  * Les seules fonctions existantes remplacées : decide_proposal (branche besoin collectif ajoutée, reste identique), propose_on_mission (refuse après l'échéance),
--    open_needs (catégorie, objectif, médias, échéance), my_missions et org_missions (n'affichent pas un besoin expiré ou collectif terminé comme une mission en cours).
--  * La contrainte missions_status_chk est ÉLARGIE (ajout de « expired » et « completed ») ; aucune valeur existante n'est modifiée.
-- Retour arrière : voir la fin du fichier.

-- ============================================================ 1. colonnes
alter table missions add column if not exists archived_at timestamptz;
alter table missions add column if not exists archive_reason text;
alter table missions add column if not exists target_count integer not null default 1;
alter table missions add column if not exists category text;
alter table missions add column if not exists filiere text;

do $mig$
begin
  if not exists (select 1 from pg_constraint where conname = 'missions_target_count_chk') then
    alter table missions add constraint missions_target_count_chk check (target_count between 1 and 10000);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'missions_archive_reason_chk') then
    alter table missions add constraint missions_archive_reason_chk check (archive_reason is null or archive_reason in ('deadline', 'withdrawn', 'deleted', 'goal_reached', 'closed_by_owner'));
  end if;
  if not exists (select 1 from pg_constraint where conname = 'missions_category_len_chk') then
    alter table missions add constraint missions_category_len_chk check (category is null or char_length(category) <= 80);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'missions_filiere_len_chk') then
    alter table missions add constraint missions_filiere_len_chk check (filiere is null or char_length(filiere) <= 120);
  end if;
  if not exists (select 1 from pg_constraint where conname = 'missions_status_chk' and pg_get_constraintdef(oid) like '%expired%') then
    alter table missions drop constraint if exists missions_status_chk;
    alter table missions add constraint missions_status_chk
      check (status in ('draft', 'published', 'assigned', 'in_progress', 'delivered', 'closed', 'cancelled', 'expired', 'completed'));
  end if;
end $mig$;

create index if not exists missions_open_deadline_idx on missions (deadline_date) where status = 'published';

-- « Catégorie : X » ajouté jadis en fin de description : lu tant que la colonne category n'est pas renseignée.
create or replace function _need_category(p_cat text, p_desc text) returns text
language sql immutable set search_path = public as $$
  select coalesce(nullif(btrim(coalesce(p_cat, '')), ''), nullif(btrim(coalesce(substring(p_desc from 'Catégorie : ([^\n]*)$'), '')), ''))
$$;

-- ============================================================ 2. médias d'un besoin
create table if not exists need_media (
  id uuid primary key default gen_random_uuid(),
  mission_id uuid not null references missions(id) on delete cascade,
  added_by uuid references profiles(id) on delete set null,
  kind text not null check (kind in ('image', 'video', 'slides', 'document', 'link')),
  path text not null check (char_length(path) between 5 and 400),
  name text not null default '' check (char_length(name) <= 160),
  mime text not null default '' check (char_length(mime) <= 120),
  size_bytes integer not null default 0 check (size_bytes >= 0),
  caption text not null default '' check (char_length(caption) <= 200),
  position smallint not null default 0,
  removed_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists need_media_mission_idx on need_media (mission_id) where removed_at is null;
create unique index if not exists need_media_path_idx on need_media (path) where kind <> 'link';

-- Qui voit les médias d'un besoin : l'organisation (propriétaire et équipe), les participants, et les talents / le département / l'administration tant qu'il est publié ou attribué.
create or replace function _need_media_visible(p_mission uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and exists (
    select 1 from missions m
    where m.id = p_mission
      and (m.client_id = auth.uid() or company_role_of(m.client_id) is not null or is_mission_participant(m.id)
           or (m.kind = 'besoin' and m.status in ('published', 'assigned', 'in_progress', 'delivered', 'closed', 'completed')
               and coalesce(current_role_name()::text, '') in ('student', 'dept', 'admin'))))
$$;
revoke all on function _need_media_visible(uuid) from public, anon;
grant execute on function _need_media_visible(uuid) to authenticated;

alter table need_media enable row level security;
revoke all on need_media from anon, authenticated;
grant select on need_media to authenticated;
drop policy if exists "médias de besoin : lecture selon le besoin" on need_media;
create policy "médias de besoin : lecture selon le besoin" on need_media for select to authenticated
  using (removed_at is null and _need_media_visible(mission_id));

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('need-media', 'need-media', false, 52428800,
        array['image/jpeg', 'image/png', 'image/webp', 'video/mp4', 'video/webm', 'video/quicktime', 'application/pdf',
              'application/vnd.ms-powerpoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
              'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/zip'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

create or replace function _need_media_readable(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (
    (storage.foldername(p_name))[1] = auth.uid()::text
    or coalesce(current_role_name()::text, '') = 'admin'
    or exists (select 1 from need_media x where x.path = p_name and x.removed_at is null and _need_media_visible(x.mission_id)))
$$;
revoke all on function _need_media_readable(text) from public, anon;
grant execute on function _need_media_readable(text) to authenticated;

drop policy if exists "médias de besoin : lecture" on storage.objects;
create policy "médias de besoin : lecture" on storage.objects for select to authenticated
  using (bucket_id = 'need-media' and _need_media_readable(name));
drop policy if exists "médias de besoin : dépôt dans son dossier" on storage.objects;
create policy "médias de besoin : dépôt dans son dossier" on storage.objects for insert to authenticated
  with check (bucket_id = 'need-media' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "médias de besoin : suppression dans son dossier" on storage.objects;
create policy "médias de besoin : suppression dans son dossier" on storage.objects for delete to authenticated
  using (bucket_id = 'need-media' and (storage.foldername(name))[1] = auth.uid()::text);

-- ============================================================ 3. expiration à l'échéance
-- Appelée par la tâche planifiée (toutes les heures, si pg_cron est actif) et, pour une organisation, à l'ouverture de « Mes besoins » (needs_overview).
-- L'échéance s'entend « jusqu'à la fin du jour indiqué » (heure du Cameroun, UTC+1).
create or replace function _needs_expire(p_owner uuid default null) returns integer
language plpgsql security definer set search_path = public as $$
declare r record; n integer := 0; v_today date := ((now() at time zone 'UTC') + interval '1 hour')::date;
begin
  for r in update missions set status = 'expired', archived_at = now(), archive_reason = 'deadline', updated_at = now()
           where kind = 'besoin' and status = 'published' and deadline_date is not null and deadline_date < v_today and (p_owner is null or client_id = p_owner)
           returning id, client_id, title, number loop
    insert into notifications (user_id, kind, title, body, data)
    values (r.client_id, 'mission', 'Besoin terminé', 'Le besoin « ' || coalesce(r.title, r.number) || ' » a atteint son échéance : il est archivé et reste consultable. Vous pouvez le republier avec une nouvelle date.',
            jsonb_build_object('mission_id', r.id));
    insert into notifications (user_id, kind, title, body, data)
    select p.author_id, 'mission', 'Besoin terminé', 'Le besoin « ' || coalesce(r.title, r.number) || ' » est arrivé à échéance : votre proposition est conservée s''il est republié.', jsonb_build_object('mission_id', r.id)
    from mission_proposals p where p.mission_id = r.id and p.status = 'submitted';
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function _needs_expire(uuid) from public, anon, authenticated;

create or replace function needs_expire_due() returns integer
language sql security definer set search_path = public as $$ select _needs_expire(null) $$;
revoke all on function needs_expire_due() from public, anon, authenticated;
grant execute on function needs_expire_due() to service_role;

do $cron$
begin
  create extension if not exists pg_cron;
  perform cron.schedule('needs-expire-due', '25 * * * *', 'select public.needs_expire_due()');
exception when others then
  raise notice 'pg_cron indisponible : needs_expire_due() doit être planifiée autrement ; en attendant, les besoins échus sont archivés à l''ouverture de « Mes besoins » et n''apparaissent plus dans la liste des talents (%).', sqlerrm;
end $cron$;

-- ============================================================ 4. lecture : un besoin en JSON, et « Mes besoins » de l'organisation
create or replace function _need_json(p_mission uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', m.id, 'number', m.number, 'title', coalesce(m.title, m.number), 'kind', m.kind, 'status', m.status, 'description', m.description,
    'budget_min', m.budget_min, 'budget_max', m.budget_max, 'deadline', m.deadline, 'deadline_date', m.deadline_date,
    'created_at', m.created_at, 'published_at', m.published_at, 'updated_at', m.updated_at, 'archived_at', m.archived_at, 'archive_reason', m.archive_reason,
    'category', _need_category(m.category, m.description), 'filiere', m.filiere, 'target_count', m.target_count,
    'reached', (select count(*)::int from mission_proposals p where p.mission_id = m.id and p.status = 'accepted'),
    'pending', (select count(*)::int from mission_proposals p where p.mission_id = m.id and p.status = 'submitted'),
    'proposals', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'amount', p.amount, 'delay_days', p.delay_days, 'message', p.message, 'status', p.status,
          'author_id', p.author_id, 'author_name', display_name(p.author_id), 'attempts', p.attempts, 'created_at', p.created_at) order by p.created_at desc)
        from mission_proposals p where p.mission_id = m.id), '[]'::jsonb),
    'milestones', coalesce((select jsonb_agg(jsonb_build_object('position', j.position, 'title', j.title, 'amount', j.amount, 'status', j.status, 'note', j.note,
          'proof_note', j.proof_note, 'pay_status', j.pay_status, 'pay_method', j.pay_method, 'pay_reference', j.pay_reference,
          'proof_files', coalesce((select jsonb_agg(jsonb_build_object('id', f.id, 'name', f.name, 'path', f.path)) from files f where f.id = any(j.proof_files)), '[]'::jsonb)) order by j.position)
        from mission_milestones j where j.mission_id = m.id), '[]'::jsonb),
    'media', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kind', x.kind, 'path', x.path, 'name', x.name, 'mime', x.mime, 'size_bytes', x.size_bytes, 'caption', x.caption)
          order by x.position, x.created_at) from need_media x where x.mission_id = m.id and x.removed_at is null), '[]'::jsonb))
  from missions m where m.id = p_mission
$$;
revoke all on function _need_json(uuid) from public, anon, authenticated;

-- Tous les besoins de l'organisation (ou de la personne), actifs ET archivés ; lecture ouverte à tous les rôles de l'équipe, décisions réservées au propriétaire et aux administrateurs.
create or replace function needs_overview(p_owner uuid default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_owner uuid; v_role text;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  v_owner := company_effective_owner(p_owner);
  v_role := company_role_of(v_owner);
  perform _needs_expire(v_owner);
  return jsonb_build_object('owner_id', v_owner, 'my_role', v_role, 'can_decide', v_role in ('owner', 'admin'),
    'needs', coalesce((select jsonb_agg(_need_json(x.id) order by x.updated_at desc)
                       from (select id, updated_at from missions where client_id = v_owner and kind = 'besoin' order by updated_at desc limit 200) x), '[]'::jsonb));
end $$;
revoke all on function needs_overview(uuid) from public, anon;
grant execute on function needs_overview(uuid) to authenticated;

-- ============================================================ 5. détails d'un besoin : catégorie, filière, objectif
create or replace function need_set_details(p_mission uuid, p_category text default null, p_filiere text default null, p_target integer default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; v_reached integer; v_cat text; v_fil text; v_target integer;
begin
  begin
    m := _mission_client_gate(p_mission, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Besoin introuvable';
  end;
  if m.kind <> 'besoin' or m.status not in ('draft', 'published') then raise exception 'Ce besoin n''est plus modifiable'; end if;
  select count(*)::int into v_reached from mission_proposals where mission_id = m.id and status = 'accepted';
  v_cat := case when p_category is null then m.category else nullif(left(btrim(p_category), 80), '') end;
  v_fil := case when p_filiere is null then m.filiere else nullif(left(btrim(p_filiere), 120), '') end;
  v_target := coalesce(p_target, m.target_count);
  if v_target < 1 or v_target > 10000 then raise exception 'L''objectif doit être compris entre 1 et 10 000 personnes'; end if;
  if v_reached > 0 and v_target <= v_reached then
    raise exception 'L''objectif doit dépasser le nombre de personnes déjà retenues (%) : clôturez le besoin pour l''arrêter', v_reached;
  end if;
  update missions set category = v_cat, filiere = v_fil, target_count = v_target, updated_at = now() where id = m.id;
  return jsonb_build_object('id', m.id, 'category', v_cat, 'filiere', v_fil, 'target_count', v_target, 'reached', v_reached);
end $$;
revoke all on function need_set_details(uuid, text, text, integer) from public, anon;
grant execute on function need_set_details(uuid, text, text, integer) to authenticated;

-- ============================================================ 6. médias : ajout et retrait
create or replace function need_media_add(p_mission uuid, p_kind text, p_path text, p_name text default '', p_mime text default '', p_size integer default 0, p_caption text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; v_id uuid; v_total integer; v_kind_count integer; v_cap integer; v_limit integer; v_ok boolean; v_name text := left(btrim(coalesce(p_name, '')), 160);
begin
  begin
    m := _mission_client_gate(p_mission, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Besoin introuvable';
  end;
  if m.kind <> 'besoin' or m.status not in ('draft', 'published') then raise exception 'Ce besoin n''est plus modifiable'; end if;
  if p_kind not in ('image', 'video', 'slides', 'document', 'link') then raise exception 'Type de média inconnu'; end if;
  if coalesce(p_path, '') = '' then raise exception 'Média manquant'; end if;
  if p_kind = 'link' then
    if p_path !~* '^https://[^\s/]+\.[^\s/]+(/\S*)?$' or char_length(p_path) > 300 then raise exception 'Lien invalide : indiquez une adresse complète commençant par https://'; end if;
    v_cap := 5;
  else
    if (storage.foldername(p_path))[1] is distinct from auth.uid()::text then raise exception 'Chemin de fichier invalide'; end if;
    if not exists (select 1 from storage.objects where bucket_id = 'need-media' and name = p_path) then raise exception 'Fichier non déposé'; end if;
    if v_name ~* '\.(exe|bat|cmd|com|msi|scr|js|vbs|ps1|sh|jar|apk|dll)$' then raise exception 'Type de fichier refusé'; end if;
    v_ok := case p_kind
      when 'image' then p_mime in ('image/jpeg', 'image/png', 'image/webp')
      when 'video' then p_mime in ('video/mp4', 'video/webm', 'video/quicktime')
      when 'slides' then p_mime in ('application/pdf', 'application/vnd.ms-powerpoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation')
      else p_mime in ('application/pdf', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'application/zip') end;
    if not v_ok then raise exception 'Ce format ne convient pas à ce type de média'; end if;
    v_limit := case p_kind when 'image' then 5242880 when 'video' then 52428800 else 26214400 end;
    if p_size is null or p_size < 1 or p_size > v_limit then
      raise exception 'Fichier trop lourd ou vide (% Mo au plus pour ce type)', v_limit / 1048576;
    end if;
    v_cap := case p_kind when 'image' then 8 when 'video' then 2 when 'slides' then 3 else 5 end;
  end if;
  select count(*)::int into v_total from need_media where mission_id = m.id and removed_at is null;
  select count(*)::int into v_kind_count from need_media where mission_id = m.id and removed_at is null and kind = p_kind;
  if v_total >= 12 then raise exception 'Douze médias au plus par besoin'; end if;
  if v_kind_count >= v_cap then raise exception 'Limite atteinte pour ce type de média (% au plus)', v_cap; end if;
  insert into need_media (mission_id, added_by, kind, path, name, mime, size_bytes, caption, position)
  values (m.id, auth.uid(), p_kind, p_path, v_name, coalesce(p_mime, ''), case when p_kind = 'link' then 0 else p_size end, left(btrim(coalesce(p_caption, '')), 200), v_total)
  returning id into v_id;
  update missions set updated_at = now() where id = m.id;
  return v_id;
end $$;
revoke all on function need_media_add(uuid, text, text, text, text, integer, text) from public, anon;
grant execute on function need_media_add(uuid, text, text, text, text, integer, text) to authenticated;

create or replace function need_media_remove(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare x need_media%rowtype; m missions%rowtype;
begin
  select * into x from need_media where id = p_id;
  if not found then raise exception 'Média introuvable'; end if;
  begin
    m := _mission_client_gate(x.mission_id, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Média introuvable';
  end;
  if m.status not in ('draft', 'published') then raise exception 'Ce besoin n''est plus modifiable'; end if;
  if x.removed_at is null then
    update need_media set removed_at = now() where id = x.id;
    update missions set updated_at = now() where id = m.id;
  end if;
  return 'removed';
end $$;
revoke all on function need_media_remove(uuid) from public, anon;
grant execute on function need_media_remove(uuid) to authenticated;

-- ============================================================ 7. retrait / clôture / republication
create or replace function need_archive(p_id uuid, p_mode text default 'withdraw', p_force boolean default false) returns jsonb
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; r record; v_pending integer; v_acc integer; v_reason text; v_new text; v_declined integer := 0; v_msg text;
begin
  begin
    m := _mission_client_gate(p_id, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Besoin introuvable';
  end;
  if p_mode not in ('withdraw', 'close') then raise exception 'Action inconnue'; end if;
  if m.status in ('cancelled', 'completed') and m.archived_at is not null then
    return jsonb_build_object('status', m.status, 'archive_reason', m.archive_reason, 'declined', 0);
  end if;
  if m.status in ('assigned', 'in_progress', 'delivered', 'closed') then
    raise exception 'Ce besoin est déjà attribué : contactez le département pour l''arrêter';
  end if;
  select count(*)::int into v_pending from mission_proposals where mission_id = m.id and status = 'submitted';
  select count(*)::int into v_acc from mission_proposals where mission_id = m.id and status = 'accepted';
  if p_mode = 'close' then
    if m.status <> 'published' or v_acc = 0 then raise exception 'Seul un besoin publié dont des personnes sont déjà retenues se clôture'; end if;
    v_new := 'completed'; v_reason := 'closed_by_owner'; v_msg := 'a été clôturé par son auteur';
  else
    if v_acc > 0 then raise exception 'Des personnes sont déjà retenues (%) : clôturez le besoin au lieu de le retirer', v_acc; end if;
    v_new := 'cancelled'; v_reason := case when m.status = 'draft' then 'deleted' else 'withdrawn' end; v_msg := 'a été retiré par son auteur';
  end if;
  if v_pending > 0 and not coalesce(p_force, false) then
    raise exception 'Confirmation requise : % proposition(s) en attente seront déclinées et leurs auteurs prévenus', v_pending;
  end if;
  update missions set status = v_new, archived_at = now(), archive_reason = v_reason, updated_at = now() where id = m.id;
  for r in update mission_proposals set status = 'declined', decided_at = now(), decline_reason = left('Besoin ' || case when p_mode = 'close' then 'clôturé' else 'retiré' end, 300)
           where mission_id = m.id and status = 'submitted' returning author_id loop
    perform notify_user(r.author_id, 'mission', case when p_mode = 'close' then 'Besoin clôturé' else 'Besoin retiré' end,
      'Le besoin « ' || coalesce(m.title, m.number) || ' » ' || v_msg || '.', jsonb_build_object('mission_id', m.id));
    v_declined := v_declined + 1;
  end loop;
  if m.client_id <> auth.uid() then
    perform notify_user(m.client_id, 'company_team', case when p_mode = 'close' then 'Besoin clôturé par votre équipe' else 'Besoin retiré par votre équipe' end,
      display_name(auth.uid()) || ' a ' || case when p_mode = 'close' then 'clôturé' else 'retiré' end || ' « ' || coalesce(m.title, m.number) || ' ».', jsonb_build_object('mission_id', m.id, 'by', auth.uid()));
  end if;
  return jsonb_build_object('status', v_new, 'archive_reason', v_reason, 'declined', v_declined);
end $$;
revoke all on function need_archive(uuid, text, boolean) from public, anon;
grant execute on function need_archive(uuid, text, boolean) to authenticated;

-- Republie un besoin expiré (nouvelle échéance à venir) ou remet en brouillon un besoin retiré avant toute attribution.
create or replace function need_reopen(p_id uuid, p_deadline text default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; v_date date; v_msg text; v_arg uuid; v_today date := ((now() at time zone 'UTC') + interval '1 hour')::date;
begin
  begin
    m := _mission_client_gate(p_id, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' or sqlerrm like 'Connexion%' then raise; end if;
    raise exception 'Besoin introuvable';
  end;
  if m.status = 'expired' then
    v_date := _parse_deadline(p_deadline);
    if v_date is null or v_date < v_today then raise exception 'Choisissez une nouvelle échéance à venir pour republier ce besoin'; end if;
    v_arg := case when m.client_id = auth.uid() then null else m.client_id end;
    v_msg := _publish_check('need', m.id, v_arg);
    if v_msg is not null then raise exception '%', v_msg; end if;
    update missions set status = 'published', deadline = to_char(v_date, 'YYYY-MM-DD'), archived_at = null, archive_reason = null, updated_at = now() where id = m.id;
    return jsonb_build_object('status', 'published', 'deadline', to_char(v_date, 'YYYY-MM-DD'));
  elsif m.status = 'cancelled' and m.archive_reason in ('withdrawn', 'deleted') then
    v_msg := _publish_check('draft', m.id, case when m.client_id = auth.uid() then null else m.client_id end);
    if v_msg is not null then raise exception '%', v_msg; end if;
    update missions set status = 'draft', archived_at = null, archive_reason = null, updated_at = now() where id = m.id;
    return jsonb_build_object('status', 'draft');
  elsif m.status in ('draft', 'published') then
    return jsonb_build_object('status', m.status);
  end if;
  raise exception 'Ce besoin ne peut pas être republié : créez-en un nouveau';
end $$;
revoke all on function need_reopen(uuid, text) from public, anon;
grant execute on function need_reopen(uuid, text) to authenticated;

-- ============================================================ 8. fonctions existantes remplacées (corps d'origine + ajouts signalés)
-- decide_proposal : besoin collectif (target_count > 1) = retenir sans jalon ni accord ; sinon circuit d'origine inchangé.
create or replace function decide_proposal(p_id uuid, p_accept boolean, p_reason text default null) returns text
language plpgsql security definer set search_path = public as $$
declare p mission_proposals%rowtype; m missions%rowtype; v_reason text := nullif(left(btrim(coalesce(p_reason, '')), 300), ''); v_acc integer; r record;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into p from mission_proposals where id = p_id;
  if not found then raise exception 'Proposition introuvable'; end if;
  begin
    m := _mission_client_gate(p.mission_id, 'decide');
  exception when others then
    if sqlerrm like 'Réservé%' or sqlerrm like 'Votre compte est suspendu%' then raise; end if;
    raise exception 'Proposition introuvable';
  end;
  select * into p from mission_proposals where id = p_id for update;
  if p.status <> 'submitted' then raise exception 'Cette proposition est déjà traitée'; end if;
  if not p_accept then
    update mission_proposals set status = 'declined', decided_at = now(), decline_reason = v_reason where id = p.id;
    perform notify_user(p.author_id, 'mission', 'Proposition non retenue',
      'Besoin « ' || coalesce(m.title, m.number) || ' »' || case when v_reason is null then '' else ' · Motif : ' || v_reason end, jsonb_build_object('mission_id', m.id));
    return 'declined';
  end if;
  if m.status <> 'published' then raise exception 'Ce besoin est déjà attribué'; end if;
  if exists (select 1 from profiles where id = p.author_id and coalesce(suspended, false)) then raise exception 'Ce talent n''est plus disponible'; end if;
  if m.kind = 'besoin' and m.target_count > 1 then
    select count(*)::int into v_acc from mission_proposals where mission_id = m.id and status = 'accepted';
    if v_acc >= m.target_count then raise exception 'L''objectif de % personne(s) est déjà atteint', m.target_count; end if;
    update mission_proposals set status = 'accepted', decided_at = now() where id = p.id;
    v_acc := v_acc + 1;
    perform notify_user(p.author_id, 'mission', 'Proposition acceptée',
      'Besoin « ' || coalesce(m.title, m.number) || ' » : vous faites partie des personnes retenues (' || v_acc || ' sur ' || m.target_count || ').', jsonb_build_object('mission_id', m.id));
    if v_acc >= m.target_count then
      update missions set status = 'completed', archived_at = now(), archive_reason = 'goal_reached', updated_at = now() where id = m.id;
      for r in update mission_proposals set status = 'declined', decided_at = now(), decline_reason = 'Objectif atteint' where mission_id = m.id and status = 'submitted' returning author_id loop
        perform notify_user(r.author_id, 'mission', 'Proposition non retenue', 'Besoin « ' || coalesce(m.title, m.number) || ' » : l''objectif est atteint.', jsonb_build_object('mission_id', m.id));
      end loop;
      insert into notifications (user_id, kind, title, body, data)
      values (m.client_id, 'mission', 'Objectif atteint', 'Le besoin « ' || coalesce(m.title, m.number) || ' » a atteint son objectif (' || m.target_count || ' personnes) : il est terminé et archivé.', jsonb_build_object('mission_id', m.id));
    else
      update missions set updated_at = now() where id = m.id;
    end if;
    if m.client_id <> auth.uid() then
      perform notify_user(m.client_id, 'company_team', 'Personne retenue par votre équipe', display_name(auth.uid()) || ' a retenu une proposition pour « ' || coalesce(m.title, m.number) || ' ».', jsonb_build_object('mission_id', m.id, 'by', auth.uid()));
      insert into audit_log (actor, action, target, category, level) values (auth.uid()::text, 'Personne retenue au nom de l''organisation', coalesce(m.title, m.number), 'Entreprise', 'Info');
    end if;
    return 'accepted';
  end if;
  perform _mission_accept(p.id, null, false);
  if m.client_id <> auth.uid() then
    perform notify_user(m.client_id, 'company_team', 'Prestataire retenu par votre équipe', display_name(auth.uid()) || ' a retenu une proposition pour « ' || coalesce(m.title, m.number) || ' ».', jsonb_build_object('mission_id', m.id, 'by', auth.uid()));
    insert into audit_log (actor, action, target, category, level) values (auth.uid()::text, 'Prestataire retenu au nom de l''organisation', coalesce(m.title, m.number), 'Entreprise', 'Info');
  end if;
  return 'accepted';
end $$;

-- propose_on_mission : refuse après l'échéance (le besoin sera archivé à la prochaine exécution de la tâche planifiée ou à l'ouverture de « Mes besoins »).
create or replace function propose_on_mission(p_mission uuid, p_amount integer, p_delay_days integer, p_message text) returns uuid
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; pid uuid; prev mission_proposals%rowtype; v_today date := ((now() at time zone 'UTC') + interval '1 hour')::date;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if coalesce(current_role_name()::text, '') not in ('student', 'dept', 'admin') then raise exception 'Seuls les talents peuvent proposer'; end if;
  select * into m from missions where id = p_mission;
  if not found or m.status <> 'published' then raise exception 'Ce besoin ne reçoit plus de propositions'; end if;
  if m.deadline_date is not null and m.deadline_date < v_today then raise exception 'Ce besoin est arrivé à échéance : il ne reçoit plus de propositions'; end if;
  if m.client_id = auth.uid() then raise exception 'Vous ne pouvez pas répondre à votre propre besoin'; end if;
  if p_amount is null or p_amount <= 0 then raise exception 'Indiquez un montant supérieur à 0'; end if;
  if p_delay_days is null or p_delay_days not between 1 and 365 then raise exception 'Indiquez un délai de 1 à 365 jours'; end if;
  select * into prev from mission_proposals where mission_id = m.id and author_id = auth.uid();
  if found then
    if prev.status = 'submitted' then raise exception 'Vous avez déjà proposé'; end if;
    if prev.status = 'accepted' then raise exception 'Votre proposition a déjà été acceptée'; end if;
    if prev.attempts >= 3 then raise exception 'Vous avez déjà fait trois propositions sur ce besoin'; end if;
  end if;
  insert into mission_proposals (mission_id, author_id, amount, delay_days, message)
  values (m.id, auth.uid(), p_amount, p_delay_days, nullif(left(trim(coalesce(p_message, '')), 2000), ''))
  on conflict (mission_id, author_id) do update set amount = excluded.amount, delay_days = excluded.delay_days, message = excluded.message, status = 'submitted', created_at = now(), decided_at = null,
    attempts = mission_proposals.attempts + 1
  returning id into pid;
  insert into notifications (user_id, kind, title, body, data)
  values (m.client_id, 'mission', 'Nouvelle proposition', 'Besoin « ' || coalesce(m.title, m.number) || ' » : ' || p_amount || ' FCFA en ' || p_delay_days || ' jour(s).', jsonb_build_object('mission_id', m.id, 'proposal_id', pid));
  return pid;
end $$;

-- open_needs : catégorie, filière, objectif et compteur, médias ; un besoin dont l'échéance est passée n'est plus proposé.
create or replace function open_needs() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_today date := ((now() at time zone 'UTC') + interval '1 hour')::date;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if coalesce(current_role_name()::text, '') not in ('student', 'dept', 'admin') then raise exception 'Réservé aux talents'; end if;
  return coalesce((
    select jsonb_agg(jsonb_build_object('id', m.id, 'number', m.number, 'title', coalesce(m.title, m.number), 'kind', m.kind, 'description', m.description,
        'budget_min', m.budget_min, 'budget_max', m.budget_max, 'deadline', m.deadline, 'created_at', m.created_at,
        'category', _need_category(m.category, m.description), 'filiere', m.filiere, 'target_count', m.target_count,
        'reached', (select count(*)::int from mission_proposals p where p.mission_id = m.id and p.status = 'accepted'),
        'media', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'kind', x.kind, 'path', x.path, 'name', x.name, 'mime', x.mime, 'caption', x.caption) order by x.position, x.created_at)
                           from need_media x where x.mission_id = m.id and x.removed_at is null), '[]'::jsonb),
        'proposals', (select count(*)::int from mission_proposals p where p.mission_id = m.id and p.status in ('submitted', 'accepted')),
        'my_status', (select p.status from mission_proposals p where p.mission_id = m.id and p.author_id = auth.uid())) order by m.created_at desc)
    from (select * from missions where status = 'published' and client_id <> auth.uid() and (deadline_date is null or deadline_date >= v_today)
            and (kind is distinct from 'mission' or coalesce(current_role_name()::text, '') = 'admin' or _dept_sees(client_id)) order by created_at desc limit 100) m
  ), '[]'::jsonb);
end $$;

-- my_missions / org_missions : un besoin expiré ou un besoin collectif terminé n'est pas une mission en cours (corps d'origine, un filtre de statut ajouté).
create or replace function my_missions() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((
    select jsonb_agg(_mission_json(x.id, x.role) order by x.updated_at desc)
    from (
      select m.id, 'client' as role, m.updated_at from missions m where m.client_id = auth.uid() and m.status not in ('draft', 'cancelled', 'expired', 'completed')
      union all
      select m.id, 'provider', m.updated_at from missions m
       where m.client_id <> auth.uid() and m.status not in ('cancelled', 'expired', 'completed')
         and exists (select 1 from mission_proposals p where p.mission_id = m.id and p.author_id = auth.uid() and p.status = 'accepted')
      order by updated_at desc limit 100
    ) x
  ), '[]'::jsonb);
end $$;

create or replace function org_missions(p_owner uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_owner uuid; v_role text;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  v_owner := company_effective_owner(p_owner);
  v_role := company_role_of(v_owner);
  return coalesce((select jsonb_agg(_mission_json(x.id, 'client') || jsonb_build_object(
        'my_role', v_role, 'can_decide', v_role in ('owner', 'admin'), 'can_pay', v_role in ('owner', 'admin', 'finance'),
        'reviews', coalesce((select jsonb_agg(jsonb_build_object('direction', r.direction, 'rating', r.rating, 'comment', r.comment, 'created_at', r.created_at) order by r.created_at)
                              from mission_reviews r where r.mission_id = x.id),                               '[]'::jsonb)) order by x.updated_at desc)
    from (select id, updated_at from missions where client_id = v_owner and status not in ('draft', 'cancelled', 'expired', 'completed') order by updated_at desc limit 100) x), '[]'::jsonb);
end $$;

-- Retour arrière (à la main, si besoin) :
--   drop function needs_expire_due(), _needs_expire(uuid), needs_overview(uuid), _need_json(uuid), need_set_details(uuid, text, text, integer), need_media_add(uuid, text, text, text, text, integer, text),
--     need_media_remove(uuid), need_archive(uuid, text, boolean), need_reopen(uuid, text), _need_media_visible(uuid), _need_media_readable(text), _need_category(text, text) ;
--   recréer decide_proposal, propose_on_mission, open_needs, my_missions, org_missions depuis 20261128060000 / 20261117045100 / 20261031000000 ;
--   drop policy « médias de besoin : … » on storage.objects ; select cron.unschedule('needs-expire-due') ;
--   les colonnes (archived_at, archive_reason, target_count, category, filiere), la table need_media et le compartiment need-media sont conservés (aucune donnée supprimée).
