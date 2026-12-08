-- Lot 6.
--  * Conversation d'assistance « Boutik-École » : un fil par personne, tenu par l'équipe autorisée (support.tickets). Les demandes
--    d'aide existantes (support_tickets) restent inchangées.
--  * Conversations : chacun peut archiver les siennes (pour lui seul) ; un nouveau message les fait revenir.
--  * Badges : calculés à la lecture à partir de faits enregistrés (vente livrée et payée, diplôme vérifié, projet validé…).
--    Rien n'est attribué à la main, et un badge disparaît si le fait n'est plus vrai.
-- Additif. Retour arrière : drop function support_chat_get(uuid), support_chat_send(text, uuid, text, text), support_chat_summary(), support_chat_inbox(),
--   conversation_archive(uuid, boolean), conversation_archived(), profile_badges(uuid), _support_agent() ;
--   drop table support_chat_messages, support_chat_state ; alter table conversation_participants drop column archived_at.

create table if not exists support_chat_messages (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  sender_id uuid references profiles(id) on delete set null,
  from_support boolean not null,
  body text not null check (char_length(btrim(body)) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index if not exists support_chat_messages_user on support_chat_messages (user_id, id);
-- Pièce jointe facultative (capture ou document), rangée dans un espace privé au dossier de la personne.
alter table support_chat_messages add column if not exists file_path text;
alter table support_chat_messages add column if not exists file_name text;
create table if not exists support_chat_state (
  user_id uuid primary key references profiles(id) on delete cascade,
  user_read_id bigint not null default 0,
  staff_read_id bigint not null default 0
);
alter table support_chat_messages enable row level security;
alter table support_chat_state enable row level security;
revoke all on support_chat_messages, support_chat_state from anon, authenticated;

create or replace function _support_agent() returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and has_admin_permission('support.tickets')
$$;
revoke all on function _support_agent() from public, anon;
grant execute on function _support_agent() to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('support-files', 'support-files', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf',
  'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'text/plain'])
on conflict (id) do nothing;
drop policy if exists "assistance : lecture" on storage.objects;
create policy "assistance : lecture" on storage.objects for select to authenticated
  using (bucket_id = 'support-files' and ((storage.foldername(name))[1] = auth.uid()::text or _support_agent()));
drop policy if exists "assistance : depot" on storage.objects;
create policy "assistance : depot" on storage.objects for insert to authenticated
  with check (bucket_id = 'support-files' and ((storage.foldername(name))[1] = auth.uid()::text or _support_agent()));

-- Lit le fil (le sien, ou celui d'une personne pour l'équipe) et le marque lu pour le côté qui lit.
create or replace function support_chat_get(p_user uuid default null) returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_user uuid := coalesce(p_user, auth.uid()); v_staff boolean := v_user <> auth.uid(); v_last bigint;
begin
  if me is null then raise exception 'Connexion requise'; end if;
  if v_staff and not _support_agent() then raise exception 'Conversation introuvable'; end if;
  select coalesce(max(id), 0) into v_last from support_chat_messages where user_id = v_user;
  if v_last > 0 then
    insert into support_chat_state (user_id, user_read_id, staff_read_id) values (v_user, case when v_staff then 0 else v_last end, case when v_staff then v_last else 0 end)
    on conflict (user_id) do update set user_read_id = greatest(support_chat_state.user_read_id, excluded.user_read_id),
                                        staff_read_id = greatest(support_chat_state.staff_read_id, excluded.staff_read_id);
  end if;
  return jsonb_build_object('name', case when v_staff then display_name(v_user) else 'Boutik-École' end,
    'messages', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'body', x.body, 'from_support', x.from_support, 'mine', x.from_support = v_staff, 'created_at', x.created_at, 'file_path', x.file_path, 'file_name', x.file_name) order by x.id)
                            from (select * from support_chat_messages where user_id = v_user order by id desc limit 200) x), '[]'::jsonb));
end $$;

