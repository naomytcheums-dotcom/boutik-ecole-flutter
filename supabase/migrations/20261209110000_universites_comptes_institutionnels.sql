-- Additif : comptes institutionnels « Université » (multi-universités et établissements rattachés).
-- Rien d'existant n'est supprimé ni réécrit. Les nouvelles tables ne sont lisibles que par des fonctions
-- (security definer) qui vérifient les droits côté serveur. Une université n'est « vérifiée » que par décision
-- d'un membre de l'équipe d'administration (inst_request_review).

alter table institutions add column if not exists parent_id uuid references institutions(id) on delete set null;
alter table institutions add column if not exists level text not null default 'etablissement' check (level in ('universite', 'etablissement', 'faculte', 'ecole', 'institut'));
alter table institutions add column if not exists description text not null default '' check (char_length(description) <= 4000);
alter table institutions add column if not exists address text not null default '' check (char_length(address) <= 300);
alter table institutions add column if not exists website text not null default '' check (char_length(website) <= 300);
alter table institutions add column if not exists contact_email text not null default '' check (char_length(contact_email) <= 200);
alter table institutions add column if not exists contact_phone text not null default '' check (char_length(contact_phone) <= 60);
alter table institutions add column if not exists logo_path text;
alter table institutions add column if not exists public_page boolean not null default false;
alter table institutions add column if not exists account_status text not null default 'none' check (account_status in ('none', 'submitted', 'in_review', 'verified', 'rejected', 'suspended'));

