-- Additif : compléments de l'espace Université et restriction de la recherche de comptes.
-- Recherche restreinte ; historique et mission ; filières ; suspension ; suivi des collaborations ; validation des publications
-- officielles des départements ; logo et justificatifs.

-- 1. Recherche d'un compte : e-mail exact (n'importe quel compte), ou nom limité aux comptes déjà rattachés à CETTE université.
create or replace function inst_user_find(p_inst uuid, p_query text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare q text := lower(trim(coalesce(p_query, ''))); mine text := _inst_role(p_inst);
begin
  if mine is null or _inst_rank(mine) < 5 then raise exception 'Recherche réservée aux responsables de l''université'; end if;
  if char_length(q) < 3 then raise exception 'Saisissez au moins 3 caractères'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'hint', s.hint)) from (
    select p.id, p.name, left(split_part(p.email, '@', 1), 2) || '***@' || split_part(p.email, '@', 2) as hint
    from profiles p
    where not coalesce(p.suspended, false) and (
      lower(p.email) = q
      or (position(q in lower(p.name)) > 0 and (
            p.institution_id = p_inst
            or exists (select 1 from departments d where d.id = p.department_id and d.institution_id = p_inst)
            or exists (select 1 from inst_members m where m.institution_id = p_inst and m.user_id = p.id and m.revoked_at is null))))
    order by p.name limit 8) s), '[]'::jsonb);
end $$;

-- 2. Historique, mission, motif de suspension.
alter table institutions add column if not exists history text not null default '' check (char_length(history) <= 4000);
alter table institutions add column if not exists mission text not null default '' check (char_length(mission) <= 3000);
alter table institutions add column if not exists suspended_reason text not null default '' check (char_length(suspended_reason) <= 500);

create or replace function inst_update(p_inst uuid, p jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare v_logo text := nullif(p->>'logo_path', '');
begin
  if not _inst_has(p_inst, array['admin', 'head']) then raise exception 'Modification réservée aux responsables de l''université'; end if;
  if v_logo is not null and split_part(v_logo, '/', 1) <> p_inst::text then raise exception 'Ce fichier n''appartient pas à votre université'; end if;
  update institutions set
    description = left(coalesce(p->>'description', description), 4000),
    history = left(coalesce(p->>'history', history), 4000),
    mission = left(coalesce(p->>'mission', mission), 3000),
    address = left(coalesce(p->>'address', address), 300),
    website = left(coalesce(p->>'website', website), 300),
    contact_email = left(coalesce(p->>'contact_email', contact_email), 200),
    contact_phone = left(coalesce(p->>'contact_phone', contact_phone), 60),
    logo_path = case when p ? 'logo_path' then v_logo else logo_path end
  where id = p_inst;
  perform _inst_log(p_inst, 'informations_modifiees', p_inst::text, p - 'logo_path');
end $$;

create or replace function inst_my() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'role', m.role, 'account_status', i.account_status, 'public_page', i.public_page,
      'description', i.description, 'history', i.history, 'mission', i.mission, 'suspended_reason', i.suspended_reason,
      'address', i.address, 'website', i.website, 'contact_email', i.contact_email, 'contact_phone', i.contact_phone, 'city', i.city, 'logo_path', i.logo_path,
      'scope_id', m.scope_id) order by i.name), '[]'::jsonb)
  from inst_members m join institutions i on i.id = m.institution_id
  where m.user_id = auth.uid() and m.revoked_at is null
$$;

-- 3. Filières.
create table if not exists inst_programs (
  id uuid primary key default gen_random_uuid(),
  institution_id uuid not null references institutions(id) on delete cascade,
  department_id uuid references departments(id) on delete set null,
  name text not null check (char_length(btrim(name)) between 2 and 160),
  level text not null default '' check (char_length(level) <= 80),
  description text not null default '' check (char_length(description) <= 2000),
  created_at timestamptz not null default now()
);
create index if not exists inst_programs_inst_idx on inst_programs (institution_id, name);
create index if not exists inst_programs_dept_idx on inst_programs (department_id);
alter table inst_programs enable row level security;
revoke all on inst_programs from anon, authenticated;

