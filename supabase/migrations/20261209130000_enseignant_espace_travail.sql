-- Additif : espace de travail de l'enseignant (sujets, ressources, recherche, réunions, documents versionnés et commentaires).
-- S'appuie sur teacher_profiles / supervisions (lot 3). Aucun accès direct aux tables : tout passe par des fonctions qui contrôlent les droits.
-- Un enseignant n'a aucun droit de chef de département ou d'administrateur : il n'agit que sur ses propres contenus et ses encadrements acceptés.

create table if not exists teacher_topics (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  description text not null default '' check (char_length(description) <= 2000),
  kind text not null default 'memoire' check (kind in ('memoire', 'projet', 'recherche')),
  status text not null default 'open' check (status in ('open', 'closed')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_topics_teacher on teacher_topics (teacher_id, status);

create table if not exists teacher_resources (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  description text not null default '' check (char_length(description) <= 1500),
  url text not null default '' check (char_length(url) <= 500),
  visibility text not null default 'private' check (visibility in ('private', 'students', 'public')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_resources_teacher on teacher_resources (teacher_id, visibility);

create table if not exists teacher_research (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 200),
  summary text not null default '' check (char_length(summary) <= 3000),
  partner text not null default '' check (char_length(partner) <= 160),
  status text not null default 'ongoing' check (status in ('ongoing', 'done', 'paused')),
  visibility text not null default 'private' check (visibility in ('private', 'public')),
  created_at timestamptz not null default now()
);
create index if not exists teacher_research_teacher on teacher_research (teacher_id);

create table if not exists supervision_meetings (
  id uuid primary key default gen_random_uuid(),
  supervision_id uuid not null references supervisions(id) on delete cascade,
  proposed_by uuid not null references profiles(id) on delete cascade,
  scheduled_at timestamptz not null,
  place text not null default '' check (char_length(place) <= 160),
  agenda text not null default '' check (char_length(agenda) <= 1000),
  status text not null default 'proposed' check (status in ('proposed', 'confirmed', 'cancelled')),
  created_at timestamptz not null default now()
);
create index if not exists supervision_meetings_sup on supervision_meetings (supervision_id, scheduled_at);

create table if not exists supervision_documents (
  id uuid primary key default gen_random_uuid(),
  supervision_id uuid not null references supervisions(id) on delete cascade,
  author_id uuid not null references profiles(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  version int not null default 1,
  url text not null default '' check (char_length(url) <= 500),
  note text not null default '' check (char_length(note) <= 1000),
  created_at timestamptz not null default now()
);
create index if not exists supervision_documents_sup on supervision_documents (supervision_id, title, version);

create table if not exists supervision_comments (
  id uuid primary key default gen_random_uuid(),
  document_id uuid not null references supervision_documents(id) on delete cascade,
  author_id uuid not null references profiles(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 1500),
  created_at timestamptz not null default now()
);
create index if not exists supervision_comments_doc on supervision_comments (document_id, created_at);

alter table teacher_topics enable row level security;
alter table teacher_resources enable row level security;
alter table teacher_research enable row level security;
alter table supervision_meetings enable row level security;
alter table supervision_documents enable row level security;
alter table supervision_comments enable row level security;
revoke all on teacher_topics, teacher_resources, teacher_research, supervision_meetings, supervision_documents, supervision_comments from anon, authenticated;

-- Partie d'un encadrement ACCEPTÉ (l'enseignant ou l'étudiant concerné) : personne d'autre.
create or replace function _supervision_party(p_sup uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from supervisions s where s.id = p_sup and s.status = 'accepted' and (s.teacher_id = auth.uid() or s.student_id = auth.uid()))
$$;
revoke all on function _supervision_party(uuid) from public, anon;

-- Sujets proposés.
create or replace function teacher_topic_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id;
begin
  if not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  if v is null then
    insert into teacher_topics (teacher_id, title, description, kind) values (auth.uid(), trim(coalesce(p->>'title', '')), left(coalesce(p->>'description', ''), 2000), coalesce(nullif(p->>'kind', ''), 'memoire')) returning id into v;
  else
    update teacher_topics set title = trim(coalesce(p->>'title', title)), description = left(coalesce(p->>'description', description), 2000), kind = coalesce(nullif(p->>'kind', ''), kind),
      status = coalesce(nullif(p->>'status', ''), status) where id = v and teacher_id = auth.uid();
    if not found then raise exception 'Sujet introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_topics_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', t.id, 'title', t.title, 'description', t.description, 'kind', t.kind, 'status', t.status) order by t.created_at desc), '[]'::jsonb)
  from teacher_topics t where t.teacher_id = auth.uid()
$$;

-- Sujets ouverts d'un enseignant validé (visibles de tout compte connecté).
create or replace function teacher_topics_open(p_teacher uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if not _is_teacher(p_teacher) then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'title', t.title, 'description', t.description, 'kind', t.kind) order by t.created_at desc)
    from teacher_topics t where t.teacher_id = p_teacher and t.status = 'open'), '[]'::jsonb);
