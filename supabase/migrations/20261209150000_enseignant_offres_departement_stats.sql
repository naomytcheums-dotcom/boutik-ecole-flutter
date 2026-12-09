-- Additif : statistiques des publications d'un département ; offres de l'enseignant (mentorat, expertise, formation) avec demandes ; carnet d'idées/inventions privé.
-- Aucun accès direct aux tables : tout passe par des fonctions qui contrôlent les droits (même modèle que les migrations précédentes).

-- 1. Statistiques de publications du département (responsable, contributeur ou administrateur de l'université du département).
create or replace function dept_posts_stats(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare head boolean := _dept_is_head(p_dept);
begin
  if not (head or _dept_is_contributor(p_dept) or _dept_inst_admin(p_dept)) then raise exception 'Accès refusé à ce département'; end if;
  return jsonb_build_object(
    'total', (select count(*) from dept_posts p where p.department_id = p_dept and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())),
    'published', (select count(*) from dept_posts p where p.department_id = p_dept and p.status = 'published' and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())),
    'pending', (select count(*) from dept_posts p where p.department_id = p_dept and p.status = 'pending' and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())),
    'refused', (select count(*) from dept_posts p where p.department_id = p_dept and p.status = 'refused' and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())),
    'by_kind', coalesce((select jsonb_object_agg(k, n) from (
        select p.kind k, count(*) n from dept_posts p
        where p.department_id = p_dept and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid()) group by p.kind) s), '{}'::jsonb),
    'contributors', case when head or _dept_inst_admin(p_dept) then (select count(*) from dept_contributors c where c.department_id = p_dept and c.revoked_at is null) else null end
  );
end $$;

-- 2. Offres de l'enseignant.
create table if not exists teacher_offers (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  kind text not null check (kind in ('mentoring', 'expertise', 'training')),
  title text not null check (char_length(btrim(title)) between 3 and 160),
  description text not null default '' check (char_length(description) <= 2000),
  price_fcfa integer check (price_fcfa is null or price_fcfa >= 0),
  mode text not null default 'online' check (mode in ('online', 'onsite', 'both')),
  status text not null default 'published' check (status in ('published', 'closed')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_offers_teacher on teacher_offers (teacher_id, status);
create index if not exists teacher_offers_kind on teacher_offers (kind, status, created_at desc);

create table if not exists teacher_offer_requests (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references teacher_offers(id) on delete cascade,
  requester_id uuid not null references profiles(id) on delete cascade,
  message text not null default '' check (char_length(message) <= 1500),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'declined')),
  created_at timestamptz not null default now(),
  decided_at timestamptz,
  unique (offer_id, requester_id)
);

create table if not exists teacher_notebook (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  kind text not null default 'idea' check (kind in ('idea', 'invention')),
  title text not null check (char_length(btrim(title)) between 3 and 160),
  body text not null default '' check (char_length(body) <= 6000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists teacher_notebook_teacher on teacher_notebook (teacher_id, created_at desc);

alter table teacher_offers enable row level security;
alter table teacher_offer_requests enable row level security;
alter table teacher_notebook enable row level security;
revoke all on teacher_offers, teacher_offer_requests, teacher_notebook from anon, authenticated;

create or replace function teacher_offer_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; k text := coalesce(nullif(p->>'kind', ''), 'mentoring'); m text := coalesce(nullif(p->>'mode', ''), 'online');
        pr integer := nullif(regexp_replace(coalesce(p->>'price_fcfa', ''), '[^0-9]', '', 'g'), '')::integer;
begin
  if not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  if k not in ('mentoring', 'expertise', 'training') then raise exception 'Type d''offre inconnu'; end if;
  if m not in ('online', 'onsite', 'both') then raise exception 'Mode inconnu'; end if;
  if v is null then
    insert into teacher_offers (teacher_id, kind, title, description, price_fcfa, mode) values (auth.uid(), k, trim(coalesce(p->>'title', '')), left(coalesce(p->>'description', ''), 2000), pr, m) returning id into v;
  else
    update teacher_offers set kind = k, title = trim(coalesce(p->>'title', title)), description = left(coalesce(p->>'description', description), 2000), price_fcfa = pr, mode = m,
      status = coalesce(nullif(p->>'status', ''), status) where id = v and teacher_id = auth.uid();
    if not found then raise exception 'Offre introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_offers_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', o.id, 'kind', o.kind, 'title', o.title, 'description', o.description, 'price_fcfa', o.price_fcfa, 'mode', o.mode, 'status', o.status,
    'requests', (select count(*) from teacher_offer_requests r where r.offer_id = o.id and r.status = 'pending')) order by o.created_at desc), '[]'::jsonb)
  from teacher_offers o where o.teacher_id = auth.uid() and _is_teacher(auth.uid())
$$;

