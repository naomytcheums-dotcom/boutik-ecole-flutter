-- Lot 5 : co-organisation et participants des concours, hackathons, appels à projets et formations déposés par les organisations.
-- On complète les annonces existantes (modération, média, récompense inchangés) au lieu de créer un second système :
--  * ann_partners : l'organisateur principal invite d'autres organisations (responsabilité de chacune, droit ou non de gérer les inscriptions) ;
--  * ann_registration / ann_participants : inscriptions sur Boutik-École (annonces gratuites seulement), acceptées ou refusées par les organisateurs.
-- Additif. Retour arrière : drop function ann_partner_search(text), ann_partner_invite(uuid, uuid, text, boolean), ann_partner_respond(uuid, boolean, uuid),
--   ann_partner_remove(uuid, uuid), ann_partners_list(uuid), ann_coorg_list(), ann_registration_set(uuid, boolean, integer, text[]), ann_participation(uuid),
--   ann_participate(uuid, text, text), ann_participation_withdraw(uuid), ann_participants_list(uuid), ann_participant_decide(uuid, uuid, boolean, text),
--   _ann_is_main(uuid), _ann_can_manage(uuid), _org_name(uuid) ; drop table ann_participants, ann_registration, ann_partners.

create table if not exists ann_partners (
  announcement_id uuid not null references contest_announcements(id) on delete cascade,
  org_id uuid not null references profiles(id) on delete cascade,
  responsibility text not null check (char_length(btrim(responsibility)) between 3 and 300),
  can_manage boolean not null default false,
  status text not null default 'invited' check (status in ('invited', 'accepted', 'refused')),
  invited_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now(),
  answered_at timestamptz,
  primary key (announcement_id, org_id)
);
create index if not exists ann_partners_org on ann_partners (org_id);
create table if not exists ann_registration (
  announcement_id uuid primary key references contest_announcements(id) on delete cascade,
  open boolean not null default false,
  capacity integer check (capacity is null or capacity between 1 and 10000),
  -- Qui peut s'inscrire : étudiants (par défaut), enseignants validés, entreprises vérifiées, établissements.
  audience text[] not null default '{student}' check (cardinality(audience) > 0 and audience <@ array['student', 'teacher', 'company', 'institution']),
  updated_at timestamptz not null default now()
);
create table if not exists ann_participants (
  announcement_id uuid not null references contest_announcements(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  team text not null default '' check (char_length(team) <= 80),
  motivation text not null check (char_length(btrim(motivation)) between 20 and 1000),
  status text not null default 'applied' check (status in ('applied', 'accepted', 'refused', 'withdrawn')),
  note text not null default '' check (char_length(note) <= 500),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  decided_by uuid references profiles(id) on delete set null,
  primary key (announcement_id, user_id)
);
alter table ann_partners enable row level security;
alter table ann_registration enable row level security;
alter table ann_participants enable row level security;
revoke all on ann_partners, ann_registration, ann_participants from anon, authenticated;

create or replace function _org_name(p_org uuid) returns text
language sql stable security definer set search_path = public as $$
  select coalesce((select nullif(btrim(company_name), '') from company_profiles where owner_id = p_org), display_name(p_org))
$$;
revoke all on function _org_name(uuid) from public, anon, authenticated;

-- Organisateur principal : le déposant, ou un administrateur de son équipe.
create or replace function _ann_is_main(p_ann uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and exists (select 1 from contest_announcements a where a.id = p_ann
           and (a.poster_id = auth.uid() or coalesce(company_role_of(a.poster_id), '') in ('owner', 'admin')))
$$;
revoke all on function _ann_is_main(uuid) from public, anon, authenticated;

-- Gestion des inscriptions : organisateur principal, ou partenaire ayant accepté et à qui ce droit a été donné.
create or replace function _ann_can_manage(p_ann uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select _ann_is_main(p_ann) or exists (select 1 from ann_partners p where p.announcement_id = p_ann and p.status = 'accepted' and p.can_manage
           and (p.org_id = auth.uid() or coalesce(company_role_of(p.org_id), '') in ('owner', 'admin')))
$$;
revoke all on function _ann_can_manage(uuid) from public, anon, authenticated;

create or replace function ann_partner_search(p_q text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_q text := lower(btrim(coalesce(p_q, '')));
begin
  if coalesce(current_role_name()::text, '') not in ('company', 'other', 'admin')
     and not exists (select 1 from company_members where user_id = auth.uid() and status = 'active' and role = 'admin') then
    raise exception 'Réservé aux organisations';
  end if;
  if char_length(v_q) < 2 then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'name', x.name) order by x.name) from (
    select p.id, _org_name(p.id) as name from profiles p
     where p.role::text in ('company', 'other') and not coalesce(p.suspended, false) and p.id <> auth.uid() and lower(_org_name(p.id)) like '%' || v_q || '%'
     limit 15) x), '[]'::jsonb);