end $$;

-- Ressources pédagogiques : privé / étudiants encadrés / public.
create or replace function teacher_resource_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; vis text := coalesce(nullif(p->>'visibility', ''), 'private');
begin
  if not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  if vis not in ('private', 'students', 'public') then raise exception 'Visibilité inconnue'; end if;
  if v is null then
    insert into teacher_resources (teacher_id, title, description, url, visibility) values (auth.uid(), trim(coalesce(p->>'title', '')), left(coalesce(p->>'description', ''), 1500), left(coalesce(p->>'url', ''), 500), vis) returning id into v;
  else
    update teacher_resources set title = trim(coalesce(p->>'title', title)), description = left(coalesce(p->>'description', description), 1500), url = left(coalesce(p->>'url', url), 500), visibility = vis where id = v and teacher_id = auth.uid();
    if not found then raise exception 'Ressource introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_resource_delete(p_id uuid) returns void
language sql security definer set search_path = public as $$
  delete from teacher_resources where id = p_id and teacher_id = auth.uid() and _is_teacher(auth.uid())
$$;

create or replace function teacher_resources_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'title', r.title, 'description', r.description, 'url', r.url, 'visibility', r.visibility) order by r.created_at desc), '[]'::jsonb)
  from teacher_resources r where r.teacher_id = auth.uid()
$$;

-- Ressources visibles pour moi : publiques, et « étudiants » si j'ai un encadrement accepté avec cet enseignant.
create or replace function teacher_resources_visible(p_teacher uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare mine boolean := exists (select 1 from supervisions s where s.teacher_id = p_teacher and s.student_id = auth.uid() and s.status = 'accepted');
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', r.id, 'title', r.title, 'description', r.description, 'url', r.url, 'visibility', r.visibility) order by r.created_at desc)
    from teacher_resources r where r.teacher_id = p_teacher and _is_teacher(p_teacher) and (r.visibility = 'public' or (r.visibility = 'students' and mine))), '[]'::jsonb);
end $$;

-- Projets de recherche.
create or replace function teacher_research_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id;
begin
  if not _is_teacher(auth.uid()) then raise exception 'Réservé aux enseignants validés'; end if;
  if v is null then
    insert into teacher_research (teacher_id, title, summary, partner, status, visibility) values (auth.uid(), trim(coalesce(p->>'title', '')), left(coalesce(p->>'summary', ''), 3000), left(coalesce(p->>'partner', ''), 160),
      coalesce(nullif(p->>'status', ''), 'ongoing'), coalesce(nullif(p->>'visibility', ''), 'private')) returning id into v;
  else
    update teacher_research set title = trim(coalesce(p->>'title', title)), summary = left(coalesce(p->>'summary', summary), 3000), partner = left(coalesce(p->>'partner', partner), 160),
      status = coalesce(nullif(p->>'status', ''), status), visibility = coalesce(nullif(p->>'visibility', ''), visibility) where id = v and teacher_id = auth.uid();
    if not found then raise exception 'Projet introuvable'; end if;
  end if;
  return v;
end $$;

create or replace function teacher_research_mine() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', r.id, 'title', r.title, 'summary', r.summary, 'partner', r.partner, 'status', r.status, 'visibility', r.visibility) order by r.created_at desc), '[]'::jsonb)
  from teacher_research r where r.teacher_id = auth.uid()
$$;