-- Offres publiées d'un enseignant validé (tout compte connecté).
create or replace function teacher_offers_public(p_teacher uuid default null, p_kind text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', o.id, 'teacher_id', o.teacher_id, 'teacher', display_name(o.teacher_id), 'kind', o.kind, 'title', o.title,
      'description', o.description, 'price_fcfa', o.price_fcfa, 'mode', o.mode,
      'requested', exists (select 1 from teacher_offer_requests r where r.offer_id = o.id and r.requester_id = auth.uid())) order by o.created_at desc)
    from teacher_offers o
    where o.status = 'published' and _is_teacher(o.teacher_id) and (p_teacher is null or o.teacher_id = p_teacher) and (p_kind = '' or o.kind = p_kind)), '[]'::jsonb);
end $$;

create or replace function teacher_offer_request(p_offer uuid, p_message text) returns void
language plpgsql security definer set search_path = public as $$
declare o teacher_offers;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into o from teacher_offers where id = p_offer and status = 'published' and _is_teacher(teacher_id);
  if not found then raise exception 'Offre introuvable ou fermée'; end if;
  if o.teacher_id = auth.uid() then raise exception 'Vous ne pouvez pas demander votre propre offre'; end if;
  insert into teacher_offer_requests (offer_id, requester_id, message) values (p_offer, auth.uid(), left(coalesce(p_message, ''), 1500))
    on conflict (offer_id, requester_id) do nothing;
  if not found then raise exception 'Demande déjà envoyée'; end if;
  perform notify_user(o.teacher_id, 'teacher', 'Nouvelle demande', display_name(auth.uid()) || ' souhaite « ' || o.title || ' ».', jsonb_build_object('offer', p_offer));
end $$;

create or replace function teacher_offer_requests_list(p_offer uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not exists (select 1 from teacher_offers where id = p_offer and teacher_id = auth.uid()) then raise exception 'Accès refusé à cette offre'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'requester', display_name(r.requester_id), 'message', r.message, 'status', r.status, 'created_at', r.created_at) order by r.created_at desc)
    from teacher_offer_requests r where r.offer_id = p_offer), '[]'::jsonb);
end $$;

create or replace function teacher_offer_request_decide(p_request uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
declare r teacher_offer_requests; o teacher_offers;
begin
  select * into r from teacher_offer_requests where id = p_request;
  if not found then raise exception 'Demande introuvable'; end if;
  select * into o from teacher_offers where id = r.offer_id and teacher_id = auth.uid();
  if not found then raise exception 'Accès refusé à cette demande'; end if;
  if r.status <> 'pending' then raise exception 'Demande déjà traitée'; end if;
  update teacher_offer_requests set status = case when p_accept then 'accepted' else 'declined' end, decided_at = now() where id = p_request;
  perform notify_user(r.requester_id, 'teacher', case when p_accept then 'Demande acceptée' else 'Demande refusée' end, '« ' || o.title || ' » : ' || case when p_accept then 'l''enseignant a accepté votre demande.' else 'l''enseignant ne peut pas donner suite.' end, jsonb_build_object('offer', o.id));
end $$;

-- 3. Carnet privé : seul l'enseignant lit et écrit ses notes.
create or replace function teacher_note_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; k text := coalesce(nullif(p->>'kind', ''), 'idea');
begin
  if not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  if k not in ('idea', 'invention') then raise exception 'Type de note inconnu'; end if;
  if v is null then
    insert into teacher_notebook (teacher_id, kind, title, body) values (auth.uid(), k, trim(coalesce(p->>'title', '')), left(coalesce(p->>'body', ''), 6000)) returning id into v;
  else
    update teacher_notebook set kind = k, title = trim(coalesce(p->>'title', title)), body = left(coalesce(p->>'body', body), 6000), updated_at = now() where id = v and teacher_id = auth.uid();
    if not found then raise exception 'Note introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_notes_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'kind', n.kind, 'title', n.title, 'body', n.body, 'updated_at', n.updated_at) order by n.updated_at desc), '[]'::jsonb)
  from teacher_notebook n where n.teacher_id = auth.uid() and _is_teacher(auth.uid())
$$;

create or replace function teacher_note_delete(p_id uuid) returns void
language sql security definer set search_path = public as $$
  delete from teacher_notebook where id = p_id and teacher_id = auth.uid() and _is_teacher(auth.uid())
$$;

create or replace function teacher_offer_close(p_id uuid) returns void
language sql security definer set search_path = public as $$
  update teacher_offers set status = 'closed' where id = p_id and teacher_id = auth.uid() and _is_teacher(auth.uid())
$$;

do $$ declare f text; begin
  foreach f in array array['dept_posts_stats(uuid)', 'teacher_offer_save(uuid,jsonb)', 'teacher_offers_mine()', 'teacher_offers_public(uuid,text)', 'teacher_offer_request(uuid,text)',
    'teacher_offer_requests_list(uuid)', 'teacher_offer_request_decide(uuid,boolean)', 'teacher_note_save(uuid,jsonb)', 'teacher_notes_mine()', 'teacher_note_delete(uuid)', 'teacher_offer_close(uuid)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
