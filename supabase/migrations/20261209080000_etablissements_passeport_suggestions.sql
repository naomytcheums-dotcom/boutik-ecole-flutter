-- Établissements (page publique), passeport des autres acteurs et mise en relation expliquée.
--  * institution_pages : présentation et site saisis par la direction de l'établissement ou l'administration ;
--  * institution_public / institutions_directory : établissements VÉRIFIÉS seulement, avec des faits enregistrés ;
--  * actor_record : le « passeport » de chaque acteur, chaque rubrique disant d'où vient l'information (aucune blockchain) ;
--  * suggestions : correspondances sur des mots réellement renseignés, avec leur raison. Ni note, ni validation.
-- Additif. Retour arrière : drop function institution_public(uuid), institutions_directory(text), institution_page_save(uuid, text, text), actor_record(uuid),
--   suggestions(), _common_terms(text[], text[]) ; drop table institution_pages ; recréer _lot2_terms (20261209010000).

create table if not exists institution_pages (
  institution_id uuid primary key references institutions(id) on delete cascade,
  presentation text not null default '' check (char_length(presentation) <= 3000),
  website text not null default '' check (website = '' or (website ~* '^https?://[^ ]+\.[^ ]+' and char_length(website) <= 200)),
  updated_by uuid references profiles(id) on delete set null,
  updated_at timestamptz not null default now()
);
create index if not exists institution_pages_updated_by_idx on institution_pages (updated_by);
alter table institution_pages enable row level security;
revoke all on institution_pages from anon, authenticated;

create or replace function _institution_editor(p_id uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (coalesce(current_role_name()::text, '') = 'admin'
      or (coalesce(current_role_name()::text, '') = 'direction' and exists (select 1 from profiles where id = auth.uid() and institution_id = p_id)))
$$;
revoke all on function _institution_editor(uuid) from public, anon, authenticated;

create or replace function institution_page_save(p_id uuid, p_presentation text, p_website text default '') returns void
language plpgsql security definer set search_path = public as $$
declare v_site text := btrim(coalesce(p_website, ''));
begin
  perform _assert_active();
  if not _institution_editor(p_id) then raise exception 'Réservé à la direction de l''établissement et à l''administration'; end if;
  if not exists (select 1 from institutions where id = p_id and status = 'verified') then raise exception 'Établissement introuvable'; end if;
  if v_site <> '' and v_site !~* '^https?://[^ ]+\.[^ ]+' then raise exception 'Le site doit commencer par http'; end if;
  insert into institution_pages (institution_id, presentation, website, updated_by)
  values (p_id, left(btrim(coalesce(p_presentation, '')), 3000), left(v_site, 200), auth.uid())
  on conflict (institution_id) do update set presentation = excluded.presentation, website = excluded.website, updated_by = excluded.updated_by, updated_at = now();
  perform _h13_audit('Page d''établissement modifiée', 'id=' || p_id::text, 'Organisation');
end $$;

create or replace function institutions_directory(p_query text default '') returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(x.j), '[]'::jsonb) from (
    select jsonb_build_object('id', i.id, 'name', i.name, 'city', coalesce(i.city, '')) j from institutions i
     where i.status = 'verified' and (btrim(coalesce(p_query, '')) = '' or strpos(lower(i.name || ' ' || coalesce(i.short_name, '') || ' ' || coalesce(i.city, '')), lower(btrim(p_query))) > 0)
     order by i.name limit 100) x
$$;

