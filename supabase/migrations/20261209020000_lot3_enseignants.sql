-- Lot 3 : espace enseignant.
--  * teacher_profiles : profil demandé par la personne, validé par le chef du département concerné ou l'administration ; il n'accorde AUCUN droit
--    de département ni d'administration (le rôle du compte ne change pas) ;
--  * teacher_works : publications, travaux et collaborations, saisis par l'enseignant (affichés comme déclarés par lui) ;
--  * supervisions : un étudiant demande un encadrement, l'enseignant accepte ou refuse ; seuls les projets déjà publics et approuvés sont montrés ;
--  * événements : un enseignant validé crée et gère SES ateliers et conférences, gratuits ;
--  * page publique : un enseignant validé a la page publique unique (rôle 'teacher').
-- Additif. Retour arrière : drop function teacher_apply(jsonb), teacher_me(), teacher_review_list(), teacher_review(uuid, text, text), teacher_public(uuid),
--   teacher_directory(text), teacher_work_save(jsonb), teacher_work_delete(uuid), supervision_request(uuid, text, text, uuid), supervision_respond(uuid, boolean, text),
--   supervision_end(uuid), supervision_list(), _is_teacher(uuid), _teacher_can_review(uuid) ; drop table supervisions, teacher_works, teacher_profiles ;
--   retirer « _is_teacher » de public_profile et des fonctions d'événements ; réexécuter _member_kind (20261209010000).

create table if not exists teacher_profiles (
  user_id uuid primary key references profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'suspended')),
  grade text not null default '' check (char_length(grade) <= 80),
  institution text not null check (char_length(btrim(institution)) between 2 and 120),
  department text not null check (char_length(btrim(department)) between 2 and 120),
  field text not null default '' check (char_length(field) <= 120),
  specialties text[] not null default '{}',
  bio text not null default '' check (char_length(bio) <= 1500),
  review_note text not null default '' check (char_length(review_note) <= 500),
  reviewed_by uuid references profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists teacher_works (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  kind text not null check (kind in ('publication', 'travail', 'collaboration')),
  title text not null check (char_length(btrim(title)) between 3 and 160),
  summary text not null default '' check (char_length(summary) <= 1000),
  link text not null default '' check (link = '' or link ~* '^https?://\S+$'),
  year integer check (year is null or year between 1960 and 2100),
  created_at timestamptz not null default now()
);
create index if not exists teacher_works_teacher on teacher_works (teacher_id, created_at desc);
create table if not exists supervisions (
  id uuid primary key default gen_random_uuid(),
  teacher_id uuid not null references teacher_profiles(user_id) on delete cascade,
  student_id uuid not null references profiles(id) on delete cascade,
  project_id uuid references projects(id) on delete set null,
  topic text not null check (char_length(btrim(topic)) between 3 and 160),
  message text not null default '' check (char_length(message) <= 1000),
  status text not null default 'pending' check (status in ('pending', 'accepted', 'refused', 'ended')),
  answer text not null default '' check (char_length(answer) <= 500),
  created_at timestamptz not null default now(),
  answered_at timestamptz
);
create unique index if not exists supervisions_one_open on supervisions (teacher_id, student_id) where status in ('pending', 'accepted');
alter table teacher_profiles enable row level security;
alter table teacher_works enable row level security;
alter table supervisions enable row level security;
revoke all on teacher_profiles, teacher_works, supervisions from anon, authenticated;

create or replace function _is_teacher(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teacher_profiles t join profiles p on p.id = t.user_id
                  where t.user_id = p_user and t.status = 'approved' and not coalesce(p.suspended, false))
$$;
revoke all on function _is_teacher(uuid) from public, anon;
grant execute on function _is_teacher(uuid) to authenticated;

