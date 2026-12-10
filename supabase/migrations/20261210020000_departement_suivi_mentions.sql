-- Additif : compléments de l'espace Département.
-- Réseau social général, images/vidéos/documents, mentions « Publié par / Validé par », portées de visibilité,
-- droits fins des contributeurs, suivi d'un département, circuit des projets d'innovation, recherche.

alter table dept_posts add column if not exists media jsonb not null default '[]'::jsonb;
alter table dept_posts add column if not exists attachments jsonb not null default '[]'::jsonb;
alter table dept_posts add column if not exists audience text not null default 'public' check (audience in ('public', 'university', 'department'));
alter table dept_posts add column if not exists social_post_id uuid references posts(id) on delete set null;
alter table dept_posts drop constraint if exists dept_posts_kind_check;
alter table dept_posts add constraint dept_posts_kind_check check (kind in ('news', 'event', 'project', 'innovation', 'publication', 'opportunity', 'collaboration', 'achievement', 'official'));

alter table dept_contributors add column if not exists allowed_kinds text[] not null default '{}';
alter table dept_contributors add column if not exists can_attach boolean not null default true;

-- Qui peut voir un contenu d'une portée donnée.
create or replace function _dept_audience_ok(p_dept uuid, p_audience text, p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select case
    when p_audience = 'public' then true
    when p_user is null then false
    when p_audience = 'department' then exists (select 1 from profiles where id = p_user and department_id = p_dept)
    else exists (select 1 from profiles u join departments d on d.id = p_dept
                  where u.id = p_user and d.institution_id is not null
                    and (u.institution_id = d.institution_id or exists (select 1 from departments x where x.id = u.department_id and x.institution_id = d.institution_id)))
  end
$$;
revoke all on function _dept_audience_ok(uuid, text, uuid) from public, anon, authenticated;

create or replace function _dept_validator_label(p dept_posts) returns text
language sql stable security definer set search_path = public as $$
  select case
    when p.validated_by is null then null
    when p.kind = 'official' then coalesce((select i.name from departments d join institutions i on i.id = d.institution_id where d.id = p.department_id), 'Université')
    else 'Département ' || (select name from departments where id = p.department_id)
  end
$$;
revoke all on function _dept_validator_label(dept_posts) from public, anon, authenticated;

-- Enregistrement : mêmes règles qu'avant, plus portée, médias, documents et droits du contributeur.
create or replace function dept_post_save(p_dept uuid, p_id uuid, p jsonb, p_submit boolean default false) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; v_kind text := coalesce(nullif(p->>'kind', ''), 'news'); v_status text; head boolean := _dept_is_head(p_dept); old dept_posts;
  v_aud text; v_media jsonb; v_att jsonb; c dept_contributors; m jsonb;
begin
  if not (head or _dept_is_contributor(p_dept)) then raise exception 'Accès refusé à ce département'; end if;
  if v is not null then
    select * into old from dept_posts where id = v and department_id = p_dept for update;
    if not found then raise exception 'Publication introuvable'; end if;
    if old.author_id <> auth.uid() and not head then raise exception 'Vous ne pouvez modifier que vos propres publications'; end if;
    if old.status in ('published', 'archived') then raise exception 'Une publication publiée ne se modifie plus : archivez-la puis créez-en une nouvelle'; end if;
  end if;
  v_aud := coalesce(nullif(p->>'audience', ''), old.audience, 'public');
  v_media := case when p ? 'media' then coalesce(p->'media', '[]'::jsonb) else coalesce(old.media, '[]'::jsonb) end;
  v_att := case when p ? 'attachments' then coalesce(p->'attachments', '[]'::jsonb) else coalesce(old.attachments, '[]'::jsonb) end;
  if jsonb_typeof(v_media) <> 'array' or jsonb_typeof(v_att) <> 'array' then raise exception 'Fichiers invalides'; end if;
  if jsonb_array_length(v_media) > 6 or jsonb_array_length(v_att) > 5 then raise exception '6 images ou vidéos et 5 documents au plus'; end if;
  if v_aud <> 'public' and jsonb_array_length(v_media) > 0 then raise exception 'Les images et vidéos sont réservées aux publications publiques : joignez un document'; end if;
  -- on ne rattache que ses propres fichiers (ou ceux déjà présents sur la publication)
  for m in select * from jsonb_array_elements(v_media) loop
    if coalesce(m->>'kind', '') not in ('image', 'video') then raise exception 'Type de média invalide'; end if;
    if split_part(coalesce(m->>'path', ''), '/', 1) <> auth.uid()::text and not coalesce(old.media, '[]'::jsonb) @> jsonb_build_array(m) then raise exception 'Média invalide'; end if;
  end loop;
  for m in select * from jsonb_array_elements(v_att) loop
    if split_part(coalesce(m->>'path', ''), '/', 1) <> p_dept::text then raise exception 'Document invalide'; end if;
  end loop;
  if not head then
    select * into c from dept_contributors where department_id = p_dept and user_id = auth.uid() and revoked_at is null limit 1;
    if cardinality(c.allowed_kinds) > 0 and not v_kind = any (c.allowed_kinds) then raise exception 'Ce type de publication ne vous est pas autorisé'; end if;
    if not c.can_attach and (jsonb_array_length(v_media) > 0 or jsonb_array_length(v_att) > 0) then raise exception 'L''ajout de fichiers ne vous est pas autorisé'; end if;
  end if;
  v_status := case when not p_submit then 'draft' when head and v_kind <> 'official' then 'published' else 'pending' end;
  if v is null then
    insert into dept_posts (department_id, author_id, kind, title, body, audience, media, attachments, status, published_at, validated_by, validated_at)
    values (p_dept, auth.uid(), v_kind, trim(coalesce(p->>'title', '')), left(coalesce(p->>'body', ''), 8000), v_aud, v_media, v_att, v_status,
            case when v_status = 'published' then now() end, case when v_status = 'published' then auth.uid() end, case when v_status = 'published' then now() end) returning id into v;
  else
    update dept_posts set kind = v_kind, title = trim(coalesce(p->>'title', title)), body = left(coalesce(p->>'body', body), 8000), audience = v_aud, media = v_media, attachments = v_att, status = v_status,
      published_at = case when v_status = 'published' then now() end, validated_by = case when v_status = 'published' then auth.uid() end,
      validated_at = case when v_status = 'published' then now() end, updated_at = now() where id = v;
  end if;
  perform _dept_log(p_dept, 'publication_' || v_status, v::text);
  return v;
end $$;

create or replace function dept_posts_manage(p_dept uuid, p_status text default '') returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare head boolean := _dept_is_head(p_dept);
begin
  if not (head or _dept_is_contributor(p_dept) or _dept_inst_admin(p_dept)) then raise exception 'Accès refusé à ce département'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title, 'body', p.body, 'kind', p.kind, 'status', p.status, 'audience', p.audience, 'media', p.media, 'attachments', p.attachments,
      'author', display_name(p.author_id), 'mine', p.author_id = auth.uid(), 'decision_reason', p.decision_reason, 'created_at', p.created_at) order by p.created_at desc)
    from dept_posts p where p.department_id = p_dept and (p_status = '' or p.status = p_status) and (head or _dept_inst_admin(p_dept) or p.author_id = auth.uid())), '[]'::jsonb);