create or replace function institution_public(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare i institutions%rowtype;
begin
  select * into i from institutions where id = p_id and status = 'verified';
  if not found then return null; end if;
  return jsonb_build_object('id', i.id, 'name', i.name, 'short_name', coalesce(i.short_name, ''), 'city', coalesce(i.city, ''),
    'presentation', coalesce((select presentation from institution_pages where institution_id = i.id), ''),
    'website', coalesce((select website from institution_pages where institution_id = i.id), ''),
    'can_edit', _institution_editor(i.id),
    'departments', coalesce((select jsonb_agg(d.name order by d.name) from departments d where d.institution_id = i.id and d.status = 'verified'), '[]'::jsonb),
    'programs', coalesce((select jsonb_agg(distinct g.name order by g.name) from programs g where g.institution_id = i.id and g.active), '[]'::jsonb),
    'posts', coalesce((select jsonb_agg(x.j) from (select jsonb_build_object('id', o.id, 'title', o.caption, 'author', o.author_id) j from posts o join profiles p on p.id = o.author_id
                   where p.institution_id = i.id and p.role::text in ('dept', 'direction') and o.status = 'published' and btrim(o.caption) <> '' order by o.published_at desc limit 10) x), '[]'::jsonb),
    'students', (select count(*) from profiles p where p.institution_id = i.id and p.role::text = 'student' and is_verified_student(p.id)),
    'teachers', coalesce((select jsonb_agg(jsonb_build_object('id', t.user_id, 'name', display_name(t.user_id), 'department', t.department))
                    from teacher_profiles t join profiles p on p.id = t.user_id
                   where t.status = 'approved' and not coalesce(p.suspended, false) and (p.institution_id = i.id or lower(t.institution) = lower(i.name))), '[]'::jsonb),
    'projects', coalesce((select jsonb_agg(x.j) from (select jsonb_build_object('id', pr.id, 'title', pr.title) j from projects pr join profiles p on p.id = pr.owner_id
                   where p.institution_id = i.id and pr.status = 'approved' and pr.visibility = 'public' and _h132_author_visible(pr.owner_id, true) order by pr.updated_at desc limit 12) x), '[]'::jsonb),
    'events', coalesce((select jsonb_agg(x.j) from (select jsonb_build_object('id', e.id, 'title', e.title, 'at', e.starts_at) j from events e join profiles p on p.id = e.created_by
                   where p.institution_id = i.id and p.role::text in ('dept', 'direction', 'admin') and e.status = 'published' order by e.starts_at desc limit 10) x), '[]'::jsonb),
    'announcements', coalesce((select jsonb_agg(x.j) from (select jsonb_build_object('id', a.id, 'title', a.title) j from contest_announcements a join profiles p on p.id = a.poster_id
                   where p.institution_id = i.id and p.role::text in ('dept', 'direction') and a.status = 'published' order by a.created_at desc limit 10) x), '[]'::jsonb),
    'partners', coalesce((select jsonb_agg(distinct jsonb_build_object('id', x.org_id, 'name', display_name(x.org_id)))
                   from ann_partners x join contest_announcements a on a.id = x.announcement_id join profiles p on p.id = a.poster_id
                  where p.institution_id = i.id and p.role::text in ('dept', 'direction') and x.status = 'accepted' and a.status in ('published', 'closed')), '[]'::jsonb));
end $$;

-- Passeport : uniquement des rubriques qui contiennent quelque chose, chacune avec l'origine de l'information.
create or replace function actor_record(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_own boolean := coalesce(p_user = auth.uid(), false);
begin
  if not exists (select 1 from profiles where id = p_user and not coalesce(suspended, false)) then return '[]'::jsonb; end if;
  if not v_own and not _h132_author_visible(p_user, true) then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('title', s.title, 'origin', s.origin, 'items', s.items) order by s.pos) from (
    select 1 pos, 'Projets validés' title, 'Examinés puis publiés par l’équipe' origin,
      (select jsonb_agg(jsonb_build_object('label', title, 'at', updated_at) order by updated_at desc) from projects where owner_id = p_user and status = 'approved' and visibility = 'public') items
    union all select 2, 'Encadrements menés à leur terme', 'Acceptés puis clos sur Boutik-École',
      (select jsonb_agg(jsonb_build_object('label', topic, 'at', answered_at) order by answered_at desc) from supervisions where teacher_id = p_user and status = 'ended')
    union all select 3, 'Participation à des jurys', 'Notes réellement enregistrées',
      (select jsonb_agg(jsonb_build_object('label', c.title)) from contests c
        where exists (select 1 from contest_scores sc join contest_submissions su on su.id = sc.submission_id join contest_teams t on t.id = su.team_id where sc.juror_id = p_user and t.contest_id = c.id))
    union all select 4, 'Annonces et événements publiés', 'Validés par l’équipe',
      (select jsonb_agg(jsonb_build_object('label', title, 'at', created_at) order by created_at desc) from contest_announcements where poster_id = p_user and status in ('published', 'closed') and approved_at is not null)
    union all select 5, 'Co-organisations', 'Invitations acceptées',
      (select jsonb_agg(jsonb_build_object('label', a.title, 'at', x.answered_at) order by x.answered_at desc) from ann_partners x join contest_announcements a on a.id = x.announcement_id
        where x.org_id = p_user and x.status = 'accepted' and a.status in ('published', 'closed'))
    union all select 6, 'Participations', 'Inscriptions acceptées par les organisateurs',
      (select jsonb_agg(jsonb_build_object('label', a.title, 'at', x.decided_at) order by x.decided_at desc) from ann_participants x join contest_announcements a on a.id = x.announcement_id
        where x.user_id = p_user and x.status = 'accepted')
    union all select 7, 'Accompagnements confirmés', 'Acceptés par les porteurs, qui ont accepté leur affichage ; aucune somme n’est certifiée',
      (select jsonb_agg(jsonb_build_object('label', pr.title, 'at', d.updated_at) order by d.updated_at desc) from investor_deals d join projects pr on pr.id = d.project_id
        where d.investor_id = p_user and d.status = 'supported' and d.public and pr.status = 'approved' and pr.visibility = 'public')
    union all select 8, 'Publications et travaux', 'Déclarés par l’enseignant, non vérifiés',
      (select jsonb_agg(jsonb_build_object('label', w.title) order by w.created_at desc) from teacher_works w join teacher_profiles t on t.user_id = w.teacher_id where w.teacher_id = p_user and t.status = 'approved')
  ) s where s.items is not null), '[]'::jsonb);