end $$;

create or replace function ann_partner_invite(p_ann uuid, p_org uuid, p_responsibility text, p_can_manage boolean default false) returns void
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; v text := btrim(coalesce(p_responsibility, ''));
begin
  perform _assert_active();
  if not _ann_is_main(p_ann) then raise exception 'Annonce introuvable'; end if;
  select * into a from contest_announcements where id = p_ann for update;
  if a.status not in ('pending', 'published') then raise exception 'Cette annonce n''est plus active'; end if;
  if p_org is null or p_org = a.poster_id or not exists (select 1 from profiles where id = p_org and role::text in ('company', 'other') and not coalesce(suspended, false)) then
    raise exception 'Choisissez une autre organisation';
  end if;
  if char_length(v) not between 3 and 300 then raise exception 'Précisez sa responsabilité (3 à 300 caractères)'; end if;
  if (select count(*) from ann_partners where announcement_id = p_ann and status <> 'refused') >= 10 then raise exception 'Dix partenaires au plus'; end if;
  insert into ann_partners (announcement_id, org_id, responsibility, can_manage, invited_by) values (p_ann, p_org, v, coalesce(p_can_manage, false), auth.uid())
  on conflict (announcement_id, org_id) do update set responsibility = excluded.responsibility, can_manage = excluded.can_manage, invited_by = excluded.invited_by,
    status = case when ann_partners.status = 'accepted' then 'accepted' else 'invited' end;
  perform notify_user(p_org, 'coorg', 'Invitation à co-organiser', left(_org_name(a.poster_id) || ' vous propose de co-organiser « ' || a.title || ' » : ' || v, 400), jsonb_build_object('announcement', p_ann));
end $$;

create or replace function ann_partner_respond(p_ann uuid, p_accept boolean, p_org uuid default null) returns text
language plpgsql security definer set search_path = public as $$
declare v_org uuid := coalesce(p_org, auth.uid()); a contest_announcements%rowtype; v_status text;
begin
  perform _assert_active();
  if v_org <> auth.uid() and coalesce(company_role_of(v_org), '') not in ('owner', 'admin') then raise exception 'Invitation introuvable'; end if;
  v_status := case when p_accept then 'accepted' else 'refused' end;
  update ann_partners set status = v_status, answered_at = now() where announcement_id = p_ann and org_id = v_org and status = 'invited';
  if not found then raise exception 'Invitation introuvable'; end if;
  select * into a from contest_announcements where id = p_ann;
  perform notify_user(a.poster_id, 'coorg', case when p_accept then 'Co-organisation acceptée' else 'Co-organisation refusée' end,
    left(_org_name(v_org) || ' · « ' || a.title || ' »', 300), jsonb_build_object('announcement', p_ann));
  return v_status;
end $$;

-- Retrait d'un partenaire par l'organisateur principal, ou départ du partenaire lui-même.
create or replace function ann_partner_remove(p_ann uuid, p_org uuid) returns void
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_self boolean := p_org = auth.uid() or coalesce(company_role_of(p_org), '') in ('owner', 'admin');
begin
  perform _assert_active();
  if not (v_self or _ann_is_main(p_ann)) then raise exception 'Partenaire introuvable'; end if;
  delete from ann_partners where announcement_id = p_ann and org_id = p_org;
  if not found then raise exception 'Partenaire introuvable'; end if;
  select * into a from contest_announcements where id = p_ann;
  perform notify_user(case when v_self then a.poster_id else p_org end, 'coorg', 'Fin de co-organisation', left(_org_name(p_org) || ' · « ' || a.title || ' »', 300), jsonb_build_object('announcement', p_ann));
end $$;

-- Partenaires : tout le monde voit ceux qui ont accepté (annonce publiée) ; les organisateurs voient aussi les invitations en cours.
create or replace function ann_partners_list(p_ann uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a contest_announcements%rowtype; v_in boolean;
begin
  select * into a from contest_announcements where id = p_ann;
  if not found then return '[]'::jsonb; end if;
  v_in := _ann_can_manage(p_ann) or coalesce(current_role_name()::text, '') = 'admin';
  if a.status <> 'published' and not v_in then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('org_id', p.org_id, 'name', _org_name(p.org_id), 'responsibility', p.responsibility, 'status', p.status,
                       'can_manage', case when v_in then p.can_manage end) order by p.created_at)
                     from ann_partners p where p.announcement_id = p_ann and (p.status = 'accepted' or v_in)), '[]'::jsonb);
end $$;

