-- Projets et innovations : la validation revient à l'administrateur seul (décision du propriétaire, 29 novembre 2026).
-- Les départements et établissements ne valident plus et ne reçoivent plus la demande.
-- Retour arrière : réappliquer les définitions précédentes de _can_review_project, review_project et project_save_full.

CREATE OR REPLACE FUNCTION public._can_review_project(p_project uuid)
 RETURNS boolean
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare r text := coalesce(current_role_name()::text, '');
begin
  if auth.uid() is null then return false; end if;
  return r = 'admin';
end $function$;

CREATE OR REPLACE FUNCTION public.review_project(p_id uuid, p_approve boolean, p_note text)
 RETURNS text
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p projects%rowtype;
begin
  if coalesce(current_role_name()::text, '') <> 'admin' then raise exception 'Réservé à l''administrateur'; end if;
  select * into p from projects where id = p_id;
  if not found or p.status <> 'submitted' then raise exception 'Aucun projet à examiner'; end if;
  if not _can_review_project(p.id) then raise exception 'Réservé à l''administrateur'; end if;
  if not p_approve and char_length(trim(coalesce(p_note, ''))) < 5 then raise exception 'Motif du refus obligatoire'; end if;
  update projects set status = case when p_approve then 'approved' else 'rejected' end, review_note = nullif(left(trim(coalesce(p_note, '')), 1000), ''), updated_at = now() where id = p.id;
  insert into notifications (user_id, kind, title, body, data) values (p.owner_id, 'project', case when p_approve then 'Projet accepté' else 'Projet refusé' end, p.title, jsonb_build_object('project_id', p.id));
  return case when p_approve then 'approved' else 'rejected' end;
end $function$;

CREATE OR REPLACE FUNCTION public.project_save_full(p_id uuid, p_kind text, p_title text, p_summary text, p_department text, p_details jsonb, p_media jsonb, p_visibility text, p_publish boolean)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare p projects%rowtype; pid uuid; d jsonb := coalesce(p_details, '{}'::jsonb); m jsonb := coalesce(p_media, '[]'::jsonb); miss text[] := '{}'; e jsonb; k text; v jsonb; v_dept text := nullif(left(trim(coalesce(p_department, '')), 120), '');
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if coalesce(current_role_name()::text, '') not in ('student', 'dept', 'admin') then raise exception 'Réservé aux étudiants'; end if;
  if p_kind not in ('innovation', 'projet') then raise exception 'Type invalide'; end if;
  if p_visibility not in ('private', 'public') then raise exception 'Visibilité invalide'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 120 then raise exception 'Titre : 3 à 120 caractères'; end if;
  if jsonb_typeof(d) <> 'object' or pg_column_size(d) > 40000 then raise exception 'Fiche trop volumineuse'; end if;
  if jsonb_typeof(m) <> 'array' or pg_column_size(m) > 12000 then raise exception 'Trop de médias'; end if;
  d := _project_details_clean(d);
  for e in select * from jsonb_array_elements(m) loop
    if jsonb_typeof(e) <> 'object' or coalesce(e->>'type', '') not in ('image', 'video') or coalesce(e->>'path', '') not like auth.uid()::text || '/%' or char_length(e->>'path') > 300 then
      raise exception 'Média invalide : seuls vos propres fichiers peuvent être joints';
    end if;
  end loop;
  if d ? 'ip' then
    if jsonb_typeof(d->'ip') <> 'object' or pg_column_size(d->'ip') > 4000 then raise exception 'Propriété intellectuelle : fiche invalide'; end if;
    for k, v in select * from jsonb_each(d->'ip') loop
      if jsonb_typeof(v) <> 'string' or char_length(v #>> '{}') > 500 then raise exception 'Propriété intellectuelle : « % » invalide (500 caractères au plus)', k; end if;
    end loop;
  end if;
  if p_publish then
    if char_length(trim(coalesce(p_summary, ''))) < 30 then miss := array_append(miss, 'description (30 caractères minimum)'); end if;
    if char_length(trim(coalesce(d->>'domain', ''))) < 2 then miss := array_append(miss, 'domaine'); end if;
    if char_length(trim(coalesce(d->>'problem', ''))) < 10 then miss := array_append(miss, 'problème résolu'); end if;
    if char_length(trim(coalesce(d->>'solution', ''))) < 10 then miss := array_append(miss, 'solution proposée'); end if;
    if char_length(trim(coalesce(d->>'progress', ''))) < 2 then miss := array_append(miss, 'état d''avancement'); end if;
    if char_length(trim(coalesce(d->>'contact_email', ''))) + char_length(trim(coalesce(d->>'contact_phone', ''))) < 5 then miss := array_append(miss, 'un contact'); end if;
    if array_length(miss, 1) > 0 then raise exception 'Pour publier, complétez : %', array_to_string(miss, ', '); end if;
  end if;
  if p_id is null then
    insert into projects (owner_id, kind, title, summary, department, details, media, visibility, status)
    values (auth.uid(), p_kind, trim(p_title), nullif(left(trim(coalesce(p_summary, '')), 4000), ''), v_dept, d, m, p_visibility, case when p_publish then 'submitted' else 'draft' end) returning id into pid;
  else
    select * into p from projects where id = p_id and owner_id = auth.uid() for update;
    if not found then raise exception 'Projet introuvable'; end if;
    if p.status = 'submitted' then raise exception 'Ce projet est en cours d''examen : il ne peut plus être modifié jusqu''à la décision'; end if;
    if p.status = 'approved' and not p_publish then raise exception 'Un projet publié ne se modifie qu''en le renvoyant en validation (il quitte le catalogue jusqu''à la décision)'; end if;
    update projects set kind = p_kind, title = trim(p_title), summary = nullif(left(trim(coalesce(p_summary, '')), 4000), ''), department = v_dept,
      details = d, media = m, visibility = p_visibility,
      status = case when p_publish then 'submitted' when p.status = 'rejected' then 'draft' else p.status end, updated_at = now()
    where id = p.id;
    pid := p.id;
  end if;
  if p_publish then
    insert into notifications (user_id, kind, title, body, data)
    select r, 'project', case when p.status = 'approved' then 'Projet modifié à revalider' else 'Projet à examiner' end, trim(p_title), jsonb_build_object('project_id', pid)
    from (select id from profiles where role::text = 'admin') a(r) where r <> auth.uid();
    if p.status = 'approved' then
      insert into notifications (user_id, kind, title, body, data)
      values (auth.uid(), 'project', 'Projet renvoyé en validation',
              left('« ' || trim(p_title) || ' » n''est plus dans le catalogue public jusqu''à la décision du département. Sa campagne éventuelle reste ouverte.', 500), jsonb_build_object('project_id', pid));
    end if;
  end if;
  return pid;
end $function$;