end $$;

create or replace function dept_contributor_rights_set(p_dept uuid, p_user uuid, p_kinds text[], p_can_attach boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if not _dept_is_head(p_dept) then raise exception 'Réservé au responsable du département'; end if;
  update dept_contributors set allowed_kinds = coalesce(p_kinds, '{}'), can_attach = coalesce(p_can_attach, true) where department_id = p_dept and user_id = p_user and revoked_at is null;
  if not found then raise exception 'Contributeur introuvable'; end if;
  perform _dept_log(p_dept, 'contributeur_droits', p_user::text);
end $$;

create or replace function dept_contributors_list(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not (_dept_is_head(p_dept) or _dept_inst_admin(p_dept)) then raise exception 'Accès refusé'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', c.user_id, 'name', display_name(c.user_id), 'granted_at', c.granted_at, 'kinds', c.allowed_kinds, 'can_attach', c.can_attach) order by c.granted_at)
    from dept_contributors c where c.department_id = p_dept and c.revoked_at is null), '[]'::jsonb);
end $$;

-- Réseau social général : une publication publique publiée apparaît dans le fil commun (pas de second réseau), et en sort à l'archivage.
create or replace function _trg_dept_post_social() returns trigger
language plpgsql security definer set search_path = public as $$
declare d text; v uuid; head_text text; val text; m jsonb; i int := 0;
begin
  if new.status = 'published' and new.audience = 'public' and new.social_post_id is null and exists (select 1 from departments x where x.id = new.department_id and x.status = 'verified') then
    select name into d from departments where id = new.department_id;
    val := _dept_validator_label(new);
    head_text := 'Département ' || d || ' · ' || new.title;
    insert into posts (author_id, kind, media_path, media_kind, caption, body, status, published_at, tags)
    values (new.author_id, case when jsonb_array_length(new.media) > 0 then 'media' else 'text' end,
            new.media->0->>'path', new.media->0->>'kind',
            case when jsonb_array_length(new.media) > 0 then left(head_text, 300) else '' end,
            case when jsonb_array_length(new.media) = 0 then left(head_text || E'\n\n' || left(new.body, 1500) || E'\n\nPublié par : Département ' || d || coalesce(E'\nValidé par : ' || val, ''), 2000) end,
            'published', now(), array['departement'])
    returning id into v;
    for m in select * from jsonb_array_elements(new.media) loop
      insert into post_media (post_id, pos, path, kind) values (v, i, m->>'path', m->>'kind');
      i := i + 1;
    end loop;
    update dept_posts set social_post_id = v where id = new.id;
  elsif new.status in ('archived', 'refused') and new.social_post_id is not null then
    update posts set status = 'hidden' where id = new.social_post_id;
  end if;
  return new;