-- « Mes co-organisations » : invitations et partenariats de mon organisation (ou des organisations que j'administre).
create or replace function ann_coorg_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('announcement', a.id, 'title', a.title, 'kind', a.kind, 'organizer', a.organizer, 'ann_status', a.status,
                       'org_id', p.org_id, 'org', _org_name(p.org_id), 'responsibility', p.responsibility, 'status', p.status, 'can_manage', p.can_manage) order by p.created_at desc)
                     from ann_partners p join contest_announcements a on a.id = p.announcement_id
                    where p.org_id = auth.uid() or coalesce(company_role_of(p.org_id), '') in ('owner', 'admin')), '[]'::jsonb);
end $$;

-- Ce que la personne connectée peut être pour un événement (vide : visiteur ou compte non concerné).
create or replace function _participant_kinds() returns text[]
language sql stable security definer set search_path = public as $$
  select array_remove(array[
    case when coalesce(current_role_name()::text, '') = 'student' then 'student' end,
    case when current_role_name() is not null and exists (select 1 from teacher_profiles t where t.user_id = auth.uid() and t.status = 'approved') then 'teacher' end,
    case when coalesce(current_role_name()::text, '') = 'company' and _org_approved(auth.uid()) then 'company' end,
    case when coalesce(current_role_name()::text, '') in ('dept', 'direction') then 'institution' end], null)
$$;
revoke all on function _participant_kinds() from public, anon, authenticated;

create or replace function ann_registration_set(p_ann uuid, p_open boolean, p_capacity integer default null, p_audience text[] default null) returns void
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype;
begin
  perform _assert_active();
  if not _ann_is_main(p_ann) then raise exception 'Annonce introuvable'; end if;
  select * into a from contest_announcements where id = p_ann;
  if p_open and a.kind not in ('contest', 'hackathon', 'call', 'training') then raise exception 'Les inscriptions sur Boutik-École concernent les concours, hackathons, appels à projets et formations'; end if;
  if p_open and (not a.free or coalesce(a.cost_amount, 0) > 0) then raise exception 'Les inscriptions sur Boutik-École sont réservées aux annonces gratuites'; end if;
  if p_capacity is not null and p_capacity < 1 then raise exception 'Au moins une place'; end if;
  if p_audience is not null and (cardinality(p_audience) = 0 or not p_audience <@ array['student', 'teacher', 'company', 'institution']) then raise exception 'Indiquez qui peut s''inscrire'; end if;
  insert into ann_registration (announcement_id, open, capacity, audience) values (p_ann, coalesce(p_open, false), p_capacity, coalesce(p_audience, '{student}'))
  on conflict (announcement_id) do update set open = excluded.open, capacity = excluded.capacity, audience = coalesce(p_audience, ann_registration.audience), updated_at = now();
end $$;

create or replace function ann_participation(p_ann uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare a contest_announcements%rowtype; r ann_registration%rowtype; v_manage boolean;
begin
  select * into a from contest_announcements where id = p_ann;
  if not found then return null; end if;
  v_manage := _ann_can_manage(p_ann);
  if a.status <> 'published' and not v_manage then return null; end if;
  select * into r from ann_registration where announcement_id = p_ann;
  return jsonb_build_object('open', coalesce(r.open, false) and a.status = 'published' and (a.deadline is null or a.deadline >= current_date), 'enabled', coalesce(r.open, false),
    'capacity', r.capacity, 'audience', to_jsonb(coalesce(r.audience, '{student}')),
    'eligible', auth.uid() is not null and _participant_kinds() && coalesce(r.audience, '{student}'), 'taken', (select count(*)::int from ann_participants where announcement_id = p_ann and status = 'accepted'),
    'mine', (select status from ann_participants where announcement_id = p_ann and user_id = auth.uid()),
    'mine_note', (select note from ann_participants where announcement_id = p_ann and user_id = auth.uid()),
    'is_main', _ann_is_main(p_ann), 'can_manage', v_manage,
    'applied', case when v_manage then (select count(*)::int from ann_participants where announcement_id = p_ann and status = 'applied') end);
end $$;

create or replace function ann_participate(p_ann uuid, p_team text, p_motivation text) returns void
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; r ann_registration%rowtype; v text := btrim(coalesce(p_motivation, ''));
begin
  perform _assert_active();
  select * into a from contest_announcements where id = p_ann and status = 'published';
  if not found then raise exception 'Annonce introuvable'; end if;
  select * into r from ann_registration where announcement_id = p_ann for update;
  if not found or not r.open or (a.deadline is not null and a.deadline < current_date) then raise exception 'Les inscriptions sont fermées'; end if;
  if not _participant_kinds() && r.audience then raise exception 'Les inscriptions de cet événement ne sont pas ouvertes à votre type de compte'; end if;
  if a.poster_id = auth.uid() then raise exception 'Vous organisez cet événement'; end if;
  if char_length(v) not between 20 and 1000 then raise exception 'Expliquez votre motivation en 20 caractères au moins'; end if;
  if r.capacity is not null and (select count(*) from ann_participants where announcement_id = p_ann and status = 'accepted') >= r.capacity then raise exception 'Il n''y a plus de place'; end if;
  if exists (select 1 from ann_participants where announcement_id = p_ann and user_id = auth.uid() and status <> 'withdrawn') then raise exception 'Vous êtes déjà inscrit à cette annonce'; end if;
  insert into ann_participants (announcement_id, user_id, team, motivation) values (p_ann, auth.uid(), left(btrim(coalesce(p_team, '')), 80), v)
  on conflict (announcement_id, user_id) do update set team = excluded.team, motivation = excluded.motivation, status = 'applied', note = '', decided_at = null, decided_by = null, created_at = now();
  perform notify_user(a.poster_id, 'ann_participation', 'Nouvelle inscription', left('« ' || a.title || ' » : ' || display_name(auth.uid()), 300), jsonb_build_object('announcement', p_ann, 'organizer', true));
end $$;

create or replace function ann_participation_withdraw(p_ann uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  perform _assert_active();
  update ann_participants set status = 'withdrawn' where announcement_id = p_ann and user_id = auth.uid() and status in ('applied', 'accepted');
  if not found then raise exception 'Inscription introuvable'; end if;
end $$;

create or replace function ann_participants_list(p_ann uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _ann_can_manage(p_ann) then raise exception 'Annonce introuvable'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', p.user_id, 'name', display_name(p.user_id), 'team', p.team, 'motivation', p.motivation,
                       'status', p.status, 'note', p.note, 'created_at', p.created_at) order by (p.status <> 'applied'), p.created_at)
                     from ann_participants p where p.announcement_id = p_ann), '[]'::jsonb);