-- Qui valide : l'administration et la direction, ou le chef du département déclaré par l'enseignant. Jamais soi-même.
create or replace function _teacher_can_review(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and auth.uid() <> p_user and (
    coalesce(current_role_name()::text, '') in ('admin', 'direction')
    or exists (select 1 from teacher_profiles t where t.user_id = p_user and _dept_sees_name(t.department)))
$$;
revoke all on function _teacher_can_review(uuid) from public, anon, authenticated;

create or replace function teacher_apply(p jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_old teacher_profiles%rowtype; v_status text; v_role text;
  v_inst text := btrim(coalesce(p->>'institution', '')); v_dept text := btrim(coalesce(p->>'department', ''));
begin
  perform _assert_active();
  select role::text into v_role from profiles where id = me;
  if v_role in ('student', 'company') then raise exception 'Un compte étudiant ou entreprise ne peut pas devenir un profil enseignant : utilisez un compte personnel'; end if;
  if char_length(v_inst) not between 2 and 120 then raise exception 'Indiquez votre établissement'; end if;
  if char_length(v_dept) not between 2 and 120 then raise exception 'Indiquez votre département'; end if;
  select * into v_old from teacher_profiles where user_id = me for update;
  if v_old.status = 'suspended' then raise exception 'Ce profil est suspendu : contactez l''administration'; end if;
  -- un profil validé le reste tant que l'établissement et le département ne changent pas
  v_status := case when v_old.status = 'approved' and lower(v_old.institution) = lower(v_inst) and lower(v_old.department) = lower(v_dept) then 'approved' else 'pending' end;
  insert into teacher_profiles (user_id, status, grade, institution, department, field, specialties, bio)
  values (me, v_status, btrim(coalesce(p->>'grade', '')), v_inst, v_dept, btrim(coalesce(p->>'field', '')), _lot2_list(p->'specialties'), btrim(coalesce(p->>'bio', '')))
  on conflict (user_id) do update set status = excluded.status, grade = excluded.grade, institution = excluded.institution, department = excluded.department,
    field = excluded.field, specialties = excluded.specialties, bio = excluded.bio, review_note = case when excluded.status = 'pending' then '' else teacher_profiles.review_note end, updated_at = now();
  if v_status = 'pending' and v_old.status is distinct from 'pending' then
    insert into notifications (user_id, kind, title, body, data)
      select a.id, 'teacher_review', 'Profil enseignant à valider', display_name(me) || ' demande la validation de son profil enseignant (' || v_dept || ').', jsonb_build_object('user', me)
        from profiles a
       where a.id <> me and not coalesce(a.suspended, false) and (a.role::text = 'admin'
          or exists (select 1 from departments d where d.id = _dept_of(a.id) and lower(btrim(d.name)) = lower(v_dept)));
  end if;
  return teacher_me();
end $$;

create or replace function teacher_me() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return (select jsonb_build_object('status', t.status, 'grade', t.grade, 'institution', t.institution, 'department', t.department, 'field', t.field,
                    'specialties', to_jsonb(t.specialties), 'bio', t.bio, 'review_note', t.review_note)
            from teacher_profiles t where t.user_id = auth.uid());
end $$;

create or replace function teacher_review_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_role text := coalesce(current_role_name()::text, '');
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if v_role not in ('admin', 'direction', 'dept') then raise exception 'Action non autorisée'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', t.user_id, 'name', p.name, 'status', t.status, 'grade', t.grade, 'institution', t.institution,
                      'department', t.department, 'field', t.field, 'specialties', to_jsonb(t.specialties), 'updated_at', t.updated_at)
                    order by (t.status <> 'pending'), t.updated_at desc)
                     from teacher_profiles t join profiles p on p.id = t.user_id where _teacher_can_review(t.user_id)), '[]'::jsonb);
end $$;