create table if not exists inst_requests (
  id uuid primary key default gen_random_uuid(),
  applicant_id uuid not null references profiles(id) on delete cascade,
  institution_id uuid references institutions(id) on delete set null,
  name text not null check (char_length(name) between 3 and 160),
  level text not null default 'universite' check (level in ('universite', 'etablissement', 'faculte', 'ecole', 'institut')),
  parent_name text not null default '' check (char_length(parent_name) <= 160),
  city text not null default '' check (char_length(city) <= 80),
  country text not null default '' check (char_length(country) <= 80),
  address text not null default '' check (char_length(address) <= 300),
  website text not null default '' check (char_length(website) <= 300),
  contact_email text not null default '' check (char_length(contact_email) <= 200),
  contact_phone text not null default '' check (char_length(contact_phone) <= 60),
  applicant_title text not null default '' check (char_length(applicant_title) <= 120),
  proofs jsonb not null default '[]'::jsonb,
  status text not null default 'submitted' check (status in ('submitted', 'in_review', 'approved', 'rejected')),
  decision_reason text,
  reviewed_by uuid references profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists inst_requests_status_idx on inst_requests (status, created_at);
create index if not exists inst_requests_applicant_idx on inst_requests (applicant_id);

create table if not exists inst_members (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references institutions(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  role text not null check (role in ('admin', 'head', 'manager', 'faculty_head', 'dept_head', 'program_head', 'teacher')),
  scope_id uuid,
  granted_by uuid references profiles(id) on delete set null,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  revoked_by uuid references profiles(id) on delete set null
);
create unique index if not exists inst_members_active_key on inst_members (institution_id, user_id, role, coalesce(scope_id, '00000000-0000-0000-0000-000000000000'::uuid)) where revoked_at is null;
create index if not exists inst_members_user_idx on inst_members (user_id) where revoked_at is null;

create table if not exists inst_posts (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references institutions(id) on delete cascade,
  department_id uuid references departments(id) on delete set null,
  author_id uuid not null references profiles(id) on delete restrict,
  kind text not null default 'news' check (kind in ('news', 'announcement', 'official', 'event', 'project', 'innovation', 'call', 'opportunity', 'publication', 'production')),
  title text not null check (char_length(title) between 3 and 160),
  body text not null default '' check (char_length(body) <= 8000),
  media_path text,
  status text not null default 'draft' check (status in ('draft', 'pending', 'validated', 'published', 'refused', 'archived')),
  decision_reason text,
  validated_by uuid references profiles(id) on delete set null,
  validated_at timestamptz,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists inst_posts_inst_idx on inst_posts (institution_id, status, published_at desc);

create table if not exists inst_partnerships (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references institutions(id) on delete cascade,
  partner_institution_id uuid references institutions(id) on delete set null,
  partner_name text not null check (char_length(partner_name) between 3 and 160),
  kind text not null default 'collaboration' check (kind in ('collaboration', 'research', 'company', 'incubator', 'exchange')),
  status text not null default 'proposed' check (status in ('proposed', 'active', 'declined', 'ended')),
  note text not null default '' check (char_length(note) <= 1000),
  proposed_by uuid references profiles(id) on delete set null,
  decided_by uuid references profiles(id) on delete set null,
  decided_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists inst_partnerships_inst_idx on inst_partnerships (institution_id, status);

create table if not exists inst_audit (
  id bigint generated always as identity primary key,
  institution_id uuid references institutions(id) on delete cascade,
  actor_id uuid references profiles(id) on delete set null,
  action text not null,
  target text not null default '',
  data jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);
create index if not exists inst_audit_inst_idx on inst_audit (institution_id, created_at desc);

-- Aucun accès direct aux tables : tout passe par les fonctions ci-dessous, qui contrôlent les droits.
alter table inst_requests enable row level security;
alter table inst_members enable row level security;
alter table inst_posts enable row level security;
alter table inst_partnerships enable row level security;
alter table inst_audit enable row level security;
revoke all on inst_requests, inst_members, inst_posts, inst_partnerships, inst_audit from anon, authenticated;

create or replace function _inst_rank(p_role text) returns int
language sql immutable as $$
  select case p_role when 'admin' then 7 when 'head' then 6 when 'manager' then 5 when 'faculty_head' then 4 when 'dept_head' then 3 when 'program_head' then 2 when 'teacher' then 1 else 0 end
$$;

-- Rôle actif le plus élevé de la personne connectée dans une université vérifiée (null si aucun).
create or replace function _inst_role(p_inst uuid) returns text
language sql stable security definer set search_path = public as $$
  select m.role from inst_members m
  where m.institution_id = p_inst and m.user_id = auth.uid() and m.revoked_at is null
    and exists (select 1 from institutions i where i.id = p_inst and i.account_status = 'verified')
  order by _inst_rank(m.role) desc limit 1
$$;
revoke all on function _inst_rank(text), _inst_role(uuid) from public, anon;

create or replace function _inst_log(p_inst uuid, p_action text, p_target text, p_data jsonb default '{}'::jsonb) returns void
language sql security definer set search_path = public as $$
  insert into inst_audit (institution_id, actor_id, action, target, data) values (p_inst, auth.uid(), p_action, p_target, coalesce(p_data, '{}'::jsonb))
$$;
revoke all on function _inst_log(uuid, text, text, jsonb) from public, anon, authenticated;

-- 1) Demande d'inscription (tout compte connecté ; rien n'est vérifié à ce stade).
create or replace function inst_request_create(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid; v_name text := trim(coalesce(p->>'name', ''));
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if char_length(v_name) < 3 then raise exception 'Indiquez le nom officiel de l''université'; end if;
  if exists (select 1 from inst_requests where applicant_id = auth.uid() and status in ('submitted', 'in_review')) then
    raise exception 'Une demande est déjà en cours d''examen';
  end if;
  insert into inst_requests (applicant_id, name, level, parent_name, city, country, address, website, contact_email, contact_phone, applicant_title, proofs)
  values (auth.uid(), v_name, coalesce(nullif(p->>'level', ''), 'universite'), left(coalesce(p->>'parent_name', ''), 160), left(coalesce(p->>'city', ''), 80), left(coalesce(p->>'country', ''), 80),
          left(coalesce(p->>'address', ''), 300), left(coalesce(p->>'website', ''), 300), left(coalesce(p->>'contact_email', ''), 200), left(coalesce(p->>'contact_phone', ''), 60),
          left(coalesce(p->>'applicant_title', ''), 120), case when jsonb_typeof(p->'proofs') = 'array' then p->'proofs' else '[]'::jsonb end)
  returning id into v_id;
  perform _inst_log(null, 'demande_inscription', v_id::text, jsonb_build_object('name', v_name));
  return v_id;
end $$;

create or replace function inst_request_my() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'name', r.name, 'level', r.level, 'status', r.status, 'decision_reason', r.decision_reason, 'created_at', r.created_at) order by r.created_at desc), '[]'::jsonb)
  from inst_requests r where r.applicant_id = auth.uid()
