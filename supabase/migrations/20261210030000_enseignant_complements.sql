-- Additif : compléments de l'espace Enseignant (sans assistant IA ni paiement).
-- Publications scientifiques, laboratoire et prototypes, entreprises et investisseurs, évaluations, soutenances et jurys,
-- passeport d'expertise, séances de mentorat et de formation, suivi des prestations, carnet versionné avec preuves et coauteurs,
-- agenda, tableau de bord et profil public.

create table if not exists teacher_publications (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  kind text not null default 'article' check (kind in ('article', 'communication', 'book', 'chapter', 'patent', 'report')),
  title text not null check (char_length(btrim(title)) between 3 and 300),
  authors text not null default '' check (char_length(authors) <= 500),
  venue text not null default '' check (char_length(venue) <= 300),
  year integer check (year is null or year between 1950 and 2100),
  link text not null default '' check (link = '' or (link ~* '^https?://[^[:space:]]+$' and char_length(link) <= 500)),
  abstract text not null default '' check (char_length(abstract) <= 4000),
  stage text not null default 'published' check (stage in ('in_progress', 'submitted', 'published')),
  visibility text not null default 'public' check (visibility in ('public', 'private')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_publications_teacher on teacher_publications (teacher_id, year desc);

create table if not exists teacher_prototypes (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  description text not null default '' check (char_length(description) <= 4000),
  stage text not null default 'idea' check (stage in ('idea', 'design', 'prototype', 'testing', 'transfer')),
  visibility text not null default 'private' check (visibility in ('private', 'public')),
  journal jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists teacher_prototypes_teacher on teacher_prototypes (teacher_id);

create table if not exists teacher_partner_requests (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  partner_id uuid not null references profiles(id) on delete cascade,
  kind text not null check (kind in ('company', 'investor')),
  initiated_by uuid not null references profiles(id) on delete cascade,
  subject text not null check (char_length(btrim(subject)) between 3 and 200),
  message text not null default '' check (char_length(message) <= 2000),
  status text not null default 'proposed' check (status in ('proposed', 'accepted', 'declined', 'ended')),
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create index if not exists teacher_partner_teacher on teacher_partner_requests (teacher_id, status);
create index if not exists teacher_partner_partner on teacher_partner_requests (partner_id, status);

create table if not exists student_evaluations (
  id uuid primary key default gen_random_uuid(),
  supervision_id uuid not null references supervisions(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  criteria jsonb not null,
  comment text not null default '' check (char_length(comment) <= 3000),
  shared boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists student_evaluations_sup on student_evaluations (supervision_id);

create table if not exists defenses (
  id uuid primary key default gen_random_uuid(),
  organizer_id uuid not null references teacher_profiles(user_id) on delete cascade,
  student_id uuid not null references profiles(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 200),
  scheduled_at timestamptz not null,
  place text not null default '' check (char_length(place) <= 300),
  preparation text not null default '' check (char_length(preparation) <= 3000),
  status text not null default 'planned' check (status in ('planned', 'held', 'cancelled')),
  result_published boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists defenses_organizer on defenses (organizer_id);
create index if not exists defenses_student on defenses (student_id);

create table if not exists defense_jury (
  defense_id uuid not null references defenses(id) on delete cascade,
  member_id uuid not null references teacher_profiles(user_id) on delete cascade,
  role text not null default 'examiner' check (role in ('president', 'rapporteur', 'examiner')),
  status text not null default 'invited' check (status in ('invited', 'accepted', 'declined')),
  score numeric(4, 2) check (score is null or score between 0 and 20),
  comment text not null default '' check (char_length(comment) <= 2000),
  primary key (defense_id, member_id)
);
create index if not exists defense_jury_member on defense_jury (member_id);

create table if not exists teacher_expertise (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  domain text not null check (char_length(btrim(domain)) between 2 and 120),
  description text not null default '' check (char_length(description) <= 1500),
  proof_link text not null default '' check (proof_link = '' or (proof_link ~* '^https?://[^[:space:]]+$' and char_length(proof_link) <= 500)),
  created_at timestamptz not null default now()
);
create index if not exists teacher_expertise_teacher on teacher_expertise (teacher_id);

create table if not exists teacher_sessions (
  id uuid primary key default gen_random_uuid(),
  offer_id uuid not null references teacher_offers(id) on delete cascade,
  starts_at timestamptz not null,
  place text not null default '' check (char_length(place) <= 300),
  capacity integer not null default 10 check (capacity between 1 and 500),
  status text not null default 'open' check (status in ('open', 'cancelled', 'done')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_sessions_offer on teacher_sessions (offer_id, starts_at);

create table if not exists teacher_session_members (
  session_id uuid not null references teacher_sessions(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  status text not null default 'registered' check (status in ('registered', 'cancelled', 'attended')),
  created_at timestamptz not null default now(),
  primary key (session_id, user_id)
);
create index if not exists teacher_session_members_user on teacher_session_members (user_id);

alter table teacher_offer_requests add column if not exists progress text not null default 'todo' check (progress in ('todo', 'in_progress', 'delivered', 'closed'));
alter table teacher_offer_requests add column if not exists tracking jsonb not null default '[]'::jsonb;

create table if not exists teacher_note_versions (
  id uuid primary key default gen_random_uuid(),
  note_id uuid not null references teacher_notebook(id) on delete cascade,
  version integer not null,
  title text not null,
  body text not null,
  saved_at timestamptz not null default now(),
  fingerprint text not null,
  unique (note_id, version)
);
create table if not exists teacher_note_proofs (
  id uuid primary key default gen_random_uuid(),
  note_id uuid not null references teacher_notebook(id) on delete cascade,
  path text not null check (char_length(path) between 10 and 300),
  name text not null check (char_length(name) <= 200),
  added_by uuid references profiles(id) on delete set null,
  created_at timestamptz not null default now()
);
create index if not exists teacher_note_proofs_note on teacher_note_proofs (note_id);
create table if not exists teacher_note_coauthors (
  note_id uuid not null references teacher_notebook(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  added_at timestamptz not null default now(),
  primary key (note_id, user_id)
);
create index if not exists teacher_note_coauthors_user on teacher_note_coauthors (user_id);

do $$ declare t text; begin
  foreach t in array array['teacher_publications', 'teacher_prototypes', 'teacher_partner_requests', 'student_evaluations', 'defenses', 'defense_jury', 'teacher_expertise',
    'teacher_sessions', 'teacher_session_members', 'teacher_note_versions', 'teacher_note_proofs', 'teacher_note_coauthors'] loop
    execute format('alter table %I enable row level security', t);
    execute format('revoke all on %I from anon, authenticated', t);
  end loop;
end $$;

create or replace function _need_teacher() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null or not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  return auth.uid();
end $$;
revoke all on function _need_teacher() from public, anon, authenticated;

-- ------------------------------------------------------------------ publications, prototypes, expertise
create or replace function teacher_publication_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); v uuid := p_id; y integer := nullif(regexp_replace(coalesce(p->>'year', ''), '[^0-9]', '', 'g'), '')::integer;
begin
  if v is null then
    insert into teacher_publications (teacher_id, kind, title, authors, venue, year, link, abstract, stage, visibility)
    values (me, coalesce(nullif(p->>'kind', ''), 'article'), trim(coalesce(p->>'title', '')), coalesce(p->>'authors', ''), coalesce(p->>'venue', ''), y,
            trim(coalesce(p->>'link', '')), coalesce(p->>'abstract', ''), coalesce(nullif(p->>'stage', ''), 'published'), coalesce(nullif(p->>'visibility', ''), 'public')) returning id into v;
  else
    update teacher_publications set kind = coalesce(nullif(p->>'kind', ''), kind), title = trim(coalesce(p->>'title', title)), authors = coalesce(p->>'authors', authors), venue = coalesce(p->>'venue', venue),
      year = y, link = trim(coalesce(p->>'link', link)), abstract = coalesce(p->>'abstract', abstract), stage = coalesce(nullif(p->>'stage', ''), stage), visibility = coalesce(nullif(p->>'visibility', ''), visibility)
      where id = v and teacher_id = me;
    if not found then raise exception 'Publication introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_prototype_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); v uuid := p_id; entry text := left(trim(coalesce(p->>'entry', '')), 1000);
begin
  if v is null then
    insert into teacher_prototypes (teacher_id, title, description, stage, visibility)
    values (me, trim(coalesce(p->>'title', '')), coalesce(p->>'description', ''), coalesce(nullif(p->>'stage', ''), 'idea'), coalesce(nullif(p->>'visibility', ''), 'private')) returning id into v;
  else
    update teacher_prototypes set title = trim(coalesce(p->>'title', title)), description = coalesce(p->>'description', description), stage = coalesce(nullif(p->>'stage', ''), stage),
      visibility = coalesce(nullif(p->>'visibility', ''), visibility), updated_at = now() where id = v and teacher_id = me;
    if not found then raise exception 'Prototype introuvable'; end if;
  end if;
  if entry <> '' then update teacher_prototypes set journal = journal || jsonb_build_array(jsonb_build_object('at', now(), 'text', entry)), updated_at = now() where id = v; end if;
  return v;
end $$;

create or replace function teacher_expertise_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); v uuid := p_id;
begin
  if v is null then
    insert into teacher_expertise (teacher_id, domain, description, proof_link) values (me, trim(coalesce(p->>'domain', '')), coalesce(p->>'description', ''), trim(coalesce(p->>'proof_link', ''))) returning id into v;
  else
    update teacher_expertise set domain = trim(coalesce(p->>'domain', domain)), description = coalesce(p->>'description', description), proof_link = trim(coalesce(p->>'proof_link', proof_link)) where id = v and teacher_id = me;
    if not found then raise exception 'Domaine introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_item_delete(p_table text, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); n integer;
begin
  if p_table = 'publication' then delete from teacher_publications where id = p_id and teacher_id = me;
  elsif p_table = 'prototype' then delete from teacher_prototypes where id = p_id and teacher_id = me;
  elsif p_table = 'expertise' then delete from teacher_expertise where id = p_id and teacher_id = me;
  else raise exception 'Élément inconnu'; end if;
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Élément introuvable'; end if;
end $$;

create or replace function teacher_lab_mine() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := _need_teacher();
begin
  return jsonb_build_object(
    'publications', coalesce((select jsonb_agg(to_jsonb(x) - 'teacher_id' order by x.year desc nulls last, x.created_at desc) from teacher_publications x where x.teacher_id = me), '[]'::jsonb),
    'prototypes', coalesce((select jsonb_agg(to_jsonb(x) - 'teacher_id' order by x.updated_at desc) from teacher_prototypes x where x.teacher_id = me), '[]'::jsonb),
    'expertise', coalesce((select jsonb_agg(to_jsonb(x) - 'teacher_id' order by x.domain) from teacher_expertise x where x.teacher_id = me), '[]'::jsonb));
end $$;

-- Passeport : ce qui est déclaré par l'enseignant d'un côté, ce que la plateforme a constaté de l'autre.
create or replace function _teacher_facts(p_user uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'supervisions_ended', (select count(*) from supervisions where teacher_id = p_user and status = 'ended'),
    'supervisions_running', (select count(*) from supervisions where teacher_id = p_user and status = 'accepted'),
    'juries', (select count(*) from defense_jury j join defenses d on d.id = j.defense_id where j.member_id = p_user and j.status = 'accepted' and d.status = 'held'),
    'defenses_organised', (select count(*) from defenses where organizer_id = p_user and status = 'held'),
    'sessions_done', (select count(*) from teacher_sessions s join teacher_offers o on o.id = s.offer_id where o.teacher_id = p_user and s.status = 'done'),
    'collaborations', (select count(*) from teacher_partner_requests where teacher_id = p_user and status in ('accepted', 'ended')))
$$;
revoke all on function _teacher_facts(uuid) from public, anon, authenticated;

create or replace function teacher_profile_extras(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _is_teacher(p_user) or not (p_user = auth.uid() or (profile_visible(p_user) and not coalesce(is_blocked_between(auth.uid(), p_user), false))) then return null; end if;
  return jsonb_build_object('name', display_name(p_user),
    'publications', coalesce((select jsonb_agg(jsonb_build_object('title', x.title, 'kind', x.kind, 'authors', x.authors, 'venue', x.venue, 'year', x.year, 'link', x.link, 'abstract', x.abstract) order by x.year desc nulls last)
      from teacher_publications x where x.teacher_id = p_user and x.visibility = 'public' and x.stage = 'published'), '[]'::jsonb),
    'prototypes', coalesce((select jsonb_agg(jsonb_build_object('title', x.title, 'description', x.description, 'stage', x.stage) order by x.updated_at desc)
      from teacher_prototypes x where x.teacher_id = p_user and x.visibility = 'public'), '[]'::jsonb),
    'expertise', coalesce((select jsonb_agg(jsonb_build_object('domain', x.domain, 'description', x.description, 'proof_link', x.proof_link) order by x.domain)
      from teacher_expertise x where x.teacher_id = p_user), '[]'::jsonb),
    'facts', _teacher_facts(p_user));
end $$;

-- ------------------------------------------------------------------ entreprises et investisseurs
create or replace function _partner_kind(p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select case
    when _is_investor(p_user) then 'investor'
    when exists (select 1 from profiles p where p.id = p_user and p.role::text = 'company' and not coalesce(p.suspended, false)) and _org_approved(p_user) then 'company'
    else null end
$$;
revoke all on function _partner_kind(uuid) from public, anon, authenticated;

create or replace function teacher_partners_search(p_query text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := _need_teacher(); q text := lower(trim(coalesce(p_query, '')));
begin
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'kind', s.kind)) from (
    select p.id, display_name(p.id) as name, _partner_kind(p.id) as kind from profiles p
    where p.id <> me and _partner_kind(p.id) is not null and profile_visible(p.id) and not coalesce(is_blocked_between(me, p.id), false)
      and (q = '' or position(q in lower(display_name(p.id))) > 0)
    order by 2 limit 20) s), '[]'::jsonb);
end $$;

-- L'enseignant propose à une entreprise ou un investisseur, ou l'inverse. La personne sollicitée décide.
create or replace function teacher_partner_propose(p_other uuid, p_subject text, p_message text default '') returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v uuid; t uuid; o uuid; k text;
begin
  if me is null then raise exception 'Connexion requise'; end if;
  if _is_teacher(me) and _partner_kind(p_other) is not null then t := me; o := p_other;
  elsif _is_teacher(p_other) and _partner_kind(me) is not null then t := p_other; o := me;
  else raise exception 'Cette proposition relie un enseignant validé et une entreprise ou un investisseur validé'; end if;
  if coalesce(is_blocked_between(me, p_other), false) then raise exception 'Action impossible'; end if;
  k := _partner_kind(o);
  if exists (select 1 from teacher_partner_requests where teacher_id = t and partner_id = o and status in ('proposed', 'accepted')) then raise exception 'Un échange est déjà en cours'; end if;
  insert into teacher_partner_requests (teacher_id, partner_id, kind, initiated_by, subject, message) values (t, o, k, me, trim(p_subject), left(coalesce(p_message, ''), 2000)) returning id into v;
  perform notify_user(p_other, 'teacher', 'Proposition de collaboration', display_name(me) || ' : ' || trim(p_subject), jsonb_build_object('partner_request', v));
  return v;
end $$;

create or replace function teacher_partner_decide(p_id uuid, p_decision text) returns void
language plpgsql security definer set search_path = public as $$
declare r teacher_partner_requests; me uuid := auth.uid();
begin
  select * into r from teacher_partner_requests where id = p_id for update;
  if not found or me is null or me not in (r.teacher_id, r.partner_id) then raise exception 'Proposition introuvable'; end if;
  if p_decision in ('accept', 'decline') then
    if r.status <> 'proposed' or me = r.initiated_by then raise exception 'Seule la personne sollicitée peut répondre'; end if;
  elsif p_decision = 'end' then
    if r.status <> 'accepted' then raise exception 'Cette collaboration n''est pas en cours'; end if;
  else raise exception 'Décision inconnue'; end if;
  update teacher_partner_requests set status = case p_decision when 'accept' then 'accepted' when 'decline' then 'declined' else 'ended' end, decided_at = now() where id = p_id;
  perform notify_user(case when me = r.teacher_id then r.partner_id else r.teacher_id end, 'teacher', 'Collaboration mise à jour', r.subject, jsonb_build_object('partner_request', p_id));
end $$;

create or replace function teacher_partners_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'kind', r.kind, 'subject', r.subject, 'message', r.message, 'status', r.status,
      'other', display_name(case when r.teacher_id = auth.uid() then r.partner_id else r.teacher_id end),
      'can_answer', r.status = 'proposed' and r.initiated_by <> auth.uid()) order by r.created_at desc), '[]'::jsonb)
  from teacher_partner_requests r where auth.uid() in (r.teacher_id, r.partner_id)
$$;

-- ------------------------------------------------------------------ évaluations, soutenances, jurys
create or replace function evaluation_save(p_sup uuid, p_title text, p_criteria jsonb, p_comment text, p_shared boolean) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; s supervisions; c jsonb;
begin
  select * into s from supervisions where id = p_sup and teacher_id = _need_teacher() and status in ('accepted', 'ended');
  if not found then raise exception 'Encadrement introuvable'; end if;
  if jsonb_typeof(p_criteria) <> 'array' or jsonb_array_length(p_criteria) not between 1 and 15 then raise exception 'Indiquez de 1 à 15 critères'; end if;
  for c in select * from jsonb_array_elements(p_criteria) loop
    if coalesce(c->>'label', '') = '' or (c->>'score')::numeric < 0 or (c->>'max')::numeric <= 0 or (c->>'score')::numeric > (c->>'max')::numeric then raise exception 'Critère invalide : note comprise entre 0 et le maximum'; end if;
  end loop;
  insert into student_evaluations (supervision_id, title, criteria, comment, shared) values (p_sup, trim(p_title), p_criteria, coalesce(p_comment, ''), coalesce(p_shared, false)) returning id into v;
  if p_shared then perform notify_user(s.student_id, 'teacher', 'Nouvelle évaluation', trim(p_title), jsonb_build_object('supervision', p_sup)); end if;
  return v;
end $$;

-- L'étudiant ne voit que les évaluations qui lui sont partagées.
create or replace function evaluations_list(p_sup uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare s supervisions;
begin
  select * into s from supervisions where id = p_sup and auth.uid() in (teacher_id, student_id);
  if not found then raise exception 'Accès refusé à cet encadrement'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'criteria', e.criteria, 'comment', e.comment, 'shared', e.shared, 'created_at', e.created_at) order by e.created_at desc)
    from student_evaluations e where e.supervision_id = p_sup and (s.teacher_id = auth.uid() or e.shared)), '[]'::jsonb);
end $$;

create or replace function defense_save(p_id uuid, p_sup uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); v uuid := p_id; s supervisions;
begin
  if v is null then
    select * into s from supervisions where id = p_sup and teacher_id = me and status = 'accepted';
    if not found then raise exception 'Choisissez un de vos encadrements en cours'; end if;
    insert into defenses (organizer_id, student_id, title, scheduled_at, place, preparation)
    values (me, s.student_id, trim(coalesce(p->>'title', s.topic)), (p->>'scheduled_at')::timestamptz, coalesce(p->>'place', ''), coalesce(p->>'preparation', '')) returning id into v;
    perform notify_user(s.student_id, 'teacher', 'Soutenance programmée', trim(coalesce(p->>'title', s.topic)), jsonb_build_object('defense', v));
  else
    update defenses set title = trim(coalesce(p->>'title', title)), scheduled_at = coalesce((p->>'scheduled_at')::timestamptz, scheduled_at), place = coalesce(p->>'place', place),
      preparation = coalesce(p->>'preparation', preparation), status = coalesce(nullif(p->>'status', ''), status), result_published = coalesce((p->>'result_published')::boolean, result_published)
      where id = v and organizer_id = me;
    if not found then raise exception 'Soutenance introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function defense_jury_invite(p_defense uuid, p_member uuid, p_role text) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); d defenses;
begin
  select * into d from defenses where id = p_defense and organizer_id = me and status = 'planned';
  if not found then raise exception 'Soutenance introuvable'; end if;
  if not _is_teacher(p_member) or p_member = d.student_id then raise exception 'Le jury se compose d''enseignants validés'; end if;
  insert into defense_jury (defense_id, member_id, role) values (p_defense, p_member, coalesce(nullif(p_role, ''), 'examiner'))
    on conflict (defense_id, member_id) do update set role = excluded.role;
  if p_member <> me then perform notify_user(p_member, 'teacher', 'Invitation à un jury', d.title, jsonb_build_object('defense', p_defense)); end if;
end $$;

create or replace function defense_jury_respond(p_defense uuid, p_accept boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  update defense_jury set status = case when p_accept then 'accepted' else 'declined' end where defense_id = p_defense and member_id = _need_teacher() and status = 'invited';
  if not found then raise exception 'Invitation introuvable'; end if;
end $$;

create or replace function defense_score(p_defense uuid, p_score numeric, p_comment text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if p_score is null or p_score < 0 or p_score > 20 then raise exception 'La note va de 0 à 20'; end if;
  update defense_jury j set score = p_score, comment = left(coalesce(p_comment, ''), 2000) from defenses d
    where j.defense_id = p_defense and d.id = j.defense_id and j.member_id = _need_teacher() and j.status = 'accepted' and d.status <> 'cancelled' and not d.result_published;
  if not found then raise exception 'Notation impossible : invitation non acceptée ou résultat déjà publié'; end if;
end $$;

-- L'organisateur voit tout ; un juré voit la soutenance et sa propre note ; l'étudiant ne voit la moyenne qu'après publication.
create or replace function defenses_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'student', display_name(d.student_id), 'scheduled_at', d.scheduled_at, 'place', d.place, 'preparation', d.preparation,
      'status', d.status, 'result_published', d.result_published,
      'as_organizer', d.organizer_id = auth.uid(), 'as_student', d.student_id = auth.uid(),
      'my_invitation', (select j.status from defense_jury j where j.defense_id = d.id and j.member_id = auth.uid()),
      'my_score', (select j.score from defense_jury j where j.defense_id = d.id and j.member_id = auth.uid()),
      'jury', coalesce((select jsonb_agg(jsonb_build_object('name', display_name(j.member_id), 'role', j.role, 'status', j.status,
                 'score', case when d.organizer_id = auth.uid() then j.score end, 'comment', case when d.organizer_id = auth.uid() then j.comment end) order by j.role)
               from defense_jury j where j.defense_id = d.id), '[]'::jsonb),
      'average', case when d.organizer_id = auth.uid() or d.result_published then (select round(avg(j.score), 2) from defense_jury j where j.defense_id = d.id and j.status = 'accepted') end)
    order by d.scheduled_at desc), '[]'::jsonb)
  from defenses d
  where d.organizer_id = auth.uid() or d.student_id = auth.uid() or exists (select 1 from defense_jury j where j.defense_id = d.id and j.member_id = auth.uid())
$$;

-- ------------------------------------------------------------------ séances, inscriptions, suivi des prestations
create or replace function teacher_session_add(p_offer uuid, p_at timestamptz, p_place text, p_capacity integer) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid;
begin
  if not exists (select 1 from teacher_offers where id = p_offer and teacher_id = _need_teacher() and status = 'published') then raise exception 'Offre introuvable ou fermée'; end if;
  if p_at is null or p_at < now() then raise exception 'La séance doit être à venir'; end if;
  insert into teacher_sessions (offer_id, starts_at, place, capacity) values (p_offer, p_at, coalesce(p_place, ''), coalesce(p_capacity, 10)) returning id into v;
  return v;
end $$;

create or replace function teacher_session_status(p_session uuid, p_status text) returns void
language plpgsql security definer set search_path = public as $$
declare s teacher_sessions; r record;
begin
  select x.* into s from teacher_sessions x join teacher_offers o on o.id = x.offer_id where x.id = p_session and o.teacher_id = _need_teacher() for update of x;
  if not found then raise exception 'Séance introuvable'; end if;
  if p_status not in ('cancelled', 'done') or s.status <> 'open' then raise exception 'Changement impossible'; end if;
  update teacher_sessions set status = p_status where id = p_session;
  for r in select user_id from teacher_session_members where session_id = p_session and status = 'registered' loop
    perform notify_user(r.user_id, 'teacher', case p_status when 'cancelled' then 'Séance annulée' else 'Séance terminée' end, '', jsonb_build_object('session', p_session));
  end loop;
end $$;

-- Inscription : ouverte pour une formation ; pour le mentorat et l'expertise, après acceptation de la demande.
create or replace function teacher_session_register(p_session uuid, p_join boolean) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); s teacher_sessions; o teacher_offers;
begin
  if me is null then raise exception 'Connexion requise'; end if;
  select * into s from teacher_sessions where id = p_session for update;
  if not found or s.status <> 'open' then raise exception 'Séance indisponible'; end if;
  select * into o from teacher_offers where id = s.offer_id;
  if o.teacher_id = me then raise exception 'Vous animez cette séance'; end if;
  if not p_join then
    update teacher_session_members set status = 'cancelled' where session_id = p_session and user_id = me;
    return;
  end if;
  if o.kind <> 'training' and not exists (select 1 from teacher_offer_requests where offer_id = o.id and requester_id = me and status = 'accepted') then
    raise exception 'Demandez d''abord cette offre : l''enseignant doit accepter';
  end if;
  if (select count(*) from teacher_session_members where session_id = p_session and status <> 'cancelled' and user_id <> me) >= s.capacity then raise exception 'Séance complète'; end if;
  insert into teacher_session_members (session_id, user_id) values (p_session, me) on conflict (session_id, user_id) do update set status = 'registered';
  perform notify_user(o.teacher_id, 'teacher', 'Nouvelle inscription', display_name(me) || ' : ' || o.title, jsonb_build_object('session', p_session));