create or replace function teacher_review(p_user uuid, p_decision text, p_note text default '') returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_status text; v_note text := left(btrim(coalesce(p_note, '')), 500);
begin
  perform _assert_active();
  if not _teacher_can_review(p_user) then raise exception 'Demande introuvable'; end if;
  v_status := case p_decision when 'approve' then 'approved' when 'reject' then 'rejected' when 'suspend' then 'suspended' end;
  if v_status is null then raise exception 'Décision inconnue'; end if;
  if v_status <> 'approved' and char_length(v_note) < 5 then raise exception 'Indiquez le motif (5 caractères au moins)'; end if;
  update teacher_profiles set status = v_status, review_note = v_note, reviewed_by = auth.uid(), reviewed_at = now(), updated_at = now() where user_id = p_user;
  if not found then raise exception 'Demande introuvable'; end if;
  perform notify_user(p_user, 'teacher_status',
    case v_status when 'approved' then 'Profil enseignant validé' when 'rejected' then 'Profil enseignant refusé' else 'Profil enseignant suspendu' end,
    case v_status when 'approved' then 'Votre page publique d’enseignant est en ligne.' else v_note end, jsonb_build_object('status', v_status));
  return jsonb_build_object('status', v_status);
end $$;

create or replace function teacher_work_save(p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_id uuid := nullif(p->>'id', '')::uuid;
begin
  perform _assert_active();
  if not exists (select 1 from teacher_profiles where user_id = me and status in ('pending', 'approved')) then raise exception 'Créez d''abord votre profil enseignant'; end if;
  if char_length(btrim(coalesce(p->>'title', ''))) not between 3 and 160 then raise exception 'Titre : 3 à 160 caractères'; end if;
  if coalesce(p->>'kind', '') not in ('publication', 'travail', 'collaboration') then raise exception 'Type inconnu'; end if;
  if coalesce(btrim(p->>'link'), '') <> '' and btrim(p->>'link') !~* '^https?://\S+$' then raise exception 'Le lien doit commencer par http:// ou https://'; end if;
  if v_id is null then
    if (select count(*) from teacher_works where teacher_id = me) >= 200 then raise exception '200 éléments au plus'; end if;
    insert into teacher_works (teacher_id, kind, title, summary, link, year)
    values (me, p->>'kind', btrim(p->>'title'), left(btrim(coalesce(p->>'summary', '')), 1000), btrim(coalesce(p->>'link', '')), nullif(p->>'year', '')::integer)
    returning id into v_id;
  else
    update teacher_works set kind = p->>'kind', title = btrim(p->>'title'), summary = left(btrim(coalesce(p->>'summary', '')), 1000),
      link = btrim(coalesce(p->>'link', '')), year = nullif(p->>'year', '')::integer where id = v_id and teacher_id = me;
    if not found then raise exception 'Élément introuvable'; end if;
  end if;
  return v_id;
end $$;

create or replace function teacher_work_delete(p_id uuid) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  perform _assert_active();
  delete from teacher_works where id = p_id and teacher_id = auth.uid();
  if not found then raise exception 'Élément introuvable'; end if;
  return true;
end $$;

-- Page publique : profil validé (ou le mien) ; null sinon.
create or replace function teacher_public(p_user uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'status', t.status, 'verified', t.status = 'approved', 'grade', t.grade, 'institution', t.institution, 'department', t.department, 'field', t.field,
    'specialties', to_jsonb(t.specialties), 'bio', t.bio,
    'works', coalesce((select jsonb_agg(jsonb_build_object('id', w.id, 'kind', w.kind, 'title', w.title, 'summary', w.summary, 'link', w.link, 'year', w.year)
                        order by w.year desc nulls last, w.created_at desc) from teacher_works w where w.teacher_id = t.user_id), '[]'::jsonb),
    'supervised', coalesce((select jsonb_agg(jsonb_build_object('project', pr.id, 'title', pr.title, 'student', display_name(s.student_id), 'status', s.status) order by s.answered_at desc)
                        from supervisions s join projects pr on pr.id = s.project_id
                       where s.teacher_id = t.user_id and s.status in ('accepted', 'ended') and pr.status = 'approved' and coalesce(pr.visibility, 'public') = 'public'), '[]'::jsonb),
    'events', coalesce((select jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'kind', e.kind, 'starts_at', e.starts_at, 'place', coalesce(e.place, '')) order by e.starts_at)
                        from events e where e.created_by = t.user_id and e.status = 'published' and e.starts_at > now()), '[]'::jsonb))
    from teacher_profiles t join profiles p on p.id = t.user_id
   where t.user_id = p_user and not coalesce(p.suspended, false) and (t.status = 'approved' or t.user_id = auth.uid())
     and (t.user_id = auth.uid() or (profile_visible(p_user) and not coalesce(is_blocked_between(auth.uid(), p_user), false)))
