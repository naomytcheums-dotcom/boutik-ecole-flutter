-- Lot 5 : une entreprise vérifiée organise ses propres concours et hackathons notés, avec le moteur existant
-- (équipes, dépôt, jury, notes, classement). Elle prépare, l'administration valide avant publication.
--  * Elle ne gère que les siens ; elle ne voit ni ceux des départements en brouillon, ni ceux d'une autre entreprise.
--  * Jurés : un enseignant validé ou un membre actif de son équipe (la réponse est la même si le compte n'existe pas).
--  * Pas de dotation en argent ici : une récompense passe par une annonce, où la somme est conservée avant publication.
--  * Après validation, le texte du concours ne change plus ; dates et places peuvent seulement être élargies.
-- Les fonctions existantes sont modifiées sur place (leurs protections sont conservées).
-- Additif. Retour arrière : drop function contest_org_queue(), contest_org_decide(uuid, boolean, text), contest_org_mine() ;
--   recréer save_contest, set_contest_status, assign_contest_juror, moderate_contest_team et _contest_staff_for depuis leur
--   définition précédente ; drop function _contest_org(), _contest_juror_for_org(uuid) ; alter table contests drop column submitted_at, drop column review_note.

alter table contests add column if not exists submitted_at timestamptz;
alter table contests add column if not exists review_note text not null default '';

create or replace function _contest_org() returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and coalesce(current_role_name()::text, '') = 'company' and _org_approved(auth.uid())
$$;
create or replace function _contest_juror_for_org(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from teacher_profiles t where t.user_id = p_user and t.status = 'approved')
      or exists (select 1 from company_members m where m.owner_id = auth.uid() and m.user_id = p_user and m.status = 'active')
$$;
-- Appelées seulement par des fonctions « security definer » : personne ne les exécute directement.
revoke all on function _contest_org(), _contest_juror_for_org(uuid) from public, anon, authenticated;

create or replace function _lot5_patch_fn(p_name text, p_old text, p_new text) returns void
language plpgsql set search_path = public as $patch$
declare r record; v_def text; pos integer; n integer := 0;
begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.proname = p_name loop
    v_def := replace(pg_get_functiondef(r.oid), E'\r', '');
    if position(p_new in v_def) > 0 then n := n + 1; continue; end if;
    pos := position(p_old in v_def);
    if pos = 0 then raise exception 'lot5 : motif introuvable dans %', p_name; end if;
    execute overlay(v_def placing p_new from pos for char_length(p_old));
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'lot5 : fonction introuvable : %', p_name; end if;
end $patch$;
revoke all on function _lot5_patch_fn(text, text, text) from public, anon, authenticated;

-- L'entreprise est « responsable » de ses propres concours (les règles de lecture existantes passent toutes par cette fonction).
select _lot5_patch_fn('_contest_staff_for', $m$_dept_sees(c.created_by))))$m$,
  $m$_dept_sees(c.created_by))) or (_contest_org() and exists (select 1 from contests c where c.id = p_contest and c.created_by = auth.uid())))$m$);

select _lot5_patch_fn('save_contest', $m$if not is_contest_staff() then$m$, $m$if not (is_contest_staff() or _contest_org()) then$m$);
select _lot5_patch_fn('save_contest', $m$if char_length(trim(coalesce(p_title, ''))) not between 3 and 120$m$,
  $m$if _contest_org() and coalesce(p_prize, 0) > 0 then raise exception 'Pour une récompense en argent, publiez une annonce avec récompense : la somme est conservée avant la publication'; end if;
  if char_length(trim(coalesce(p_title, ''))) not between 3 and 120$m$);
select _lot5_patch_fn('save_contest', $m$case when p_publish then 'published' else 'draft' end$m$, $m$case when p_publish and not _contest_org() then 'published' else 'draft' end$m$);
select _lot5_patch_fn('save_contest', $m$v_fee := coalesce(p_entry_fee, c.entry_fee);$m$,
  $m$v_fee := coalesce(p_entry_fee, c.entry_fee);
    if _contest_org() and c.status <> 'draft' and (trim(p_title) <> c.title or coalesce(trim(p_description), '') <> c.description
       or coalesce(trim(p_theme), '') <> c.theme or coalesce(trim(p_rules), '') <> c.rules) then
      raise exception 'Après validation, le texte du concours ne change plus : seules les dates et les places peuvent être élargies';
    end if;$m$);
select _lot5_patch_fn('save_contest', $m$c.status = 'draft' and p_publish then 'published' else c.status end$m$,
  $m$c.status = 'draft' and p_publish and not _contest_org() then 'published' else c.status end$m$);
select _lot5_patch_fn('save_contest', $m$insert into audit_log (actor, action, target, category, level)$m$,
  $m$if _contest_org() then
    if p_publish and exists (select 1 from contests where id = cid and status = 'draft' and submitted_at is null) then
      insert into notifications (user_id, kind, title, body, data)
        select id, 'contest', 'Concours d''entreprise à valider', trim(p_title), jsonb_build_object('contest_id', cid, 'review', true)
          from profiles where role::text = 'admin' and not coalesce(suspended, false);
    end if;
    update contests set submitted_at = case when p_publish then coalesce(submitted_at, now()) end,
      review_note = case when p_publish then '' else review_note end where id = cid and status = 'draft';
  end if;
  insert into audit_log (actor, action, target, category, level)$m$);