create or replace function inst_program_save(p_inst uuid, p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; v_dept uuid := nullif(p->>'department_id', '')::uuid;
begin
  if not _inst_has(p_inst, array['admin', 'head', 'manager']) then raise exception 'Réservé aux gestionnaires de l''université'; end if;
  if v_dept is not null and not exists (select 1 from departments d where d.id = v_dept and d.institution_id = p_inst) then raise exception 'Ce département n''appartient pas à votre université'; end if;
  if v is null then
    insert into inst_programs (institution_id, department_id, name, level, description)
    values (p_inst, v_dept, trim(coalesce(p->>'name', '')), left(coalesce(p->>'level', ''), 80), left(coalesce(p->>'description', ''), 2000)) returning id into v;
  else
    update inst_programs set department_id = v_dept, name = trim(coalesce(p->>'name', name)), level = left(coalesce(p->>'level', level), 80), description = left(coalesce(p->>'description', description), 2000)
      where id = v and institution_id = p_inst;
    if not found then raise exception 'Filière introuvable'; end if;
  end if;
  perform _inst_log(p_inst, 'filiere_enregistree', v::text, '{}'::jsonb);
  return v;
end $$;

create or replace function inst_program_delete(p_inst uuid, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _inst_has(p_inst, array['admin', 'head', 'manager']) then raise exception 'Réservé aux gestionnaires de l''université'; end if;
  delete from inst_programs where id = p_id and institution_id = p_inst;
  if not found then raise exception 'Filière introuvable'; end if;
  perform _inst_log(p_inst, 'filiere_supprimee', p_id::text, '{}'::jsonb);
end $$;

create or replace function inst_structure(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if _inst_role(p_inst) is null then raise exception 'Accès refusé'; end if;
  return jsonb_build_object(
    'departments', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'status', d.status) order by d.name) from departments d where d.institution_id = p_inst), '[]'::jsonb),
    'units', coalesce((select jsonb_agg(jsonb_build_object('id', u.id, 'name', u.name, 'level', u.level) order by u.name) from institutions u where u.parent_id = p_inst), '[]'::jsonb),
    'programs', coalesce((select jsonb_agg(jsonb_build_object('id', g.id, 'name', g.name, 'level', g.level, 'description', g.description, 'department_id', g.department_id,
        'department', (select name from departments where id = g.department_id)) order by g.name) from inst_programs g where g.institution_id = p_inst), '[]'::jsonb),
    'members', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'user_id', m.user_id, 'name', display_name(m.user_id), 'role', m.role, 'scope_id', m.scope_id, 'granted_at', m.granted_at) order by _inst_rank(m.role) desc, m.granted_at)
      from inst_members m where m.institution_id = p_inst and m.revoked_at is null and _inst_rank(_inst_role(p_inst)) >= 5), '[]'::jsonb));
end $$;

create or replace function inst_public_get(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare i institutions;
begin
  select * into i from institutions where id = p_inst and account_status = 'verified' and public_page;
  if not found then return null; end if;
  return jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'city', i.city, 'description', i.description, 'history', i.history, 'mission', i.mission,
    'address', i.address, 'website', i.website, 'contact_email', i.contact_email, 'contact_phone', i.contact_phone, 'logo_path', i.logo_path,
    'units', coalesce((select jsonb_agg(jsonb_build_object('name', u.name, 'level', u.level) order by u.name) from institutions u where u.parent_id = i.id and u.account_status = 'verified'), '[]'::jsonb),
    'departments', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name) order by d.name) from departments d where d.institution_id = i.id and d.status = 'verified'), '[]'::jsonb),
    'programs', coalesce((select jsonb_agg(jsonb_build_object('name', g.name, 'level', g.level, 'description', g.description) order by g.name) from inst_programs g where g.institution_id = i.id), '[]'::jsonb),
    'posts', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'body', p.body, 'media_path', p.media_path, 'department_id', p.department_id, 'published_at', p.published_at,
        'validated', p.validated_by is not null) order by p.published_at desc)
      from (select * from inst_posts where institution_id = i.id and status = 'published' order by published_at desc limit 100) p), '[]'::jsonb),
    'partnerships', coalesce((select jsonb_agg(jsonb_build_object('name', x.name, 'kind', x.kind) order by x.name) from (
        select pa.partner_name as name, pa.kind from inst_partnerships pa where pa.institution_id = i.id and pa.status = 'active'
        union
        select o.name, pa.kind from inst_partnerships pa join institutions o on o.id = pa.institution_id where pa.partner_institution_id = i.id and pa.status = 'active') x), '[]'::jsonb));