end $$;
revoke all on function _trg_dept_post_social() from public, anon, authenticated;
drop trigger if exists dept_post_social on dept_posts;
create trigger dept_post_social after insert or update of status on dept_posts for each row execute function _trg_dept_post_social();

-- Suivre un département.
create table if not exists dept_follows (
  department_id uuid not null references departments(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (department_id, user_id)
);
create index if not exists dept_follows_user_idx on dept_follows (user_id);
alter table dept_follows enable row level security;
revoke all on dept_follows from anon, authenticated;

create or replace function dept_follow(p_dept uuid, p_follow boolean) returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if not exists (select 1 from departments where id = p_dept and status = 'verified' and public_page) then raise exception 'Département introuvable'; end if;
  if p_follow then
    insert into dept_follows (department_id, user_id) values (p_dept, auth.uid()) on conflict do nothing;
  else
    delete from dept_follows where department_id = p_dept and user_id = auth.uid();
  end if;
end $$;

-- Les abonnés autorisés à la voir sont prévenus d'une publication réellement publiée (jamais l'auteur).
create or replace function _trg_dept_post_followers() returns trigger
language plpgsql security definer set search_path = public as $$
declare r record; d text;
begin
  if new.status = 'published' and (tg_op = 'INSERT' or old.status is distinct from 'published') then
    select name into d from departments where id = new.department_id;
    for r in select user_id from dept_follows where department_id = new.department_id and user_id <> new.author_id loop
      if _dept_audience_ok(new.department_id, new.audience, r.user_id) then
        perform notify_user(r.user_id, 'department', 'Nouvelle publication : ' || d, new.title, jsonb_build_object('department', new.department_id, 'post', new.id));
      end if;
    end loop;
  end if;
  return new;
end $$;
revoke all on function _trg_dept_post_followers() from public, anon, authenticated;
drop trigger if exists dept_post_followers on dept_posts;
create trigger dept_post_followers after insert or update of status on dept_posts for each row execute function _trg_dept_post_followers();