-- Réunions d'un encadrement : proposées par l'une des parties, confirmées par l'autre.
create or replace function supervision_meeting_propose(p_sup uuid, p_at timestamptz, p_place text, p_agenda text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; s supervisions;
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  if p_at < now() - interval '1 hour' then raise exception 'La date doit être à venir'; end if;
  insert into supervision_meetings (supervision_id, proposed_by, scheduled_at, place, agenda) values (p_sup, auth.uid(), p_at, left(coalesce(p_place, ''), 160), left(coalesce(p_agenda, ''), 1000)) returning id into v;
  select * into s from supervisions where id = p_sup;
  perform notify_user(case when s.teacher_id = auth.uid() then s.student_id else s.teacher_id end, 'supervision', 'Réunion proposée', coalesce(nullif(p_agenda, ''), 'Une réunion d''encadrement vous est proposée.'), jsonb_build_object('supervision', p_sup));
  return v;
end $$;

create or replace function supervision_meeting_respond(p_id uuid, p_confirm boolean) returns void
language plpgsql security definer set search_path = public as $$
declare m supervision_meetings;
begin
  select * into m from supervision_meetings where id = p_id for update;
  if not found or not _supervision_party(m.supervision_id) then raise exception 'Accès refusé à cet encadrement'; end if;
  if m.status <> 'proposed' then raise exception 'Cette réunion est déjà traitée'; end if;
  if p_confirm and m.proposed_by = auth.uid() then raise exception 'L''autre partie doit confirmer la réunion'; end if;
  update supervision_meetings set status = case when p_confirm then 'confirmed' else 'cancelled' end where id = p_id;
end $$;

create or replace function supervision_meetings_list(p_sup uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'scheduled_at', m.scheduled_at, 'place', m.place, 'agenda', m.agenda, 'status', m.status, 'mine', m.proposed_by = auth.uid()) order by m.scheduled_at)
    from supervision_meetings m where m.supervision_id = p_sup), '[]'::jsonb);
end $$;

-- Documents versionnés et commentaires (corrections).
create or replace function supervision_document_add(p_sup uuid, p_title text, p_url text, p_note text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; n int; t text := trim(coalesce(p_title, ''));
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  select coalesce(max(version), 0) + 1 into n from supervision_documents where supervision_id = p_sup and lower(title) = lower(t);
  insert into supervision_documents (supervision_id, author_id, title, version, url, note) values (p_sup, auth.uid(), t, n, left(coalesce(p_url, ''), 500), left(coalesce(p_note, ''), 1000)) returning id into v;
  return v;
end $$;

create or replace function supervision_documents_list(p_sup uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'version', d.version, 'url', d.url, 'note', d.note, 'author', display_name(d.author_id), 'created_at', d.created_at,
      'comments', coalesce((select jsonb_agg(jsonb_build_object('author', display_name(c.author_id), 'body', c.body, 'created_at', c.created_at) order by c.created_at) from supervision_comments c where c.document_id = d.id), '[]'::jsonb))
    order by d.title, d.version desc) from supervision_documents d where d.supervision_id = p_sup), '[]'::jsonb);
end $$;

create or replace function supervision_comment_add(p_doc uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare d supervision_documents;
begin
  select * into d from supervision_documents where id = p_doc;
  if not found or not _supervision_party(d.supervision_id) then raise exception 'Accès refusé à cet encadrement'; end if;
  if char_length(trim(coalesce(p_body, ''))) < 1 then raise exception 'Commentaire vide'; end if;
  insert into supervision_comments (document_id, author_id, body) values (p_doc, auth.uid(), trim(p_body));
end $$;

do $$ declare f text; begin
  foreach f in array array['teacher_topic_save(uuid,jsonb)', 'teacher_topics_mine()', 'teacher_topics_open(uuid)', 'teacher_resource_save(uuid,jsonb)', 'teacher_resource_delete(uuid)', 'teacher_resources_mine()',
    'teacher_resources_visible(uuid)', 'teacher_research_save(uuid,jsonb)', 'teacher_research_mine()', 'supervision_meeting_propose(uuid,timestamptz,text,text)', 'supervision_meeting_respond(uuid,boolean)',
    'supervision_meetings_list(uuid)', 'supervision_document_add(uuid,text,text,text)', 'supervision_documents_list(uuid)', 'supervision_comment_add(uuid,text)'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