end $$;

-- Mots qui décrivent une personne : on ajoute les spécialités d'enseignant et les domaines de ses projets.
create or replace function _lot2_terms(p_user uuid) returns text[]
language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(distinct lower(btrim(t))) filter (where btrim(t) <> ''), '{}') from (
    select unnest(m.sectors || m.fields || m.skills || m.interests) t from member_interests m where m.user_id = p_user
    union all select p.department from profiles p where p.id = p_user and p.department is not null
    union all select s from profiles p, regexp_split_to_table(coalesce(p.skills, ''), '[,;•\n]') s where p.id = p_user
    union all select c.sector from company_profiles c where c.owner_id = p_user and c.sector is not null
    union all select unnest(t.specialties || array[t.field]) from teacher_profiles t where t.user_id = p_user and t.status = 'approved'
    union all select pr.details->>'domain' from projects pr where pr.owner_id = p_user and pr.status = 'approved' and pr.details->>'domain' is not null
  ) x
$$;
revoke all on function _lot2_terms(uuid) from public, anon, authenticated;

create or replace function _common_terms(p_mine text[], p_theirs text[]) returns text[]
language sql immutable set search_path = public as $$
  select array(select distinct btrim(t) from unnest(p_theirs) t where t is not null and btrim(t) <> '' and lower(btrim(t)) = any (p_mine))
$$;
revoke all on function _common_terms(text[], text[]) from public, anon, authenticated;

create or replace function suggestions() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); v_terms text[]; v_city text; v_class text; v_role text;
  v_talents jsonb; v_orgs jsonb; v_projects jsonb; v_teachers jsonb;