-- Circuit d'un projet d'innovation : dépôt par l'étudiant, examen du département, transmission à la direction, décision.
create table if not exists dept_innovations (
  id uuid primary key default gen_random_uuid(),
  department_id uuid not null references departments(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  title text not null check (char_length(btrim(title)) between 3 and 200),
  summary text not null check (char_length(btrim(summary)) between 20 and 4000),
  status text not null default 'submitted' check (status in ('submitted', 'in_review', 'changes_requested', 'approved', 'rejected', 'forwarded', 'direction_accepted', 'direction_declined')),
  history jsonb not null default '[]'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists dept_innovations_dept_idx on dept_innovations (department_id, status);
create index if not exists dept_innovations_owner_idx on dept_innovations (owner_id);
alter table dept_innovations enable row level security;
revoke all on dept_innovations from anon, authenticated;

create or replace function _dept_is_direction(p_dept uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select coalesce(_dept_inst_admin(p_dept), false) or exists (select 1 from profiles u join departments d on d.id = p_dept
    where u.id = auth.uid() and u.role::text = 'direction' and u.institution_id = d.institution_id and not coalesce(u.suspended, false))
$$;
revoke all on function _dept_is_direction(uuid) from public, anon, authenticated;

create or replace function dept_innovation_submit(p_id uuid, p_title text, p_summary text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid := p_id; v_dept uuid; it dept_innovations;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if v is null then
    select department_id into v_dept from profiles where id = auth.uid() and not coalesce(suspended, false);
    if v_dept is null then raise exception 'Votre compte doit être rattaché à un département'; end if;
    insert into dept_innovations (department_id, owner_id, title, summary, history)
    values (v_dept, auth.uid(), trim(p_title), trim(p_summary), jsonb_build_array(jsonb_build_object('status', 'submitted', 'by', display_name(auth.uid()), 'at', now()))) returning id into v;
  else
    select * into it from dept_innovations where id = v and owner_id = auth.uid() for update;
    if not found then raise exception 'Projet introuvable'; end if;
    if it.status <> 'changes_requested' then raise exception 'Ce projet n''attend pas de correction'; end if;
    update dept_innovations set title = trim(p_title), summary = trim(p_summary), status = 'submitted', updated_at = now(),
      history = history || jsonb_build_array(jsonb_build_object('status', 'submitted', 'by', display_name(auth.uid()), 'at', now())) where id = v;
  end if;
  return v;
end $$;

create or replace function dept_innovation_decide(p_id uuid, p_status text, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare it dept_innovations; ok boolean;
begin
  select * into it from dept_innovations where id = p_id for update;
  if not found then raise exception 'Projet introuvable'; end if;
  ok := case
    when p_status in ('in_review', 'changes_requested', 'approved', 'rejected') then _dept_is_head(it.department_id) and it.status in ('submitted', 'in_review')
    when p_status = 'forwarded' then _dept_is_head(it.department_id) and it.status = 'approved'
    when p_status in ('direction_accepted', 'direction_declined') then _dept_is_direction(it.department_id) and it.status = 'forwarded'
    else false end;
  if not coalesce(ok, false) then raise exception 'Décision non autorisée à cette étape'; end if;
  if p_status in ('changes_requested', 'rejected', 'direction_declined') and char_length(trim(coalesce(p_note, ''))) < 3 then raise exception 'Indiquez le motif ou les corrections attendues'; end if;
  update dept_innovations set status = p_status, updated_at = now(),
    history = history || jsonb_build_array(jsonb_build_object('status', p_status, 'by', display_name(auth.uid()), 'note', left(trim(coalesce(p_note, '')), 1000), 'at', now())) where id = p_id;
  perform _dept_log(it.department_id, 'projet_' || p_status, p_id::text);
  perform notify_user(it.owner_id, 'department', 'Votre projet a avancé', it.title, jsonb_build_object('innovation', p_id, 'status', p_status));
end $$;

-- p_dept nul : mes projets. Sinon, le responsable voit tout ; la direction seulement ce qui lui a été transmis.
create or replace function dept_innovations_list(p_dept uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare head boolean := p_dept is not null and coalesce(_dept_is_head(p_dept), false); dir boolean := p_dept is not null and coalesce(_dept_is_direction(p_dept), false);
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if p_dept is not null and not (head or dir) then raise exception 'Accès refusé aux projets de ce département'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'title', i.title, 'summary', i.summary, 'status', i.status, 'history', i.history, 'owner', display_name(i.owner_id),
      'as_head', head, 'as_direction', dir) order by i.updated_at desc)
    from dept_innovations i where case when p_dept is null then i.owner_id = auth.uid()
      else i.department_id = p_dept and (head or i.status in ('forwarded', 'direction_accepted', 'direction_declined')) end), '[]'::jsonb);
end $$;

-- Ma boîte d'examen : les projets des départements que je dirige, et ceux transmis à ma direction.
create or replace function dept_innovations_inbox() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', i.id, 'title', i.title, 'summary', i.summary, 'status', i.status, 'history', i.history, 'owner', display_name(i.owner_id),
      'department', (select name from departments where id = i.department_id),
      'as_head', coalesce(_dept_is_head(i.department_id), false), 'as_direction', coalesce(_dept_is_direction(i.department_id), false)) order by i.updated_at desc)
    from dept_innovations i where coalesce(_dept_is_head(i.department_id), false)
      or (i.status in ('forwarded', 'direction_accepted', 'direction_declined') and coalesce(_dept_is_direction(i.department_id), false))), '[]'::jsonb);
end $$;