$$;

create or replace function teacher_directory(p_query text default '') returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(x.j), '[]'::jsonb) from (
    select jsonb_build_object('user_id', t.user_id, 'name', p.name, 'avatar_url', p.avatar_url, 'grade', t.grade, 'department', t.department,
                              'institution', t.institution, 'specialties', to_jsonb(t.specialties)) j
      from teacher_profiles t join profiles p on p.id = t.user_id
     where auth.uid() is not null and t.status = 'approved' and not coalesce(p.suspended, false) and profile_visible(t.user_id)
       and not coalesce(is_blocked_between(auth.uid(), t.user_id), false)
       and (btrim(coalesce(p_query, '')) = '' or strpos(lower(p.name || ' ' || t.department || ' ' || t.field || ' ' || array_to_string(t.specialties, ' ')), lower(btrim(p_query))) > 0)
     order by p.name limit 100) x
$$;

create or replace function supervision_request(p_teacher uuid, p_topic text, p_message text default '', p_project uuid default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_id uuid;
begin
  perform _assert_active();
  if not exists (select 1 from profiles where id = me and role::text = 'student') then raise exception 'La demande d''encadrement est réservée aux étudiants'; end if;
  if not _is_teacher(p_teacher) or coalesce(is_blocked_between(me, p_teacher), false) then raise exception 'Enseignant introuvable'; end if;
  if char_length(btrim(coalesce(p_topic, ''))) not between 3 and 160 then raise exception 'Sujet : 3 à 160 caractères'; end if;
  if p_project is not null and not exists (select 1 from projects where id = p_project and owner_id = me) then raise exception 'Projet introuvable'; end if;
  if (select count(*) from supervisions where student_id = me and status = 'pending') >= 5 then raise exception 'Cinq demandes en attente au plus'; end if;
  begin
    insert into supervisions (teacher_id, student_id, project_id, topic, message)
    values (p_teacher, me, p_project, btrim(p_topic), left(btrim(coalesce(p_message, '')), 1000)) returning id into v_id;
  exception when unique_violation then raise exception 'Vous avez déjà une demande ou un encadrement en cours avec cet enseignant'; end;
  perform notify_user(p_teacher, 'supervision', 'Demande d’encadrement', display_name(me) || ' : ' || btrim(p_topic), jsonb_build_object('supervision', v_id));
  return v_id;
end $$;

create or replace function supervision_respond(p_id uuid, p_accept boolean, p_answer text default '') returns text
language plpgsql security definer set search_path = public as $$
declare s supervisions%rowtype; v_status text := case when coalesce(p_accept, false) then 'accepted' else 'refused' end;
begin
  perform _assert_active();
  select * into s from supervisions where id = p_id and teacher_id = auth.uid() for update;
  if not found or not _is_teacher(auth.uid()) then raise exception 'Demande introuvable'; end if;
  if s.status <> 'pending' then raise exception 'Cette demande a déjà reçu une réponse'; end if;
  update supervisions set status = v_status, answer = left(btrim(coalesce(p_answer, '')), 500), answered_at = now() where id = p_id;
  perform notify_user(s.student_id, 'supervision', case v_status when 'accepted' then 'Encadrement accepté' else 'Encadrement refusé' end,
                      display_name(auth.uid()) || ' : ' || s.topic, jsonb_build_object('supervision', p_id));
  return v_status;
end $$;

-- L'un ou l'autre met fin à un encadrement ; l'étudiant retire aussi une demande en attente.
create or replace function supervision_end(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare s supervisions%rowtype; me uuid := auth.uid();
begin
  perform _assert_active();
  select * into s from supervisions where id = p_id and me in (teacher_id, student_id) for update;
  if not found then raise exception 'Encadrement introuvable'; end if;
  if s.status = 'pending' and me = s.student_id then delete from supervisions where id = p_id; return 'deleted'; end if;
  if s.status <> 'accepted' then raise exception 'Aucun encadrement en cours'; end if;
  update supervisions set status = 'ended' where id = p_id;
  perform notify_user(case when me = s.teacher_id then s.student_id else s.teacher_id end, 'supervision', 'Encadrement terminé', s.topic, jsonb_build_object('supervision', p_id));
  return 'ended';
end $$;

create or replace function supervision_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'as_teacher', s.teacher_id = me,
            'other_id', case when s.teacher_id = me then s.student_id else s.teacher_id end,
            'other', display_name(case when s.teacher_id = me then s.student_id else s.teacher_id end),
            'topic', s.topic, 'message', s.message, 'status', s.status, 'answer', s.answer, 'project', s.project_id,
            'project_title', (select title from projects x where x.id = s.project_id), 'created_at', s.created_at)
          order by (s.status <> 'pending'), s.created_at desc)
          from supervisions s where me in (s.teacher_id, s.student_id)), '[]'::jsonb);