$$;

-- 2) Équipe d'administration : liste et décision (seul moyen de rendre une université « vérifiée »).
create or replace function inst_request_list(p_status text default 'submitted') returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_admin_team_member() then raise exception 'Accès réservé à l''équipe d''administration'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'name', r.name, 'level', r.level, 'parent_name', r.parent_name, 'city', r.city, 'country', r.country, 'website', r.website,
      'contact_email', r.contact_email, 'applicant_id', r.applicant_id, 'applicant_name', display_name(r.applicant_id), 'applicant_title', r.applicant_title, 'proofs', r.proofs, 'status', r.status, 'created_at', r.created_at) order by r.created_at)
    from inst_requests r where r.status = coalesce(nullif(p_status, ''), 'submitted')), '[]'::jsonb);
end $$;

create or replace function inst_request_review(p_id uuid, p_decision text, p_reason text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare r inst_requests; v_inst uuid;
begin
  if not is_admin_team_member() then raise exception 'Accès réservé à l''équipe d''administration'; end if;
  if p_decision not in ('in_review', 'approve', 'reject') then raise exception 'Décision inconnue'; end if;
  select * into r from inst_requests where id = p_id for update;
  if not found then raise exception 'Demande introuvable'; end if;
  if r.status in ('approved', 'rejected') then raise exception 'Cette demande est déjà traitée'; end if;
  if p_decision = 'in_review' then
    update inst_requests set status = 'in_review', reviewed_by = auth.uid(), reviewed_at = now() where id = p_id;
    perform notify_user(r.applicant_id, 'institution', 'Demande en cours de vérification', 'Votre demande pour « ' || r.name || ' » est en cours de vérification.', jsonb_build_object('request', p_id));
    return null;
  end if;
  if p_decision = 'reject' then
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez le motif du refus'; end if;
    update inst_requests set status = 'rejected', decision_reason = trim(p_reason), reviewed_by = auth.uid(), reviewed_at = now() where id = p_id;
    perform notify_user(r.applicant_id, 'institution', 'Demande refusée', 'Votre demande pour « ' || r.name || ' » a été refusée : ' || trim(p_reason), jsonb_build_object('request', p_id));
    perform _inst_log(null, 'demande_refusee', p_id::text, jsonb_build_object('reason', p_reason));
    return null;
  end if;
  select id into v_inst from institutions where lower(name) = lower(r.name) limit 1;
  if v_inst is null then
    insert into institutions (name, kind, city, status, source, proposed_by, reviewed_by, reviewed_at, level, address, website, contact_email, contact_phone, account_status)
    values (r.name, 'autre', nullif(r.city, ''), 'verified', 'demande_institutionnelle', r.applicant_id, auth.uid(), now(), r.level, r.address, r.website, r.contact_email, r.contact_phone, 'verified')
    returning id into v_inst;
  else
    update institutions set status = 'verified', account_status = 'verified', level = r.level, address = r.address, website = r.website, contact_email = r.contact_email, contact_phone = r.contact_phone,
      reviewed_by = auth.uid(), reviewed_at = now() where id = v_inst;
  end if;
  update inst_requests set status = 'approved', institution_id = v_inst, reviewed_by = auth.uid(), reviewed_at = now() where id = p_id;
  insert into inst_members (institution_id, user_id, role, granted_by) values (v_inst, r.applicant_id, 'admin', auth.uid());
  perform _inst_log(v_inst, 'universite_validee', p_id::text, jsonb_build_object('name', r.name));
  perform notify_user(r.applicant_id, 'institution', 'Université validée', '« ' || r.name || ' » est validée : configurez votre espace puis activez la page publique.', jsonb_build_object('institution', v_inst));
  return v_inst;
end $$;

-- 3) Espace privé : mes universités, informations, structure.
create or replace function inst_my() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'role', m.role, 'account_status', i.account_status, 'public_page', i.public_page,
      'description', i.description, 'address', i.address, 'website', i.website, 'contact_email', i.contact_email, 'contact_phone', i.contact_phone, 'city', i.city, 'logo_path', i.logo_path,
      'scope_id', m.scope_id) order by i.name), '[]'::jsonb)
  from inst_members m join institutions i on i.id = m.institution_id
  where m.user_id = auth.uid() and m.revoked_at is null
