-- Additif : page publique officielle du département, publications avec validation, contributeurs.
-- S'appuie sur les rattachements existants (department_accounts, _dept_attachment_state) : aucun accès direct aux tables,
-- tout passe par des fonctions qui vérifient les droits côté serveur. Un département ne lit ni n'écrit jamais un autre département.

alter table departments add column if not exists public_page boolean not null default false;
alter table departments add column if not exists description text not null default '' check (char_length(description) <= 4000);
alter table departments add column if not exists mission text not null default '' check (char_length(mission) <= 2000);
alter table departments add column if not exists contact_email text not null default '' check (char_length(contact_email) <= 200);
alter table departments add column if not exists website text not null default '' check (char_length(website) <= 300);

create table if not exists dept_posts (
  id uuid primary key default gen_random_uuid(),
  department_id uuid not null references departments(id) on delete cascade,
  author_id uuid not null references profiles(id) on delete restrict,
  kind text not null default 'news' check (kind in ('news', 'event', 'project', 'innovation', 'publication', 'opportunity', 'collaboration', 'official')),
  title text not null check (char_length(title) between 3 and 160),
  body text not null default '' check (char_length(body) <= 8000),
  status text not null default 'draft' check (status in ('draft', 'pending', 'published', 'refused', 'archived')),
  decision_reason text,
  validated_by uuid references profiles(id) on delete set null,
  validated_at timestamptz,
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists dept_posts_dept_idx on dept_posts (department_id, status, published_at desc);

create table if not exists dept_contributors (
  id uuid primary key default gen_random_uuid(),
  department_id uuid not null references departments(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  role text not null default 'contributor' check (role in ('contributor')),
  granted_by uuid references profiles(id) on delete set null,
  granted_at timestamptz not null default now(),
  revoked_at timestamptz,
  revoked_by uuid references profiles(id) on delete set null
);
create unique index if not exists dept_contributors_active_key on dept_contributors (department_id, user_id) where revoked_at is null;

create table if not exists dept_audit (
  id bigint generated always as identity primary key,
  department_id uuid references departments(id) on delete cascade,
  actor_id uuid references profiles(id) on delete set null,
  action text not null,
  target text not null default '',
  created_at timestamptz not null default now()
);
create index if not exists dept_audit_idx on dept_audit (department_id, created_at desc);

alter table dept_posts enable row level security;
alter table dept_contributors enable row level security;
alter table dept_audit enable row level security;
revoke all on dept_posts, dept_contributors, dept_audit from anon, authenticated;

-- Responsable : compte Département correctement rattaché à CE département.
create or replace function _dept_is_head(p_dept uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from department_accounts a where a.user_id = auth.uid() and a.department_id = p_dept)
    and _dept_attachment_state(auth.uid()) = 'ok' and coalesce(current_role_name()::text, '') = 'dept'
$$;

create or replace function _dept_is_contributor(p_dept uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from dept_contributors c where c.department_id = p_dept and c.user_id = auth.uid() and c.revoked_at is null)
$$;

-- Responsable de l'université de ce département : peut valider les publications « officielles ».
create or replace function _dept_inst_admin(p_dept uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(_inst_rank(_inst_role((select institution_id from departments where id = p_dept))), 0) >= 5
$$;

create or replace function _dept_log(p_dept uuid, p_action text, p_target text) returns void
language sql security definer set search_path = public as $$
  insert into dept_audit (department_id, actor_id, action, target) values (p_dept, auth.uid(), p_action, p_target)
$$;
revoke all on function _dept_is_head(uuid), _dept_is_contributor(uuid), _dept_inst_admin(uuid), _dept_log(uuid, text, text) from public, anon;

-- Ma page de département (privé) et mise à jour.
create or replace function dept_page_mine(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d departments;
begin
  if not (_dept_is_head(p_dept) or _dept_is_contributor(p_dept) or _dept_inst_admin(p_dept) or is_admin_team_member()) then raise exception 'Accès refusé'; end if;
  select * into d from departments where id = p_dept;
  if not found then raise exception 'Département introuvable'; end if;
  return jsonb_build_object('id', d.id, 'name', d.name, 'status', d.status, 'public_page', d.public_page, 'description', d.description, 'mission', d.mission, 'contact_email', d.contact_email, 'website', d.website);
end $$;

create or replace function dept_page_update(p_dept uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _dept_is_head(p_dept) then raise exception 'Modification réservée au responsable du département'; end if;
  update departments set
    description = left(coalesce(p->>'description', description), 4000),
    mission = left(coalesce(p->>'mission', mission), 2000),
    contact_email = left(coalesce(p->>'contact_email', contact_email), 200),
    website = left(coalesce(p->>'website', website), 300)
  where id = p_dept;
  perform _dept_log(p_dept, 'page_modifiee', p_dept::text);
end $$;

create or replace function dept_page_publish(p_dept uuid, p_public boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _dept_is_head(p_dept) then raise exception 'Réservé au responsable du département'; end if;
  update departments set public_page = p_public where id = p_dept and status = 'verified';
  perform _dept_log(p_dept, case when p_public then 'page_publique_activee' else 'page_publique_masquee' end, p_dept::text);
end $$;

-- Page publique : département vérifié + page activée ; uniquement les publications publiées.
create or replace function dept_page_public(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d departments;
begin
  select * into d from departments where id = p_dept and status = 'verified' and public_page;
  if not found then return null; end if;
  return jsonb_build_object('id', d.id, 'name', d.name, 'description', d.description, 'mission', d.mission, 'contact_email', d.contact_email, 'website', d.website,
    'institution', (select name from institutions where id = d.institution_id),
    'posts', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'body', p.body, 'published_at', p.published_at) order by p.published_at desc)
      from (select * from dept_posts where department_id = d.id and status = 'published' order by published_at desc limit 50) p), '[]'::jsonb));
end $$;

-- Publications : le responsable publie ses contenus ordinaires ; un contributeur propose (en attente) ; un contenu « officiel » exige l'université.
create or replace function dept_post_save(p_dept uuid, p_id uuid, p jsonb, p_submit boolean default false) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; v_kind text := coalesce(nullif(p->>'kind', ''), 'news'); v_status text; head boolean := _dept_is_head(p_dept); old dept_posts;
begin
  if not (head or _dept_is_contributor(p_dept)) then raise exception 'Accès refusé à ce département'; end if;
  v_status := case when not p_submit then 'draft' when head and v_kind <> 'official' then 'published' else 'pending' end;
  if v is null then
    insert into dept_posts (department_id, author_id, kind, title, body, status, published_at, validated_by, validated_at)
    values (p_dept, auth.uid(), v_kind, trim(coalesce(p->>'title', '')), left(coalesce(p->>'body', ''), 8000), v_status,
            case when v_status = 'published' then now() end, case when v_status = 'published' then auth.uid() end, case when v_status = 'published' then now() end) returning id into v;
  else
    select * into old from dept_posts where id = v and department_id = p_dept for update;
    if not found then raise exception 'Publication introuvable'; end if;
    if old.author_id <> auth.uid() and not head then raise exception 'Vous ne pouvez modifier que vos propres publications'; end if;
    if old.status in ('published', 'archived') then raise exception 'Une publication publiée ne se modifie plus : archivez-la puis créez-en une nouvelle'; end if;
    update dept_posts set kind = v_kind, title = trim(coalesce(p->>'title', title)), body = left(coalesce(p->>'body', body), 8000), status = v_status,
      published_at = case when v_status = 'published' then now() end, validated_by = case when v_status = 'published' then auth.uid() end,
      validated_at = case when v_status = 'published' then now() end, updated_at = now() where id = v;
  end if;
  perform _dept_log(p_dept, 'publication_' || v_status, v::text);
  return v;
end $$;

create or replace function dept_post_review(p_post uuid, p_decision text, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
declare po dept_posts;
begin
  select * into po from dept_posts where id = p_post for update;
  if not found then raise exception 'Publication introuvable'; end if;
  -- un contenu officiel ne se valide que par l'université ; les autres par le responsable du département
  if not ((po.kind <> 'official' and _dept_is_head(po.department_id)) or _dept_inst_admin(po.department_id)) then raise exception 'Validation non autorisée pour cette publication'; end if;
  if p_decision = 'validate' then
    if po.status <> 'pending' then raise exception 'Seule une publication en attente peut être validée'; end if;
    update dept_posts set status = 'published', validated_by = auth.uid(), validated_at = now(), published_at = now(), updated_at = now() where id = p_post;
  elsif p_decision = 'refuse' then
    if po.status <> 'pending' then raise exception 'Seule une publication en attente peut être refusée'; end if;
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez le motif du refus'; end if;
    update dept_posts set status = 'refused', decision_reason = trim(p_reason), updated_at = now() where id = p_post;
  elsif p_decision = 'archive' then
    update dept_posts set status = 'archived', updated_at = now() where id = p_post;
  else raise exception 'Décision inconnue'; end if;
  perform _dept_log(po.department_id, 'publication_' || p_decision, p_post::text);
  if p_decision <> 'archive' then
    perform notify_user(po.author_id, 'department', case p_decision when 'validate' then 'Publication validée' else 'Publication refusée' end, po.title, jsonb_build_object('post', p_post));
  end if;
end $$;

create or replace function dept_posts_manage(p_dept uuid, p_status text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare head boolean := _dept_is_head(p_dept);
begin
  if not (head or _dept_is_contributor(p_dept) or _dept_inst_admin(p_dept)) then raise exception 'Accès refusé à ce département'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'kind', p.kind, 'status', p.status, 'author', display_name(p.author_id), 'mine', p.author_id = auth.uid(),
      'decision_reason', p.decision_reason, 'created_at', p.created_at) order by p.created_at desc)
    from dept_posts p where p.department_id = p_dept and (p_status = '' or p.status = p_status) and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())), '[]'::jsonb);