end $$;

revoke all on function teacher_apply(jsonb), teacher_me(), teacher_review_list(), teacher_review(uuid, text, text), teacher_work_save(jsonb), teacher_work_delete(uuid),
  teacher_directory(text), supervision_request(uuid, text, text, uuid), supervision_respond(uuid, boolean, text), supervision_end(uuid), supervision_list() from public, anon;
grant execute on function teacher_apply(jsonb), teacher_me(), teacher_review_list(), teacher_review(uuid, text, text), teacher_work_save(jsonb), teacher_work_delete(uuid),
  teacher_directory(text), supervision_request(uuid, text, text, uuid), supervision_respond(uuid, boolean, text), supervision_end(uuid), supervision_list() to authenticated;
revoke all on function teacher_public(uuid) from public;
grant execute on function teacher_public(uuid) to anon, authenticated;

create or replace function _member_kind(p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select case when _is_teacher(p_user) then 'teacher' when role::text = 'student' then 'student' when role::text in ('company', 'other') then 'company' else '' end
    from profiles where id = p_user
$$;

-- Événements et page publique : les fonctions en vigueur, ouvertes aux enseignants validés pour leurs propres événements gratuits.

-- Modification sur place : la définition EN VIGUEUR est relue puis complétée (les gardes ajoutées après coup restent intactes). Échec si le motif a disparu.
create or replace function _lot3_patch_fn(p_name text, p_old text, p_new text) returns void
language plpgsql set search_path = public as $patch$
declare r record; v_def text; pos integer; n integer := 0;
begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.proname = p_name loop
    v_def := replace(pg_get_functiondef(r.oid), E'
', E'
');
    if position(p_new in v_def) > 0 then n := n + 1; continue; end if;
    pos := position(p_old in v_def);
    if pos = 0 then raise exception 'lot3 : motif introuvable dans %', p_name; end if;
    execute overlay(v_def placing p_new from pos for char_length(p_old));
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'lot3 : fonction introuvable : %', p_name; end if;
end $patch$;
revoke all on function _lot3_patch_fn(text, text, text) from public, anon, authenticated;
select _lot3_patch_fn('event_create', $m$if coalesce(current_role_name()::text, '') not in ('dept', 'direction', 'admin') then$m$, $m$if coalesce(current_role_name()::text, '') not in ('dept', 'direction', 'admin') and not _is_teacher(auth.uid()) then$m$);
select _lot3_patch_fn('event_create', $m$insert into events ($m$, $m$if coalesce(p_price, 0) > 0 and coalesce(current_role_name()::text, '') not in ('dept', 'direction', 'admin') then raise exception 'Les événements d''un enseignant sont gratuits'; end if;
  insert into events ($m$);
select _lot3_patch_fn('event_update', $m$if v_role not in ('dept', 'direction', 'admin') then$m$, $m$if v_role not in ('dept', 'direction', 'admin') and not _is_teacher(auth.uid()) then$m$);
select _lot3_patch_fn('event_cancel', $m$if v_role not in ('dept', 'direction', 'admin') then$m$, $m$if v_role not in ('dept', 'direction', 'admin') and not _is_teacher(auth.uid()) then$m$);
select _lot3_patch_fn('event_update', $m$v_changed := $m$, $m$if coalesce(p_price, 0) > 0 and v_role not in ('dept', 'direction', 'admin') then raise exception 'Les événements d''un enseignant sont gratuits'; end if;
  v_changed := $m$);
select _lot3_patch_fn('events_managed', $m$not (has_admin_permission('finance.read') or v_role in ('dept', 'direction'))$m$, $m$not (has_admin_permission('finance.read') or v_role in ('dept', 'direction') or _is_teacher(auth.uid()))$m$);
select _lot3_patch_fn('event_registrants', $m$not (has_admin_permission('finance.read') or v_role in ('dept', 'direction'))$m$, $m$not (has_admin_permission('finance.read') or v_role in ('dept', 'direction') or _is_teacher(auth.uid()))$m$);
select _lot3_patch_fn('public_profile', $m$'role', case when p.role::text in$m$, $m$'role', case when _is_teacher(p.id) then 'teacher' when p.role::text in$m$);
select _lot3_patch_fn('public_profile', $m$or (p.role::text in ('student', 'company', 'other'))$m$, $m$or _is_teacher(p.id) or (p.role::text in ('student', 'company', 'other'))$m$);
drop function _lot3_patch_fn(text, text, text);

-- Index de tête des clés étrangères.
create index if not exists supervisions_teacher on supervisions (teacher_id);
create index if not exists supervisions_student on supervisions (student_id);
create index if not exists supervisions_project on supervisions (project_id);
create index if not exists teacher_profiles_reviewer on teacher_profiles (reviewed_by);

-- Suivi d'un encadrement : étapes proposées par l'enseignant ou l'étudiant, réalisation documentée par l'un ou l'autre,
-- validation par l'enseignant seul. Rien n'est modifiable une fois l'encadrement terminé.
create table if not exists supervision_steps (
  id uuid primary key default gen_random_uuid(),
  supervision_id uuid not null references supervisions(id) on delete cascade,
  author_id uuid references profiles(id) on delete set null,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  due_on date,
  status text not null default 'todo' check (status in ('todo', 'done', 'validated', 'redo')),
  work_note text not null default '' check (char_length(work_note) <= 1500),
  review_note text not null default '' check (char_length(review_note) <= 500),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists supervision_steps_supervision on supervision_steps (supervision_id, created_at);
create index if not exists supervision_steps_author on supervision_steps (author_id);
alter table supervision_steps enable row level security;
revoke all on supervision_steps from anon, authenticated;

create or replace function supervision_steps_list(p_supervision uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare s supervisions%rowtype;
begin
  select * into s from supervisions where id = p_supervision and auth.uid() in (teacher_id, student_id);
  if not found then raise exception 'Encadrement introuvable'; end if;
  return jsonb_build_object('as_teacher', s.teacher_id = auth.uid(), 'status', s.status, 'topic', s.topic,
    'other', display_name(case when s.teacher_id = auth.uid() then s.student_id else s.teacher_id end),
    'steps', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'title', x.title, 'due_on', x.due_on, 'status', x.status,
                  'work_note', x.work_note, 'review_note', x.review_note) order by x.created_at)
                from supervision_steps x where x.supervision_id = s.id), '[]'::jsonb));
end $$;

create or replace function supervision_step_add(p_supervision uuid, p_title text, p_due date default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare s supervisions%rowtype; v_id uuid; v text := btrim(coalesce(p_title, ''));
begin
  perform _assert_active();
  select * into s from supervisions where id = p_supervision and auth.uid() in (teacher_id, student_id);
  if not found then raise exception 'Encadrement introuvable'; end if;
  if s.status <> 'accepted' then raise exception 'Le suivi commence quand l''encadrement est accepté, et s''arrête à sa fin'; end if;
  if char_length(v) not between 3 and 160 then raise exception 'Étape : 3 à 160 caractères'; end if;
  if (select count(*) from supervision_steps where supervision_id = s.id) >= 50 then raise exception '50 étapes au plus'; end if;
  insert into supervision_steps (supervision_id, author_id, title, due_on) values (s.id, auth.uid(), v, p_due) returning id into v_id;
  perform notify_user(case when s.teacher_id = auth.uid() then s.student_id else s.teacher_id end, 'supervision', 'Nouvelle étape de suivi',
    left(s.topic || ' : ' || v, 300), jsonb_build_object('supervision', s.id));
  return v_id;
end $$;

-- p_action : 'done' (travail réalisé, décrit) par l'un ou l'autre ; 'validate' ou 'redo' par l'enseignant seul.
create or replace function supervision_step_update(p_step uuid, p_action text, p_note text default '') returns text
language plpgsql security definer set search_path = public as $$
declare x supervision_steps%rowtype; s supervisions%rowtype; v text := btrim(coalesce(p_note, '')); v_new text;
begin
  perform _assert_active();
  select * into x from supervision_steps where id = p_step for update;
  if found then select * into s from supervisions where id = x.supervision_id and auth.uid() in (teacher_id, student_id); end if;
  if s.id is null then raise exception 'Étape introuvable'; end if;
  if s.status <> 'accepted' then raise exception 'L''encadrement est terminé : le suivi ne change plus'; end if;
  if p_action = 'done' then
    if x.status = 'validated' then raise exception 'Étape déjà validée'; end if;
    if char_length(v) not between 10 and 1500 then raise exception 'Décrivez ce qui a été réalisé (10 caractères au moins)'; end if;
    v_new := 'done';
    update supervision_steps set status = v_new, work_note = v, review_note = '', updated_at = now() where id = x.id;
  elsif p_action in ('validate', 'redo') then
    if s.teacher_id <> auth.uid() then raise exception 'La validation revient à l''enseignant'; end if;
    if x.status <> 'done' then raise exception 'Aucune réalisation à examiner'; end if;
    if p_action = 'redo' and char_length(v) < 5 then raise exception 'Dites ce qu''il faut reprendre'; end if;
    v_new := case when p_action = 'validate' then 'validated' else 'redo' end;
    update supervision_steps set status = v_new, review_note = left(v, 500), updated_at = now() where id = x.id;
  else
    raise exception 'Action inconnue';
  end if;
  perform notify_user(case when s.teacher_id = auth.uid() then s.student_id else s.teacher_id end, 'supervision',
    case v_new when 'done' then 'Étape réalisée' when 'validated' then 'Étape validée' else 'Étape à reprendre' end,
    left(s.topic || ' : ' || x.title, 300), jsonb_build_object('supervision', s.id));
  return v_new;
end $$;

revoke all on function supervision_steps_list(uuid), supervision_step_add(uuid, text, date), supervision_step_update(uuid, text, text) from public, anon;
grant execute on function supervision_steps_list(uuid), supervision_step_add(uuid, text, date), supervision_step_update(uuid, text, text) to authenticated;