$$;

create or replace function inst_update(p_inst uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if _inst_role(p_inst) not in ('admin', 'head') then raise exception 'Modification réservée aux responsables de l''université'; end if;
  update institutions set
    description = left(coalesce(p->>'description', description), 4000),
    address = left(coalesce(p->>'address', address), 300),
    website = left(coalesce(p->>'website', website), 300),
    contact_email = left(coalesce(p->>'contact_email', contact_email), 200),
    contact_phone = left(coalesce(p->>'contact_phone', contact_phone), 60),
    logo_path = case when p ? 'logo_path' then nullif(p->>'logo_path', '') else logo_path end
  where id = p_inst;
  perform _inst_log(p_inst, 'informations_modifiees', p_inst::text, p - 'logo_path');
end $$;

create or replace function inst_public_set(p_inst uuid, p_public boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if _inst_role(p_inst) not in ('admin', 'head') then raise exception 'Réservé aux responsables de l''université'; end if;
  update institutions set public_page = p_public where id = p_inst and account_status = 'verified';
  perform _inst_log(p_inst, case when p_public then 'page_publique_activee' else 'page_publique_masquee' end, p_inst::text);
end $$;

create or replace function inst_structure(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if _inst_role(p_inst) is null then raise exception 'Accès refusé'; end if;
  return jsonb_build_object(
    'departments', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'status', d.status) order by d.name) from departments d where d.institution_id = p_inst), '[]'::jsonb),
    'members', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'user_id', m.user_id, 'name', display_name(m.user_id), 'role', m.role, 'scope_id', m.scope_id, 'granted_at', m.granted_at) order by _inst_rank(m.role) desc, m.granted_at)
      from inst_members m where m.institution_id = p_inst and m.revoked_at is null and _inst_rank(_inst_role(p_inst)) >= 5), '[]'::jsonb));
end $$;

create or replace function inst_department_add(p_inst uuid, p_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if _inst_role(p_inst) not in ('admin', 'head', 'manager') then raise exception 'Réservé aux gestionnaires de l''université'; end if;
  if char_length(trim(coalesce(p_name, ''))) < 2 then raise exception 'Nom du département requis'; end if;
  insert into departments (institution_id, name, status, proposed_by, reviewed_by, reviewed_at) values (p_inst, trim(p_name), 'verified', auth.uid(), auth.uid(), now())
  on conflict do nothing returning id into v;
  perform _inst_log(p_inst, 'departement_ajoute', coalesce(v::text, ''), jsonb_build_object('name', p_name));
  return v;
end $$;

-- 4) Rôles : on n'accorde jamais un rôle égal ou supérieur au sien (sauf l'administrateur).
create or replace function inst_member_set(p_inst uuid, p_user uuid, p_role text, p_scope uuid default null, p_grant boolean default true) returns void
language plpgsql security definer set search_path = public as $$
declare mine text := _inst_role(p_inst);
begin
  if mine is null or _inst_rank(mine) < 5 then raise exception 'Attribution des rôles réservée aux responsables'; end if;
  if _inst_rank(p_role) = 0 then raise exception 'Rôle inconnu'; end if;
  if mine <> 'admin' and _inst_rank(p_role) >= _inst_rank(mine) then raise exception 'Vous ne pouvez pas accorder un rôle égal ou supérieur au vôtre'; end if;
  if p_scope is not null and not exists (select 1 from departments d where d.id = p_scope and d.institution_id = p_inst) then raise exception 'Ce département n''appartient pas à votre université'; end if;
  if p_grant then
    insert into inst_members (institution_id, user_id, role, scope_id, granted_by) values (p_inst, p_user, p_role, p_scope, auth.uid()) on conflict do nothing;
    perform notify_user(p_user, 'institution', 'Nouveau rôle institutionnel', 'Un rôle vous a été attribué dans votre université.', jsonb_build_object('institution', p_inst));
  else
    if p_role = 'admin' and (select count(*) from inst_members where institution_id = p_inst and role = 'admin' and revoked_at is null) <= 1 then raise exception 'Il doit rester au moins un administrateur'; end if;
    update inst_members set revoked_at = now(), revoked_by = auth.uid()
      where institution_id = p_inst and user_id = p_user and role = p_role and revoked_at is null and coalesce(scope_id, '00000000-0000-0000-0000-000000000000'::uuid) = coalesce(p_scope, '00000000-0000-0000-0000-000000000000'::uuid)
        and (mine = 'admin' or _inst_rank(role) < _inst_rank(mine));
  end if;
  perform _inst_log(p_inst, case when p_grant then 'role_accorde' else 'role_retire' end, p_user::text, jsonb_build_object('role', p_role, 'scope', p_scope));