end $$;

create or replace function teacher_sessions_list(p_offer uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare o teacher_offers; mine boolean;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into o from teacher_offers where id = p_offer;
  mine := found and o.teacher_id = auth.uid();
  if o.id is null or not (mine or (o.status = 'published' and _is_teacher(o.teacher_id))) then raise exception 'Offre introuvable'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'starts_at', s.starts_at, 'place', s.place, 'capacity', s.capacity, 'status', s.status, 'as_teacher', mine,
      'registered', (select count(*) from teacher_session_members m where m.session_id = s.id and m.status <> 'cancelled'),
      'joined', exists (select 1 from teacher_session_members m where m.session_id = s.id and m.user_id = auth.uid() and m.status = 'registered'),
      'members', case when mine then coalesce((select jsonb_agg(display_name(m.user_id)) from teacher_session_members m where m.session_id = s.id and m.status <> 'cancelled'), '[]'::jsonb) end) order by s.starts_at)
    from teacher_sessions s where s.offer_id = p_offer), '[]'::jsonb);
end $$;

create or replace function teacher_mission_update(p_request uuid, p_progress text, p_note text) returns void
language plpgsql security definer set search_path = public as $$
declare r teacher_offer_requests; o teacher_offers; me uuid := auth.uid(); is_teacher boolean;
begin
  select * into r from teacher_offer_requests where id = p_request for update;
  if not found or r.status <> 'accepted' then raise exception 'Prestation introuvable'; end if;
  select * into o from teacher_offers where id = r.offer_id;
  if me is null or me not in (o.teacher_id, r.requester_id) then raise exception 'Accès refusé à cette prestation'; end if;
  is_teacher := me = o.teacher_id;
  -- l'enseignant fait avancer ; seul le demandeur clôt une prestation livrée
  if coalesce(p_progress, '') <> '' then
    if not ((is_teacher and p_progress in ('in_progress', 'delivered') and r.progress <> 'closed') or (not is_teacher and p_progress = 'closed' and r.progress = 'delivered')) then raise exception 'Changement d''étape non autorisé'; end if;
  end if;
  update teacher_offer_requests set progress = coalesce(nullif(p_progress, ''), progress),
    tracking = tracking || jsonb_build_array(jsonb_build_object('at', now(), 'by', display_name(me), 'progress', nullif(p_progress, ''), 'note', left(coalesce(p_note, ''), 1000))) where id = p_request;
  perform notify_user(case when is_teacher then r.requester_id else o.teacher_id end, 'teacher', 'Prestation mise à jour', o.title, jsonb_build_object('request', p_request));