-- Page publique : rubriques, mentions, et seuls les contenus que la personne a le droit de voir.
create or replace function dept_page_public(p_dept uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare d departments; v_inst text;
begin
  select * into d from departments where id = p_dept and status = 'verified' and public_page;
  if not found then return null; end if;
  select name into v_inst from institutions where id = d.institution_id;
  return jsonb_build_object('id', d.id, 'name', d.name, 'description', d.description, 'mission', d.mission, 'contact_email', d.contact_email, 'website', d.website,
    'institution', v_inst, 'institution_id', d.institution_id,
    'followers', (select count(*) from dept_follows f where f.department_id = d.id),
    'following', exists (select 1 from dept_follows f where f.department_id = d.id and f.user_id = auth.uid()),
    'programs', coalesce((select jsonb_agg(jsonb_build_object('name', g.name, 'level', g.level, 'description', g.description) order by g.name) from inst_programs g where g.department_id = d.id), '[]'::jsonb),
    'teachers', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'name', display_name(p.id), 'grade', t.grade, 'field', t.field) order by p.name)
      from teacher_profiles t join profiles p on p.id = t.user_id where p.department_id = d.id and _is_teacher(p.id)), '[]'::jsonb),
    'posts', coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'body', p.body, 'published_at', p.published_at, 'audience', p.audience,
        'media', p.media, 'attachments', p.attachments,
        'published_by', 'Département ' || d.name, 'author', display_name(p.author_id), 'validated_by', _dept_validator_label(p)) order by p.published_at desc)
      from (select * from dept_posts x where x.department_id = d.id and x.status = 'published' and _dept_audience_ok(d.id, x.audience, auth.uid()) order by x.published_at desc limit 100) p), '[]'::jsonb));
end $$;

create or replace function dept_search(p_query text default '') returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'institution', s.institution)), '[]'::jsonb) from (
    select d.id, d.name, i.name as institution from departments d left join institutions i on i.id = d.institution_id
    where d.status = 'verified' and d.public_page
      and (coalesce(trim(p_query), '') = '' or position(lower(trim(p_query)) in lower(d.name || ' ' || coalesce(i.name, '') || ' ' || coalesce(d.description, ''))) > 0)
    order by d.name limit 50) s
$$;

-- Documents des publications : privés, lisibles seulement par qui peut lire la publication.
create or replace function _dept_file_can_write(p_name text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare v uuid;
begin
  v := split_part(p_name, '/', 1)::uuid;
  return coalesce(_dept_is_head(v), false) or coalesce(_dept_is_contributor(v), false);
exception when invalid_text_representation then return false;
end $$;

create or replace function _dept_file_can_read(p_name text) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare v uuid;
begin
  v := split_part(p_name, '/', 1)::uuid;
  return coalesce(_dept_is_head(v), false) or coalesce(_dept_is_contributor(v), false) or coalesce(_dept_inst_admin(v), false)
    or exists (select 1 from dept_posts p join departments d on d.id = p.department_id
        where p.department_id = v and p.status = 'published' and d.status = 'verified' and d.public_page
          and p.attachments @> jsonb_build_array(jsonb_build_object('path', p_name))
          and _dept_audience_ok(v, p.audience, auth.uid()));
exception when invalid_text_representation then return false;
end $$;

revoke all on function _dept_file_can_write(text), _dept_file_can_read(text) from public;
grant execute on function _dept_file_can_write(text) to authenticated;
grant execute on function _dept_file_can_read(text) to anon, authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('dept-files', 'dept-files', false, 15728640, array['application/pdf', 'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'text/plain', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;
drop policy if exists "documents departement : depot" on storage.objects;
create policy "documents departement : depot" on storage.objects for insert to authenticated with check (bucket_id = 'dept-files' and _dept_file_can_write(name));
drop policy if exists "documents departement : lecture" on storage.objects;
create policy "documents departement : lecture" on storage.objects for select to anon, authenticated using (bucket_id = 'dept-files' and _dept_file_can_read(name));

do $$ declare f text; begin
  foreach f in array array['dept_post_save(uuid,uuid,jsonb,boolean)', 'dept_posts_manage(uuid,text)', 'dept_contributor_rights_set(uuid,uuid,text[],boolean)', 'dept_contributors_list(uuid)',
    'dept_follow(uuid,boolean)', 'dept_innovation_submit(uuid,text,text)', 'dept_innovation_decide(uuid,text,text)', 'dept_innovations_list(uuid)', 'dept_innovations_inbox()'] loop
    execute format('revoke all on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated', f);
  end loop;
end $$;
revoke all on function dept_page_public(uuid), dept_search(text) from public;
grant execute on function dept_page_public(uuid), dept_search(text) to anon, authenticated;