begin
  if me is null then raise exception 'Connexion requise'; end if;
  perform _assert_active();
  v_terms := _lot2_terms(me);
  v_class := _viewer_class();
  v_role := coalesce(current_role_name()::text, '');
  select lower(btrim(coalesce(city, ''))) into v_city from profiles where id = me;

  -- talents : mêmes protections que la recherche de talents (organisation vérifiée ou équipe, consentement de l'étudiant)
  if v_class in ('org_ok', 'staff') then
    select jsonb_agg(x.j) into v_talents from (
      select jsonb_build_object('id', p.id, 'title', case when v_class = 'staff' or _cv_published(p.id) then p.name else _short_name(p.name) end,
               'subtitle', coalesce(p.department, ''), 'reasons', to_jsonb(r.reasons)) j
        from profiles p
        cross join lateral (select _common_terms(v_terms, array[p.department] || regexp_split_to_array(coalesce(p.skills, ''), '[,;•\n]')) reasons) r
       where p.role::text = 'student' and p.id <> me and not coalesce(p.suspended, false) and is_verified_student(p.id)
         and profile_in_directory(p.id) and _talent_visible(p.id) and not _h131_blocked(me, p.id) and cardinality(r.reasons) > 0
       order by cardinality(r.reasons) desc, p.created_at desc limit 10) x;
  end if;

  select jsonb_agg(x.j) into v_orgs from (
    select jsonb_build_object('id', c.owner_id, 'title', c.company_name, 'subtitle', concat_ws(' · ', c.sector, c.city),
             'reasons', to_jsonb(r.reasons || case when v_city <> '' and lower(btrim(coalesce(c.city, ''))) = v_city then array['même ville : ' || c.city] else '{}'::text[] end)) j
      from company_profiles c
      cross join lateral (select _common_terms(v_terms, array[c.sector]) reasons) r
     where c.status = 'approved' and c.owner_id <> me and cardinality(r.reasons) > 0 and not _h131_blocked(me, c.owner_id) and _h132_author_visible(c.owner_id, true)
     order by (lower(btrim(coalesce(c.city, ''))) = v_city) desc, c.company_name limit 10) x;

  select jsonb_agg(x.j) into v_projects from (
    select jsonb_build_object('id', p.id, 'title', p.title, 'subtitle', coalesce(p.details->>'domain', p.department, ''), 'reasons', to_jsonb(r.reasons)) j
      from projects p
      cross join lateral (select _common_terms(v_terms, array[p.details->>'domain', p.department]) reasons) r
     where p.status = 'approved' and p.visibility = 'public' and p.owner_id <> me and cardinality(r.reasons) > 0
       and _h132_author_visible(p.owner_id, true) and not _h131_blocked(me, p.owner_id)
     order by cardinality(r.reasons) desc, p.updated_at desc limit 10) x;

  select jsonb_agg(x.j) into v_teachers from (
    select jsonb_build_object('id', t.user_id, 'title', display_name(t.user_id), 'subtitle', concat_ws(' · ', t.department, t.institution), 'reasons', to_jsonb(r.reasons)) j
      from teacher_profiles t join profiles p on p.id = t.user_id
      cross join lateral (select _common_terms(v_terms, t.specialties || array[t.field, t.department]) reasons) r
     where t.status = 'approved' and t.user_id <> me and not coalesce(p.suspended, false) and cardinality(r.reasons) > 0
       and not _h131_blocked(me, t.user_id)
     order by cardinality(r.reasons) desc limit 10) x;

  return jsonb_build_object('has_terms', cardinality(v_terms) > 0, 'role', v_role,
    'talents', coalesce(v_talents, '[]'::jsonb), 'organisations', coalesce(v_orgs, '[]'::jsonb),
    'projects', coalesce(v_projects, '[]'::jsonb), 'teachers', coalesce(v_teachers, '[]'::jsonb));
end $$;

revoke all on function institution_page_save(uuid, text, text), suggestions() from public, anon;
grant execute on function institution_page_save(uuid, text, text), suggestions() to authenticated;
revoke all on function institutions_directory(text), institution_public(uuid), actor_record(uuid) from public;
grant execute on function institutions_directory(text), institution_public(uuid), actor_record(uuid) to anon, authenticated;