end $$;

-- Contributeurs : le responsable du département désigne (ou retire) des enseignants/étudiants de son propre département.
create or replace function dept_contributor_set(p_dept uuid, p_user uuid, p_grant boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _dept_is_head(p_dept) then raise exception 'Réservé au responsable du département'; end if;
  if p_grant then
    if not exists (select 1 from profiles where id = p_user and department_id = p_dept) then raise exception 'Cette personne n''est pas rattachée à votre département'; end if;
    insert into dept_contributors (department_id, user_id, granted_by) values (p_dept, p_user, auth.uid()) on conflict do nothing;
    perform notify_user(p_user, 'department', 'Vous pouvez contribuer', 'Le responsable de votre département vous autorise à proposer des publications.', jsonb_build_object('department', p_dept));
  else
    update dept_contributors set revoked_at = now(), revoked_by = auth.uid() where department_id = p_dept and user_id = p_user and revoked_at is null;
  end if;
  perform _dept_log(p_dept, case when p_grant then 'contributeur_ajoute' else 'contributeur_retire' end, p_user::text);
end $$;

create or replace function dept_contributors_list(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not (_dept_is_head(p_dept) or _dept_inst_admin(p_dept)) then raise exception 'Accès refusé'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', c.user_id, 'name', display_name(c.user_id), 'granted_at', c.granted_at) order by c.granted_at)
    from dept_contributors c where c.department_id = p_dept and c.revoked_at is null), '[]'::jsonb);
end $$;

create or replace function dept_candidates(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _dept_is_head(p_dept) then raise exception 'Réservé au responsable du département'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', p.id, 'name', coalesce(p.name, '')) order by p.name)
    from (select id, name from profiles where department_id = p_dept and id <> auth.uid() and not coalesce(suspended, false) order by name limit 100) p), '[]'::jsonb);
end $$;

do $$ declare f text; begin
  foreach f in array array['dept_page_mine(uuid)', 'dept_page_update(uuid,jsonb)', 'dept_page_publish(uuid,boolean)', 'dept_post_save(uuid,uuid,jsonb,boolean)', 'dept_post_review(uuid,text,text)',
    'dept_posts_manage(uuid,text)', 'dept_contributor_set(uuid,uuid,boolean)', 'dept_contributors_list(uuid)', 'dept_candidates(uuid)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
  revoke all on function dept_page_public(uuid) from public;
  grant execute on function dept_page_public(uuid) to anon, authenticated;
end $$;