end $$;

-- 4. Suspension (équipe d'administration) : l'université suspendue perd page publique et droits tant qu'elle n'est pas rétablie.
create or replace function inst_suspend(p_inst uuid, p_suspend boolean, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
begin
  if not coalesce(has_admin_permission('institutions.manage'), false) then raise exception 'Accès réservé à la gestion des établissements'; end if;
  if p_suspend then
    if char_length(trim(coalesce(p_reason, ''))) < 3 then raise exception 'Indiquez le motif de la suspension'; end if;
    update institutions set account_status = 'suspended', suspended_reason = left(trim(p_reason), 500) where id = p_inst and account_status = 'verified';
  else
    update institutions set account_status = 'verified', suspended_reason = '' where id = p_inst and account_status = 'suspended';
  end if;
  if not found then raise exception 'Université introuvable ou déjà dans cet état'; end if;
  perform _inst_log(p_inst, case when p_suspend then 'universite_suspendue' else 'universite_retablie' end, p_inst::text, jsonb_build_object('reason', p_reason));
end $$;

create or replace function inst_admin_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not coalesce(has_admin_permission('institutions.manage'), false) then raise exception 'Accès réservé à la gestion des établissements'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'name', i.name, 'level', i.level, 'account_status', i.account_status, 'reason', i.suspended_reason) order by i.name)
    from institutions i where i.account_status in ('verified', 'suspended') and i.parent_id is null), '[]'::jsonb);
end $$;

-- 5. Suivi des collaborations (envoyées et reçues).
create or replace function inst_partnerships_list(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare boss boolean := _inst_has(p_inst, array['admin', 'head']);
begin
  if _inst_role(p_inst) is null then raise exception 'Accès refusé'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', pa.id, 'incoming', pa.institution_id <> p_inst,
      'partner', case when pa.institution_id = p_inst then pa.partner_name else (select name from institutions where id = pa.institution_id) end,
      'kind', pa.kind, 'status', pa.status, 'note', pa.note,
      'can_decide', boss and pa.status = 'proposed' and pa.partner_institution_id = p_inst,
      'can_end', boss and pa.status = 'active' and pa.institution_id = p_inst) order by pa.status, pa.partner_name)
    from inst_partnerships pa where pa.institution_id = p_inst or pa.partner_institution_id = p_inst), '[]'::jsonb);
end $$;

-- 6. Publications officielles de départements en attente de l'université.
create or replace function inst_dept_posts_pending(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(_inst_rank(_inst_role(p_inst)), 0) < 5 then raise exception 'Réservé aux responsables de l''université'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'body', p.body, 'department', d.name, 'author', display_name(p.author_id), 'created_at', p.created_at) order by p.created_at)
    from dept_posts p join departments d on d.id = p.department_id where d.institution_id = p_inst and p.kind = 'official' and p.status = 'pending'), '[]'::jsonb);
end $$;