end $$;

create or replace function teacher_missions_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'offer_id', o.id, 'title', o.title, 'kind', o.kind, 'progress', r.progress, 'tracking', r.tracking,
      'as_teacher', o.teacher_id = auth.uid(), 'other', display_name(case when o.teacher_id = auth.uid() then r.requester_id else o.teacher_id end)) order by r.decided_at desc), '[]'::jsonb)
  from teacher_offer_requests r join teacher_offers o on o.id = r.offer_id
  where r.status = 'accepted' and auth.uid() in (o.teacher_id, r.requester_id)
$$;

-- ------------------------------------------------------------------ carnet : versions, preuves, coauteurs
create or replace function _note_can_read(p_note uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teacher_notebook n where n.id = p_note and (n.teacher_id = auth.uid() or exists (select 1 from teacher_note_coauthors c where c.note_id = n.id and c.user_id = auth.uid())))
$$;
revoke all on function _note_can_read(uuid) from public, anon;
grant execute on function _note_can_read(uuid) to authenticated;

-- Chaque état enregistré est conservé avec son empreinte : l'historique ne se modifie pas.
create or replace function _trg_note_version() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'UPDATE' and new.title = old.title and new.body = old.body then return new; end if;
  insert into teacher_note_versions (note_id, version, title, body, fingerprint)
  values (new.id, coalesce((select max(version) from teacher_note_versions where note_id = new.id), 0) + 1, new.title, new.body, md5(new.title || E'\n' || new.body));
  return new;