end $$;

-- 5) Publications : brouillon, en attente, publiée, refusée, archivée. Une publication en attente n'est jamais publique.
create or replace function inst_post_save(p_inst uuid, p_id uuid, p jsonb, p_submit boolean default false) returns uuid
language plpgsql security definer set search_path = public as $$
declare mine text := _inst_role(p_inst); v uuid := p_id; v_kind text := coalesce(nullif(p->>'kind', ''), 'news'); v_dept uuid := nullif(p->>'department_id', '')::uuid; v_status text; old inst_posts;
begin
  if mine is null then raise exception 'Accès refusé'; end if;
  if v_dept is not null and not exists (select 1 from departments d where d.id = v_dept and d.institution_id = p_inst) then raise exception 'Ce département n''appartient pas à l''université'; end if;
  if mine in ('dept_head', 'program_head', 'faculty_head') then
    if v_dept is null then raise exception 'Choisissez votre département'; end if;
    if not exists (select 1 from inst_members m where m.institution_id = p_inst and m.user_id = auth.uid() and m.revoked_at is null and m.scope_id = v_dept) then raise exception 'Ce département ne relève pas de vous'; end if;
  end if;
  v_status := case
    when not p_submit then 'draft'
    when _inst_rank(mine) >= 5 then 'published'
    when mine in ('dept_head', 'faculty_head') and v_kind <> 'official' then 'published'
    else 'pending' end;
  if v is null then
    insert into inst_posts (institution_id, department_id, author_id, kind, title, body, media_path, status, published_at, validated_by, validated_at)
    values (p_inst, v_dept, auth.uid(), v_kind, trim(coalesce(p->>'title', '')), left(coalesce(p->>'body', ''), 8000), nullif(p->>'media_path', ''), v_status,
            case when v_status = 'published' then now() end, case when v_status = 'published' then auth.uid() end, case when v_status = 'published' then now() end) returning id into v;
  else
    select * into old from inst_posts where id = v and institution_id = p_inst for update;
    if not found then raise exception 'Publication introuvable'; end if;
    if old.author_id <> auth.uid() and _inst_rank(mine) < 5 then raise exception 'Vous ne pouvez modifier que vos propres publications'; end if;
    if old.status in ('published', 'archived') then raise exception 'Une publication publiée ne se modifie plus : archivez-la puis créez-en une nouvelle'; end if;
    update inst_posts set department_id = v_dept, kind = v_kind, title = trim(coalesce(p->>'title', title)), body = left(coalesce(p->>'body', body), 8000), media_path = nullif(p->>'media_path', ''),
      status = v_status, published_at = case when v_status = 'published' then now() end, validated_by = case when v_status = 'published' then auth.uid() end, validated_at = case when v_status = 'published' then now() end, updated_at = now()
    where id = v;
  end if;
  perform _inst_log(p_inst, 'publication_' || v_status, v::text, jsonb_build_object('kind', v_kind));
  return v;
end $$;