-- 7. Logo (public) et justificatifs (privés).
grant execute on function _inst_has(uuid, text[]) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('inst-logos', 'inst-logos', true, 2097152, array['image/jpeg', 'image/png', 'image/webp']) on conflict (id) do nothing;
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('inst-proofs', 'inst-proofs', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf']) on conflict (id) do nothing;

drop policy if exists "logo universite : depot" on storage.objects;
create policy "logo universite : depot" on storage.objects for insert to authenticated
  with check (bucket_id = 'inst-logos' and (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' and _inst_has(((storage.foldername(name))[1])::uuid, array['admin', 'head']));
drop policy if exists "justificatifs : depot" on storage.objects;
create policy "justificatifs : depot" on storage.objects for insert to authenticated
  with check (bucket_id = 'inst-proofs' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "justificatifs : lecture" on storage.objects;
create policy "justificatifs : lecture" on storage.objects for select to authenticated
  using (bucket_id = 'inst-proofs' and ((storage.foldername(name))[1] = auth.uid()::text or coalesce(has_admin_permission('institutions.manage'), false)));

create or replace function inst_request_attach(p_id uuid, p_path text, p_name text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if split_part(coalesce(p_path, ''), '/', 1) <> coalesce(auth.uid()::text, '-') then raise exception 'Ce fichier n''est pas le vôtre'; end if;
  update inst_requests set proofs = proofs || jsonb_build_array(jsonb_build_object('path', p_path, 'name', left(coalesce(p_name, ''), 160)))
    where id = p_id and applicant_id = auth.uid() and status in ('submitted', 'in_review') and jsonb_array_length(proofs) < 5;
  if not found then raise exception 'Justificatif refusé : demande close, étrangère, ou déjà 5 fichiers'; end if;
end $$;

-- 8. Mes demandes (avec leurs justificatifs) et mes publications (avec leur texte, pour les corriger).
create or replace function inst_request_my() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'name', r.name, 'level', r.level, 'status', r.status, 'decision_reason', r.decision_reason, 'proofs', r.proofs, 'created_at', r.created_at) order by r.created_at desc), '[]'::jsonb)
  from inst_requests r where r.applicant_id = auth.uid()
$$;

create or replace function inst_posts_manage(p_inst uuid, p_status text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare mine text := _inst_role(p_inst);
begin
  if mine is null then raise exception 'Accès refusé'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'body', p.body, 'kind', p.kind, 'status', p.status, 'department_id', p.department_id, 'author', display_name(p.author_id), 'mine', p.author_id = auth.uid(),
      'decision_reason', p.decision_reason, 'created_at', p.created_at, 'published_at', p.published_at) order by p.created_at desc)
    from inst_posts p where p.institution_id = p_inst and (p_status = '' or p.status = p_status)
      and (_inst_rank(mine) >= 5 or p.author_id = auth.uid() or exists (select 1 from inst_members m where m.institution_id = p_inst and m.user_id = auth.uid() and m.revoked_at is null and m.scope_id = p.department_id))), '[]'::jsonb);
end $$;

do $$ declare f text; begin
  foreach f in array array['inst_program_save(uuid,uuid,jsonb)', 'inst_program_delete(uuid,uuid)', 'inst_suspend(uuid,boolean,text)', 'inst_admin_list()',
    'inst_partnerships_list(uuid)', 'inst_dept_posts_pending(uuid)', 'inst_request_attach(uuid,text,text)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;

-- Les demandes d'université (et leurs justificatifs) étaient ouvertes à tout agent d'administration (Support, Finance…) : elles sont
-- réservées à l'administrateur et aux agents ayant la permission « institutions.manage ». Modification en place des fonctions en vigueur.
do $patch$
declare t record; v_def text;
begin
  for t in select * from (values
      ('inst_request_list', 'not is_admin_team_member()', 'not has_admin_permission(''institutions.manage'')'),
      ('inst_request_review', 'not is_admin_team_member()', 'not has_admin_permission(''institutions.manage'')'),
      ('inst_partnership_decide', 'coalesce(is_admin_team_member(), false)', 'coalesce(has_admin_permission(''institutions.manage''), false)')
    ) x(fn, ancien, nouveau) loop
    select pg_get_functiondef(p.oid) into strict v_def from pg_proc p where p.pronamespace = 'public'::regnamespace and p.proname = t.fn;
    if position(t.nouveau in v_def) > 0 then continue; end if;
    if position(t.ancien in v_def) = 0 then raise exception 'Protection attendue introuvable dans %', t.fn; end if;
    execute replace(v_def, t.ancien, t.nouveau);
  end loop;
end $patch$;