end $$;
revoke all on function _trg_note_version() from public, anon, authenticated;
drop trigger if exists teacher_note_version on teacher_notebook;
create trigger teacher_note_version after insert or update on teacher_notebook for each row execute function _trg_note_version();
insert into teacher_note_versions (note_id, version, title, body, fingerprint)
  select n.id, 1, n.title, n.body, md5(n.title || E'\n' || n.body) from teacher_notebook n
  where not exists (select 1 from teacher_note_versions v where v.note_id = n.id);

create or replace function teacher_note_detail(p_note uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _note_can_read(p_note) then raise exception 'Accès refusé à cette note'; end if;
  return (select jsonb_build_object('id', n.id, 'title', n.title, 'body', n.body, 'mine', n.teacher_id = auth.uid(), 'owner', display_name(n.teacher_id),
    'versions', coalesce((select jsonb_agg(jsonb_build_object('version', v.version, 'title', v.title, 'body', v.body, 'saved_at', v.saved_at, 'fingerprint', v.fingerprint) order by v.version desc) from teacher_note_versions v where v.note_id = n.id), '[]'::jsonb),
    'proofs', coalesce((select jsonb_agg(jsonb_build_object('path', f.path, 'name', f.name, 'created_at', f.created_at) order by f.created_at) from teacher_note_proofs f where f.note_id = n.id), '[]'::jsonb),
    'coauthors', coalesce((select jsonb_agg(jsonb_build_object('id', c.user_id, 'name', display_name(c.user_id))) from teacher_note_coauthors c where c.note_id = n.id), '[]'::jsonb))
    from teacher_notebook n where n.id = p_note);
end $$;

create or replace function teacher_notes_shared() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', n.id, 'title', n.title, 'owner', display_name(n.teacher_id)) order by n.updated_at desc), '[]'::jsonb)
  from teacher_note_coauthors c join teacher_notebook n on n.id = c.note_id where c.user_id = auth.uid()
$$;

-- Coauteur ajouté par son e-mail exact (aucune recherche libre des comptes).
create or replace function teacher_note_coauthor_set(p_note uuid, p_email text, p_user uuid, p_add boolean) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := _need_teacher(); who uuid := p_user;
begin
  if not exists (select 1 from teacher_notebook where id = p_note and teacher_id = me) then raise exception 'Note introuvable'; end if;
  if not p_add then
    delete from teacher_note_coauthors where note_id = p_note and user_id = p_user;
    return;
  end if;
  select id into who from profiles where lower(email) = lower(trim(coalesce(p_email, ''))) and not coalesce(suspended, false);
  if who is null or who = me then raise exception 'Aucun autre compte avec cet e-mail'; end if;
  insert into teacher_note_coauthors (note_id, user_id) values (p_note, who) on conflict do nothing;
  perform notify_user(who, 'teacher', 'Vous êtes coauteur', (select title from teacher_notebook where id = p_note), jsonb_build_object('note', p_note));
end $$;

create or replace function teacher_note_proof_add(p_note uuid, p_path text, p_name text) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _note_can_read(p_note) then raise exception 'Accès refusé à cette note'; end if;
  if split_part(coalesce(p_path, ''), '/', 1) <> p_note::text then raise exception 'Fichier invalide'; end if;
  insert into teacher_note_proofs (note_id, path, name, added_by) values (p_note, p_path, left(coalesce(p_name, ''), 200), auth.uid());
end $$;

create or replace function _note_file_ok(p_name text) returns boolean
language plpgsql stable security definer set search_path = public as $$
begin
  return _note_can_read(split_part(p_name, '/', 1)::uuid);
exception when invalid_text_representation then return false;
end $$;
revoke all on function _note_file_ok(text) from public, anon;
grant execute on function _note_file_ok(text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('teacher-proofs', 'teacher-proofs', false, 15728640, array['application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'text/plain', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
-- Pas de règle de modification ni de suppression : une preuve déposée reste en l'état.
drop policy if exists "preuves carnet : depot" on storage.objects;
create policy "preuves carnet : depot" on storage.objects for insert to authenticated with check (bucket_id = 'teacher-proofs' and _note_file_ok(name));
drop policy if exists "preuves carnet : lecture" on storage.objects;
create policy "preuves carnet : lecture" on storage.objects for select to authenticated using (bucket_id = 'teacher-proofs' and _note_file_ok(name));

-- ------------------------------------------------------------------ agenda et tableau de bord
create or replace function teacher_agenda() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('at', a.at, 'kind', a.kind, 'title', a.title, 'place', a.place) order by a.at) from (
    select m.scheduled_at as at, 'Réunion' as kind, s.topic as title, m.place from supervision_meetings m join supervisions s on s.id = m.supervision_id
      where me in (s.teacher_id, s.student_id) and m.status <> 'cancelled' and m.scheduled_at > now() - interval '1 day'
    union all
    select d.scheduled_at, 'Soutenance', d.title, d.place from defenses d
      where d.status = 'planned' and d.scheduled_at > now() - interval '1 day'
        and (d.organizer_id = me or d.student_id = me or exists (select 1 from defense_jury j where j.defense_id = d.id and j.member_id = me and j.status <> 'declined'))
    union all
    select x.starts_at, 'Séance', o.title, x.place from teacher_sessions x join teacher_offers o on o.id = x.offer_id
      where x.status = 'open' and x.starts_at > now() - interval '1 day'
        and (o.teacher_id = me or exists (select 1 from teacher_session_members m where m.session_id = x.id and m.user_id = me and m.status = 'registered'))
    union all
    select e.starts_at, 'Événement', e.title, coalesce(e.place, '') from events e where e.created_by = me and e.status = 'published' and e.starts_at > now()
    union all
    select (t.due_on::timestamp at time zone 'UTC'), 'Échéance', t.title, '' from supervision_steps t join supervisions s on s.id = t.supervision_id
      where me in (s.teacher_id, s.student_id) and s.status = 'accepted' and t.due_on is not null and t.status <> 'validated'
    ) a), '[]'::jsonb);
end $$;

create or replace function teacher_dashboard() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := _need_teacher();
begin
  return _teacher_facts(me) || jsonb_build_object(
    'supervision_requests', (select count(*) from supervisions where teacher_id = me and status = 'pending'),
    'offer_requests', (select count(*) from teacher_offer_requests r join teacher_offers o on o.id = r.offer_id where o.teacher_id = me and r.status = 'pending'),
    'partner_requests', (select count(*) from teacher_partner_requests where teacher_id = me and status = 'proposed' and initiated_by <> me),
    'jury_invitations', (select count(*) from defense_jury where member_id = me and status = 'invited'),
    'open_topics', (select count(*) from teacher_topics where teacher_id = me and status = 'open'),
    'publications', (select count(*) from teacher_publications where teacher_id = me),
    'prototypes', (select count(*) from teacher_prototypes where teacher_id = me));
end $$;

do $$ declare f text; begin
  foreach f in array array['teacher_publication_save(uuid,jsonb)', 'teacher_prototype_save(uuid,jsonb)', 'teacher_expertise_save(uuid,jsonb)', 'teacher_item_delete(text,uuid)', 'teacher_lab_mine()',
    'teacher_partners_search(text)', 'teacher_partner_propose(uuid,text,text)', 'teacher_partner_decide(uuid,text)', 'teacher_partners_mine()',
    'evaluation_save(uuid,text,jsonb,text,boolean)', 'evaluations_list(uuid)', 'defense_save(uuid,uuid,jsonb)', 'defense_jury_invite(uuid,uuid,text)', 'defense_jury_respond(uuid,boolean)',
    'defense_score(uuid,numeric,text)', 'defenses_mine()', 'teacher_session_add(uuid,timestamptz,text,integer)', 'teacher_session_status(uuid,text)', 'teacher_session_register(uuid,boolean)',
    'teacher_sessions_list(uuid)', 'teacher_mission_update(uuid,text,text)', 'teacher_missions_mine()', 'teacher_note_detail(uuid)', 'teacher_notes_shared()',
    'teacher_note_coauthor_set(uuid,text,uuid,boolean)', 'teacher_note_proof_add(uuid,text,text)', 'teacher_agenda()', 'teacher_dashboard()'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
revoke all on function teacher_profile_extras(uuid) from public;
grant execute on function teacher_profile_extras(uuid) to anon, authenticated;