create or replace function inst_post_review(p_post uuid, p_decision text, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
declare po inst_posts; mine text;
begin
  select * into po from inst_posts where id = p_post for update;
  if not found then raise exception 'Publication introuvable'; end if;
  mine := _inst_role(po.institution_id);
  if mine is null or (_inst_rank(mine) < 5 and not (mine in ('dept_head', 'faculty_head') and po.kind <> 'official' and exists (select 1 from inst_members m where m.institution_id = po.institution_id and m.user_id = auth.uid() and m.revoked_at is null and m.scope_id = po.department_id))) then
    raise exception 'Validation non autorisée pour cette publication';
  end if;
  if p_decision = 'validate' then
    if po.status <> 'pending' then raise exception 'Seule une publication en attente peut être validée'; end if;
    update inst_posts set status = 'published', validated_by = auth.uid(), validated_at = now(), published_at = now(), updated_at = now() where id = p_post;
  elsif p_decision = 'refuse' then
    if po.status <> 'pending' then raise exception 'Seule une publication en attente peut être refusée'; end if;
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez le motif du refus'; end if;
    update inst_posts set status = 'refused', decision_reason = trim(p_reason), updated_at = now() where id = p_post;
  elsif p_decision = 'archive' then
    update inst_posts set status = 'archived', updated_at = now() where id = p_post;
  else raise exception 'Décision inconnue'; end if;
  perform _inst_log(po.institution_id, 'publication_' || p_decision, p_post::text, jsonb_build_object('reason', p_reason));
  if p_decision <> 'archive' then
    perform notify_user(po.author_id, 'institution', case p_decision when 'validate' then 'Publication validée' else 'Publication refusée' end, po.title, jsonb_build_object('post', p_post));
  end if;
end $$;

create or replace function inst_posts_manage(p_inst uuid, p_status text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare mine text := _inst_role(p_inst);
begin
  if mine is null then raise exception 'Accès refusé'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'kind', p.kind, 'status', p.status, 'department_id', p.department_id, 'author', display_name(p.author_id), 'mine', p.author_id = auth.uid(),
      'decision_reason', p.decision_reason, 'created_at', p.created_at, 'published_at', p.published_at) order by p.created_at desc)
    from inst_posts p where p.institution_id = p_inst and (p_status = '' or p.status = p_status)
      and (_inst_rank(mine) >= 5 or p.author_id = auth.uid() or exists (select 1 from inst_members m where m.institution_id = p_inst and m.user_id = auth.uid() and m.revoked_at is null and m.scope_id = p.department_id))), '[]'::jsonb);
end $$;

-- 6) Collaborations entre universités : proposées par un responsable, acceptées par l'autre université.
create or replace function inst_partnership_propose(p_inst uuid, p_partner uuid, p_partner_name text, p_kind text, p_note text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; v_name text := trim(coalesce(p_partner_name, ''));
begin
  if _inst_role(p_inst) not in ('admin', 'head') then raise exception 'Réservé aux responsables de l''université'; end if;
  if p_partner is not null then
    select name into v_name from institutions where id = p_partner and account_status = 'verified';
    if v_name is null then raise exception 'Université partenaire introuvable ou non vérifiée'; end if;
  end if;
  if char_length(coalesce(v_name, '')) < 3 then raise exception 'Nom du partenaire requis'; end if;
  insert into inst_partnerships (institution_id, partner_institution_id, partner_name, kind, note, proposed_by) values (p_inst, p_partner, v_name, coalesce(nullif(p_kind, ''), 'collaboration'), left(coalesce(p_note, ''), 1000), auth.uid()) returning id into v;
  perform _inst_log(p_inst, 'partenariat_propose', v::text, jsonb_build_object('partner', v_name));
  return v;
end $$;

create or replace function inst_partnership_decide(p_id uuid, p_decision text) returns void
language plpgsql security definer set search_path = public as $$
declare pa inst_partnerships;
begin
  select * into pa from inst_partnerships where id = p_id for update;
  if not found then raise exception 'Partenariat introuvable'; end if;
  if p_decision not in ('accept', 'decline', 'end') then raise exception 'Décision inconnue'; end if;
  if not ((p_decision <> 'end' and pa.partner_institution_id is not null and _inst_role(pa.partner_institution_id) in ('admin', 'head'))
       or (p_decision <> 'end' and pa.partner_institution_id is null and is_admin_team_member())
       or (p_decision = 'end' and _inst_role(pa.institution_id) in ('admin', 'head'))) then
    raise exception 'Décision non autorisée';
  end if;
  update inst_partnerships set status = case p_decision when 'accept' then 'active' when 'decline' then 'declined' else 'ended' end, decided_by = auth.uid(), decided_at = now() where id = p_id;
  perform _inst_log(pa.institution_id, 'partenariat_' || p_decision, p_id::text);
end $$;

-- 7) Indicateurs réels : uniquement des comptages de données enregistrées.
create or replace function inst_stats(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if _inst_role(p_inst) is null then raise exception 'Accès refusé'; end if;
  return jsonb_build_object(
    'departments', (select count(*)::int from departments where institution_id = p_inst and status = 'verified'),
    'posts_published', (select count(*)::int from inst_posts where institution_id = p_inst and status = 'published'),
    'posts_pending', (select count(*)::int from inst_posts where institution_id = p_inst and status = 'pending'),
    'members', (select count(*)::int from inst_members where institution_id = p_inst and revoked_at is null),
    'partnerships_active', (select count(*)::int from inst_partnerships where institution_id = p_inst and status = 'active'),
    'partnerships_proposed', (select count(*)::int from inst_partnerships where institution_id = p_inst and status = 'proposed'));
end $$;

create or replace function inst_audit_list(p_inst uuid, p_limit int default 50) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(_inst_rank(_inst_role(p_inst)), 0) < 6 then raise exception 'Journal réservé aux responsables'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('action', a.action, 'target', a.target, 'actor', display_name(a.actor_id), 'at', a.created_at) order by a.created_at desc)
    from (select * from inst_audit where institution_id = p_inst order by created_at desc limit least(greatest(coalesce(p_limit, 50), 1), 200)) a), '[]'::jsonb);