select _lot5_patch_fn('set_contest_status', $m$if not is_contest_staff() then$m$, $m$if not (is_contest_staff() or _contest_org()) then$m$);
select _lot5_patch_fn('moderate_contest_team', $m$if not is_contest_staff() then$m$, $m$if not (is_contest_staff() or _contest_org()) then$m$);
select _lot5_patch_fn('assign_contest_juror', $m$if not is_contest_staff() then$m$, $m$if not (is_contest_staff() or _contest_org()) then$m$);
select _lot5_patch_fn('assign_contest_juror', $m$if not found then raise exception 'Compte introuvable'; end if;$m$,
  $m$if _contest_org() and p_add and (not found or not _contest_juror_for_org(u.id)) then raise exception 'Juré non éligible : indiquez un enseignant validé ou un membre actif de votre équipe'; end if;
  if not found then raise exception 'Compte introuvable'; end if;$m$);
drop function _lot5_patch_fn(text, text, text);

-- Mes concours (entreprise) : état, équipes, dépôts, nombre de notes, jurés.
create or replace function contest_org_mine() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _contest_org() then raise exception 'Réservé à une entreprise vérifiée'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object(
      'id', c.id, 'title', c.title, 'description', c.description, 'theme', c.theme, 'rules', c.rules, 'city', c.city,
      'reg_close_at', c.reg_close_at, 'submit_close_at', c.submit_close_at, 'places', c.places, 'entry_fee', c.entry_fee,
      'status', c.status, 'submitted', c.submitted_at is not null, 'review_note', c.review_note,
      'jurors', coalesce((select jsonb_agg(jsonb_build_object('name', display_name(j.user_id), 'email', p.email) order by display_name(j.user_id))
                            from contest_jurors j join profiles p on p.id = j.user_id where j.contest_id = c.id), '[]'::jsonb),
      'teams', coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'name', t.name, 'hidden', t.hidden,
                            'members', (select count(*) from contest_members m where m.team_id = t.id and m.status in ('captain', 'member')),
                            'project', s.title, 'description', s.description, 'demo_url', s.demo_url, 'submitted', coalesce(s.submitted, false),
                            'notes', (select count(*) from contest_scores x where x.submission_id = s.id)) order by t.name)
                          from contest_teams t left join contest_submissions s on s.team_id = t.id and s.submitted where t.contest_id = c.id), '[]'::jsonb)
    ) order by c.created_at desc) from contests c where c.created_by = auth.uid()), '[]'::jsonb);
end $$;

create or replace function contest_org_queue() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if coalesce(current_role_name()::text, '') <> 'admin' then raise exception 'Réservé à l''administrateur'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'title', c.title, 'organizer', display_name(c.created_by), 'organizer_id', c.created_by,
      'description', c.description, 'theme', c.theme, 'rules', c.rules, 'city', c.city, 'reg_close_at', c.reg_close_at,
      'submit_close_at', c.submit_close_at, 'places', c.places, 'entry_fee', c.entry_fee, 'submitted_at', c.submitted_at) order by c.submitted_at)
    from contests c join profiles p on p.id = c.created_by where c.status = 'draft' and c.submitted_at is not null and p.role::text = 'company'), '[]'::jsonb);
end $$;

create or replace function contest_org_decide(p_id uuid, p_approve boolean, p_note text default '') returns text
language plpgsql security definer set search_path = public as $$
declare c contests%rowtype; v text := left(btrim(coalesce(p_note, '')), 500);
begin
  perform _assert_active();
  if coalesce(current_role_name()::text, '') <> 'admin' then raise exception 'Réservé à l''administrateur'; end if;
  select * into c from contests where id = p_id and status = 'draft' and submitted_at is not null for update;
  if not found then raise exception 'Aucun concours à valider'; end if;
  if not p_approve and char_length(v) < 5 then raise exception 'Indiquez le motif (5 caractères au moins)'; end if;
  if p_approve and c.reg_close_at <= now() then raise exception 'La clôture des inscriptions est passée : demandez à l''entreprise de la reporter'; end if;
  update contests set status = case when p_approve then 'published' else 'draft' end, submitted_at = case when p_approve then submitted_at end,
    review_note = v, updated_at = now() where id = c.id;
  perform notify_user(c.created_by, 'contest', case when p_approve then 'Concours publié' else 'Concours à corriger' end,
    left(c.title || case when v = '' then '' else ' : ' || v end, 300), jsonb_build_object('contest_id', c.id, 'mine', true));
  insert into audit_log (actor, action, target, category, level)
    values (auth.uid()::text, case when p_approve then 'Concours d''entreprise validé' else 'Concours d''entreprise renvoyé' end, c.title, 'Concours', 'Sensible');
  return case when p_approve then 'published' else 'draft' end;
end $$;

revoke all on function contest_org_mine(), contest_org_queue(), contest_org_decide(uuid, boolean, text) from public, anon;
grant execute on function contest_org_mine(), contest_org_queue(), contest_org_decide(uuid, boolean, text) to authenticated;