create or replace function support_chat_send(p_body text, p_user uuid default null, p_path text default null, p_name text default null) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_user uuid := coalesce(p_user, auth.uid()); v_staff boolean := v_user <> auth.uid(); v text := btrim(coalesce(p_body, '')); v_waiting boolean; v_name text := nullif(left(btrim(coalesce(p_name, '')), 120), '');
begin
  perform _assert_active();
  if v_staff and not _support_agent() then raise exception 'Conversation introuvable'; end if;
  if v_staff and not exists (select 1 from support_chat_messages where user_id = v_user) then raise exception 'Conversation introuvable'; end if;
  if p_path is not null then
    if split_part(p_path, '/', 1) <> v_user::text or p_path like '%..%' or char_length(p_path) > 300
       or not exists (select 1 from storage.objects o where o.bucket_id = 'support-files' and o.name = p_path) then
      raise exception 'Pièce jointe introuvable';
    end if;
    v_name := coalesce(v_name, 'Pièce jointe');
    if v = '' then v := v_name; end if;
  end if;
  if char_length(v) not between 1 and 2000 then raise exception 'Message : 1 à 2000 caractères'; end if;
  if not v_staff and (select count(*) from support_chat_messages where user_id = me and not from_support and created_at > now() - interval '1 hour') >= 30 then raise exception 'Trop de messages : réessayez dans une heure'; end if;
  v_waiting := coalesce((select not from_support from support_chat_messages where user_id = v_user order by id desc limit 1), false);
  insert into support_chat_messages (user_id, sender_id, from_support, body, file_path, file_name)
    values (v_user, me, v_staff, v, p_path, case when p_path is not null then v_name end);
  if v_staff then
    perform notify_user(v_user, 'support_chat', 'Réponse de Boutik-École', left(v, 300), jsonb_build_object('user', v_user));
  elsif not v_waiting then -- une seule alerte tant que l'équipe n'a pas répondu
    insert into notifications (user_id, kind, title, body, data)
      select a, 'support_chat', 'Message à l’assistance', left(display_name(me) || ' : ' || v, 300), jsonb_build_object('user', me, 'staff', true)
        from _team_recipients(array['support.tickets']) a where a <> me;
  end if;
end $$;

create or replace function support_chat_summary() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connexion requise'; end if;
  return jsonb_build_object(
    'last_body', (select left(body, 200) from support_chat_messages where user_id = me order by id desc limit 1),
    'last_at', (select created_at from support_chat_messages where user_id = me order by id desc limit 1),
    'unread', (select count(*)::int from support_chat_messages m where m.user_id = me and m.from_support
                 and m.id > coalesce((select user_read_id from support_chat_state where user_id = me), 0)),
    'agent', _support_agent());
end $$;

create or replace function support_chat_inbox() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _support_agent() then raise exception 'Action non autorisée'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', l.user_id, 'name', display_name(l.user_id), 'last_body', left(l.body, 200), 'last_at', l.created_at,
                      'waiting', not l.from_support) order by l.from_support, l.created_at desc)
    from (select distinct on (user_id) * from support_chat_messages order by user_id, id desc) l), '[]'::jsonb);
end $$;

alter table conversation_participants add column if not exists archived_at timestamptz;

create or replace function conversation_archive(p_conversation uuid, p_on boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  update conversation_participants set archived_at = case when p_on then now() end where conversation_id = p_conversation and user_id = auth.uid();
  if not found then raise exception 'Conversation introuvable'; end if;
end $$;

-- Mes conversations archivées et restées sans nouveau message depuis.
create or replace function conversation_archived() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(p.conversation_id) from conversation_participants p join conversations c on c.id = p.conversation_id
                    where p.user_id = auth.uid() and p.archived_at is not null and c.last_message_at <= p.archived_at), '[]'::jsonb);
end $$;