end $$;

create or replace function ann_participant_decide(p_ann uuid, p_user uuid, p_accept boolean, p_note text default '') returns text
language plpgsql security definer set search_path = public as $$
declare a contest_announcements%rowtype; r ann_registration%rowtype; p ann_participants%rowtype; v_status text; v_note text := left(btrim(coalesce(p_note, '')), 500);
begin
  perform _assert_active();
  if not _ann_can_manage(p_ann) then raise exception 'Annonce introuvable'; end if;
  select * into a from contest_announcements where id = p_ann;
  select * into r from ann_registration where announcement_id = p_ann for update;
  select * into p from ann_participants where announcement_id = p_ann and user_id = p_user for update;
  if not found or p.status = 'withdrawn' then raise exception 'Inscription introuvable'; end if;
  v_status := case when p_accept then 'accepted' else 'refused' end;
  if v_status = 'refused' and char_length(v_note) < 3 then raise exception 'Indiquez le motif du refus'; end if;
  if v_status = 'accepted' and p.status <> 'accepted' and r.capacity is not null
     and (select count(*) from ann_participants where announcement_id = p_ann and status = 'accepted') >= r.capacity then raise exception 'Il n''y a plus de place'; end if;
  update ann_participants set status = v_status, note = v_note, decided_at = now(), decided_by = auth.uid() where announcement_id = p_ann and user_id = p_user;
  perform notify_user(p_user, 'ann_participation', case when p_accept then 'Inscription acceptée' else 'Inscription non retenue' end,
    left('« ' || a.title || ' »' || case when v_note = '' then '' else ' : ' || v_note end, 400), jsonb_build_object('announcement', p_ann));
  return v_status;
end $$;

revoke all on function ann_partner_search(text), ann_partner_invite(uuid, uuid, text, boolean), ann_partner_respond(uuid, boolean, uuid), ann_partner_remove(uuid, uuid),
  ann_coorg_list(), ann_registration_set(uuid, boolean, integer, text[]), ann_participate(uuid, text, text), ann_participation_withdraw(uuid), ann_participants_list(uuid),
  ann_participant_decide(uuid, uuid, boolean, text) from public, anon;
grant execute on function ann_partner_search(text), ann_partner_invite(uuid, uuid, text, boolean), ann_partner_respond(uuid, boolean, uuid), ann_partner_remove(uuid, uuid),
  ann_coorg_list(), ann_registration_set(uuid, boolean, integer, text[]), ann_participate(uuid, text, text), ann_participation_withdraw(uuid), ann_participants_list(uuid),
  ann_participant_decide(uuid, uuid, boolean, text) to authenticated;
revoke all on function ann_partners_list(uuid), ann_participation(uuid) from public;
grant execute on function ann_partners_list(uuid), ann_participation(uuid) to anon, authenticated;

-- Index des clés étrangères (suppression d'un compte ou d'un projet sans parcours complet).
create index if not exists ann_participants_decided_by_idx on ann_participants (decided_by);
create index if not exists ann_participants_user_id_idx on ann_participants (user_id);
create index if not exists ann_partners_invited_by_idx on ann_partners (invited_by);