end $$;

-- 8) Pages publiques : seulement les universités vérifiées dont la page est activée ; seules les publications « publiées ».
create or replace function inst_directory() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'city', i.city, 'logo_path', i.logo_path) order by i.name), '[]'::jsonb)
  from institutions i where i.account_status = 'verified' and i.public_page
$$;

create or replace function inst_public_get(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare i institutions;
begin
  select * into i from institutions where id = p_inst and account_status = 'verified' and public_page;
  if not found then return null; end if;
  return jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'city', i.city, 'description', i.description, 'address', i.address, 'website', i.website, 'contact_email', i.contact_email, 'contact_phone', i.contact_phone, 'logo_path', i.logo_path,
    'departments', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name) order by d.name) from departments d where d.institution_id = i.id and d.status = 'verified'), '[]'::jsonb),
    'posts', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'body', p.body, 'media_path', p.media_path, 'department_id', p.department_id, 'published_at', p.published_at,
        'validated', p.validated_by is not null) order by p.published_at desc)
      from (select * from inst_posts where institution_id = i.id and status = 'published' order by published_at desc limit 50) p), '[]'::jsonb),
    'partnerships', coalesce((select jsonb_agg(jsonb_build_object('name', pa.partner_name, 'kind', pa.kind) order by pa.partner_name) from inst_partnerships pa where pa.institution_id = i.id and pa.status = 'active'), '[]'::jsonb));
end $$;

do $$ declare f text; begin
  foreach f in array array['inst_request_create(jsonb)', 'inst_request_my()', 'inst_request_list(text)', 'inst_request_review(uuid,text,text)', 'inst_my()', 'inst_update(uuid,jsonb)', 'inst_public_set(uuid,boolean)', 'inst_structure(uuid)',
    'inst_department_add(uuid,text)', 'inst_member_set(uuid,uuid,text,uuid,boolean)', 'inst_post_save(uuid,uuid,jsonb,boolean)', 'inst_post_review(uuid,text,text)', 'inst_posts_manage(uuid,text)',
    'inst_partnership_propose(uuid,uuid,text,text,text)', 'inst_partnership_decide(uuid,text)', 'inst_stats(uuid)', 'inst_audit_list(uuid,int)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  foreach f in array array['inst_directory()', 'inst_public_get(uuid)'] loop
    execute format('revoke all on function %s from public', f);
    execute format('grant execute on function %s to anon, authenticated', f);
  end loop;
end $$;