-- Badges : chaque ligne est un fait vérifiable, avec la date de ce fait.
create or replace function profile_badges(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_own boolean := coalesce(p_user = auth.uid(), false);
begin
  if not exists (select 1 from profiles where id = p_user and not coalesce(suspended, false)) then return '[]'::jsonb; end if;
  if not v_own and not _h132_author_visible(p_user, true) then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('code', b.code, 'family', case
        when b.code in ('etudiant_verifie', 'diplome_verifie', 'projet_valide', 'vente_livree') then 'etudiant'
        when b.code in ('enseignant_verifie', 'encadrant', 'jury') then 'enseignant'
        when b.code in ('entreprise_verifiee', 'organisateur') then 'entreprise'
        when b.code in ('investisseur_verifie', 'accompagnateur') then 'investisseur'
        when b.code = 'expert' then 'expert' when b.code = 'partenaire' then 'partenaire' else 'participation' end, 'label', b.label, 'criterion', b.criterion, 'count', b.n, 'since', b.since) order by b.since)
  from (
    select 'etudiant_verifie' code, 'Étudiant vérifié' label, 'Statut d’étudiant vérifié par l’établissement' criterion, 1 n, null::timestamptz since
      where is_verified_student(p_user)
    union all
    select 'diplome_verifie', 'Diplôme vérifié', 'Document contrôlé par une personne autorisée', count(*)::int, min(reviewed_at)
      from diploma_dossiers where owner_id = p_user and status = 'verified' and kind in ('diploma', 'certification', 'qualification', 'attestation') having count(*) > 0
    union all
    select 'projet_valide', 'Projet validé', 'Projet publié après examen', count(*)::int, min(updated_at)
      from projects where owner_id = p_user and status = 'approved' and visibility = 'public' having count(*) > 0
    union all
    select 'vente_livree', 'Vendeur', 'Commandes payées et livrées', count(distinct o.id)::int, min(o.created_at)
      from orders o join order_lines l on l.order_id = o.id join listings s on s.id = l.listing_id
      where s.seller_id = p_user and o.status = 3 and o.paid and not o.cancelled having count(*) > 0
    union all
    select 'participation', 'Participant', 'Inscription acceptée à un concours, hackathon, appel à projets ou formation', count(*)::int, min(decided_at)
      from ann_participants where user_id = p_user and status = 'accepted' having count(*) > 0
    union all
    select 'encadrant', 'Encadrant', 'Encadrements d’étudiants menés à leur terme', count(*)::int, min(answered_at)
      from supervisions where teacher_id = p_user and status = 'ended' having count(*) > 0
    union all
    select 'enseignant_verifie', 'Enseignant vérifié', 'Profil validé par le département ou l’administration', 1, reviewed_at
      from teacher_profiles where user_id = p_user and status = 'approved'
    union all
    select 'jury', 'Membre de jury', 'Concours dont des équipes ont été notées', count(distinct t.contest_id)::int, min(sc.updated_at)
      from contest_scores sc join contest_submissions su on su.id = sc.submission_id join contest_teams t on t.id = su.team_id where sc.juror_id = p_user having count(*) > 0
    union all
    select 'entreprise_verifiee', 'Organisation vérifiée', 'Pièces contrôlées par l’administration', 1, null::timestamptz
      from company_profiles where owner_id = p_user and status = 'approved'
    union all
    select 'organisateur', 'Organisateur', 'Annonces validées et publiées', count(*)::int, min(approved_at)
      from contest_announcements where poster_id = p_user and status in ('published', 'closed') and approved_at is not null having count(*) > 0
    union all
    select 'partenaire', 'Partenaire', 'Co-organisations acceptées', count(*)::int, min(answered_at)
      from ann_partners where org_id = p_user and status = 'accepted' having count(*) > 0
    union all
    select 'investisseur_verifie', 'Investisseur vérifié', 'Profil validé par l’administration', 1, reviewed_at
      from investor_profiles where user_id = p_user and status = 'approved'
    union all
    select 'accompagnateur', 'Accompagnateur', 'Soutiens acceptés par des porteurs de projets', count(*)::int, min(updated_at)
      from investor_deals where investor_id = p_user and status = 'supported' and public having count(*) > 0
    union all
    select 'expert', 'Expert mentor', 'Profil mentor validé, diplôme vérifié', 1, null::timestamptz
      from mentor_profiles where user_id = p_user and active and status = 'verified' and _mentor_has_proof(p_user)
    union all
    select code, min(label), 'Replays suivis jusqu’au bout', count(*)::int, min(awarded_at) from user_badges where user_id = p_user group by code
  ) b), '[]'::jsonb);
end $$;

revoke all on function support_chat_get(uuid), support_chat_send(text, uuid, text, text), support_chat_summary(), support_chat_inbox(), conversation_archive(uuid, boolean), conversation_archived() from public, anon;
grant execute on function support_chat_get(uuid), support_chat_send(text, uuid, text, text), support_chat_summary(), support_chat_inbox(), conversation_archive(uuid, boolean), conversation_archived() to authenticated;
revoke all on function profile_badges(uuid) from public;
grant execute on function profile_badges(uuid) to anon, authenticated;

-- Index des clés étrangères (suppression d'un compte ou d'un projet sans parcours complet).
create index if not exists support_chat_messages_sender_id_idx on support_chat_messages (sender_id);
