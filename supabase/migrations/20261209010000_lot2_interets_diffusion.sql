-- Lot 2 : centres d'intérêt, publications ciblées, notifications aux abonnés.
--  * member_interests : secteurs, filières, compétences et centres d'intérêt choisis par chacun (lisibles par lui seul) ;
--  * post_audience : à qui l'auteur adresse sa publication. Ce n'est PAS un droit d'accès : la publication reste visible comme avant,
--    le ciblage sert au fil « Pour vous » et aux notifications ;
--  * circle_feed_page : nouvelle portée 'foryou' (mêmes colonnes, mêmes règles de visibilité qu'avant) ;
--  * notifications : les abonnés sont prévenus d'une nouvelle publication (12 h minimum entre deux alertes d'un même auteur) ;
--    les personnes correspondant au ciblage ne le sont que si elles l'ont demandé.
-- Additif. Retour arrière : drop trigger trg_lot2_notify_post on posts ; drop function _lot2_notify_post() cascade, _lot2_notify_matches(uuid), interests_get(), interests_set(jsonb),
--   post_audience_set(uuid, jsonb), post_audience_get(uuid) ; drop table post_audience, member_interests ; retirer la portée 'foryou' de circle_feed_page.

create table if not exists member_interests (
  user_id uuid primary key references profiles(id) on delete cascade,
  sectors text[] not null default '{}',
  fields text[] not null default '{}',
  skills text[] not null default '{}',
  interests text[] not null default '{}',
  notify_matches boolean not null default false,
  updated_at timestamptz not null default now()
);
alter table member_interests enable row level security;
revoke all on member_interests from anon, authenticated;

create table if not exists post_audience (
  post_id uuid primary key references posts(id) on delete cascade,
  sectors text[] not null default '{}',
  fields text[] not null default '{}',
  skills text[] not null default '{}',
  interests text[] not null default '{}',
  kinds text[] not null default '{}' check (kinds <@ array['student', 'teacher', 'company']),
  updated_at timestamptz not null default now()
);
alter table post_audience enable row level security;
revoke all on post_audience from anon, authenticated;

-- Liste saisie par une personne : sans blancs ni doublons (casse ignorée), 12 entrées de 40 caractères au plus.
create or replace function _lot2_list(p jsonb) returns text[]
language plpgsql immutable set search_path = public as $$
declare v text[];
begin
  if p is null or jsonb_typeof(p) = 'null' then return '{}'; end if;
  if jsonb_typeof(p) <> 'array' then raise exception 'Liste attendue'; end if;
  select coalesce(array_agg(x.v order by x.pos), '{}') into v from (
    select distinct on (lower(btrim(e.value))) btrim(e.value) v, e.ord pos
      from jsonb_array_elements_text(p) with ordinality e(value, ord)
     where btrim(e.value) <> '' order by lower(btrim(e.value)), e.ord) x;
  if cardinality(v) > 12 then raise exception '12 choix au plus par rubrique'; end if;
  if exists (select 1 from unnest(v) t where length(t) > 40) then raise exception '40 caractères au plus par choix'; end if;
  return v;
end $$;
revoke all on function _lot2_list(jsonb) from public, anon, authenticated;

create or replace function interests_get() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_build_object('sectors', to_jsonb(m.sectors), 'fields', to_jsonb(m.fields), 'skills', to_jsonb(m.skills),
                          'interests', to_jsonb(m.interests), 'notify_matches', m.notify_matches)
                     from member_interests m where m.user_id = auth.uid()),
    jsonb_build_object('sectors', '[]'::jsonb, 'fields', '[]'::jsonb, 'skills', '[]'::jsonb, 'interests', '[]'::jsonb, 'notify_matches', false));
end $$;

create or replace function interests_set(p jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  perform _assert_active();
  insert into member_interests (user_id, sectors, fields, skills, interests, notify_matches, updated_at)
  values (auth.uid(), _lot2_list(p->'sectors'), _lot2_list(p->'fields'), _lot2_list(p->'skills'), _lot2_list(p->'interests'),
          coalesce((p->>'notify_matches')::boolean, false), now())
  on conflict (user_id) do update set sectors = excluded.sectors, fields = excluded.fields, skills = excluded.skills,
    interests = excluded.interests, notify_matches = excluded.notify_matches, updated_at = now();
  return interests_get();
end $$;

-- Nature d'un membre pour le ciblage. Le lot 3 la complète pour les enseignants.
create or replace function _member_kind(p_user uuid) returns text
language sql stable security definer set search_path = public as $$
  select case when role::text = 'student' then 'student' when role::text in ('company', 'other') then 'company' else '' end
    from profiles where id = p_user
$$;
revoke all on function _member_kind(uuid) from public, anon, authenticated;

-- Tout ce qui décrit une personne : ses choix, plus sa filière, ses compétences de profil et le secteur de son organisation.
create or replace function _lot2_terms(p_user uuid) returns text[]
language sql stable security definer set search_path = public as $$
  select coalesce(array_agg(distinct lower(btrim(t))) filter (where btrim(t) <> ''), '{}') from (
    select unnest(m.sectors || m.fields || m.skills || m.interests) t from member_interests m where m.user_id = p_user
    union all select p.department from profiles p where p.id = p_user and p.department is not null
    union all select s from profiles p, regexp_split_to_table(coalesce(p.skills, ''), '[,;•\n]') s where p.id = p_user
    union all select c.sector from company_profiles c where c.owner_id = p_user and c.sector is not null
  ) x
$$;
revoke all on function _lot2_terms(uuid) from public, anon, authenticated;

-- Vrai si la publication s'adresse à cette personne. Une entreprise qui ne choisit pas de public s'adresse d'office à son secteur.
create or replace function _lot2_matches(p_post uuid, p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from posts x join company_profiles c on c.owner_id = x.author_id
     where x.id = p_post and not exists (select 1 from post_audience a where a.post_id = x.id)
       and btrim(coalesce(c.sector, '')) <> '' and lower(btrim(c.sector)) = any (_lot2_terms(p_user))
  ) or exists (
    select 1 from post_audience a
     where a.post_id = p_post
       and (cardinality(a.kinds) = 0 or _member_kind(p_user) = any (a.kinds))
       and (cardinality(a.sectors || a.fields || a.skills || a.interests) = 0 and cardinality(a.kinds) > 0
            or exists (select 1 from unnest(a.sectors || a.fields || a.skills || a.interests) w where lower(w) = any (_lot2_terms(p_user)))))
$$;
revoke all on function _lot2_matches(uuid, uuid) from public, anon, authenticated;

create or replace function post_audience_set(p_post uuid, p jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
declare v_kinds text[];
begin
  perform _assert_active();
  if not exists (select 1 from posts x where x.id = p_post and x.author_id = auth.uid()) then raise exception 'Publication introuvable'; end if;
  v_kinds := _lot2_list(p->'kinds');
  if not v_kinds <@ array['student', 'teacher', 'company'] then raise exception 'Public inconnu'; end if;
  insert into post_audience (post_id, sectors, fields, skills, interests, kinds, updated_at)
  values (p_post, _lot2_list(p->'sectors'), _lot2_list(p->'fields'), _lot2_list(p->'skills'), _lot2_list(p->'interests'), v_kinds, now())
  on conflict (post_id) do update set sectors = excluded.sectors, fields = excluded.fields, skills = excluded.skills,
    interests = excluded.interests, kinds = excluded.kinds, updated_at = now();
  perform _lot2_notify_matches(p_post); -- le ciblage est souvent posé juste après la mise en ligne
  return true;
end $$;

create or replace function post_audience_get(p_post uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('sectors', to_jsonb(a.sectors), 'fields', to_jsonb(a.fields), 'skills', to_jsonb(a.skills),
                            'interests', to_jsonb(a.interests), 'kinds', to_jsonb(a.kinds))
    from post_audience a join posts x on x.id = a.post_id
   where a.post_id = p_post and x.author_id = auth.uid()
$$;

revoke all on function interests_get(), interests_set(jsonb), post_audience_set(uuid, jsonb), post_audience_get(uuid) from public, anon;
grant execute on function interests_get(), interests_set(jsonb), post_audience_set(uuid, jsonb), post_audience_get(uuid) to authenticated;

-- Alerte les personnes visées qui l'ont demandé (publication en ligne seulement ; sans effet sinon).
create or replace function _lot2_notify_matches(p_post uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v_post posts%rowtype; v_user uuid;
begin
  select * into v_post from posts where id = p_post;
  if v_post.status is distinct from 'published' or v_post.community_id is not null or v_post.repost_of is not null then return; end if;
  if not profile_visible(v_post.author_id) then return; end if;
  for v_user in
    select m.user_id from member_interests m where m.notify_matches and m.user_id <> v_post.author_id and _lot2_matches(v_post.id, m.user_id) limit 500
  loop
    if _h132_can_notify(v_user, v_post.author_id)
       and not exists (select 1 from notifications n where n.user_id = v_user and n.kind in ('new_post', 'post_match')
                        and (n.data->>'post' = v_post.id::text or (n.kind = 'post_match' and n.created_at > now() - interval '12 hours'))) then
      perform notify_user(v_user, 'post_match', 'Une publication pour vous', display_name(v_post.author_id) || ' a publié sur un sujet que vous suivez.',
                          jsonb_build_object('post', v_post.id, 'user', v_post.author_id));
    end if;
  end loop;
end $$;
revoke all on function _lot2_notify_matches(uuid) from public, anon, authenticated;

-- Notifications à la mise en ligne. Différé à la fin de la transaction : le ciblage posé avec la publication est alors connu.
create or replace function _lot2_notify_post() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_post posts%rowtype; v_user uuid;
begin
  select * into v_post from posts where id = new.id;
  if v_post.status is distinct from 'published' or v_post.community_id is not null or v_post.repost_of is not null then return null; end if;
  if not profile_visible(v_post.author_id) then return null; end if;
  for v_user in
    select e.user_id from engagements e where e.kind = 'follow' and e.ref = v_post.author_id::text and e.status = 'active' limit 2000
  loop
    if _h132_can_notify(v_user, v_post.author_id)
       and not exists (select 1 from notifications n where n.user_id = v_user and n.kind = 'new_post' and n.data->>'user' = v_post.author_id::text
                        and (n.data->>'post' = v_post.id::text or n.created_at > now() - interval '12 hours')) then
      perform notify_user(v_user, 'new_post', 'Nouvelle publication', display_name(v_post.author_id) || ' a publié.',
                          jsonb_build_object('post', v_post.id, 'user', v_post.author_id));
    end if;
  end loop;
  perform _lot2_notify_matches(v_post.id);
  return null;
end $$;
revoke all on function _lot2_notify_post() from public, anon, authenticated;

drop trigger if exists trg_lot2_notify_post on posts;
create constraint trigger trg_lot2_notify_post after insert or update of status on posts
  deferrable initially deferred for each row execute function _lot2_notify_post();

-- Fil : la fonction en vigueur, complétée par la portée 'foryou' (publications qui s'adressent à moi). Mêmes colonnes, mêmes règles de visibilité.

-- Modification sur place : la définition EN VIGUEUR est relue puis complétée (les gardes ajoutées après coup restent intactes). Échec si le motif a disparu.
create or replace function _lot2_patch_fn(p_name text, p_old text, p_new text) returns void
language plpgsql set search_path = public as $patch$
declare r record; v_def text; pos integer; n integer := 0;
begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.proname = p_name loop
    v_def := replace(pg_get_functiondef(r.oid), E'
', E'
');
    if position(p_new in v_def) > 0 then n := n + 1; continue; end if;
    pos := position(p_old in v_def);
    if pos = 0 then raise exception 'lot2 : motif introuvable dans %', p_name; end if;
    execute overlay(v_def placing p_new from pos for char_length(p_old));
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'lot2 : fonction introuvable : %', p_name; end if;
end $patch$;
revoke all on function _lot2_patch_fn(text, text, text) from public, anon, authenticated;
select _lot2_patch_fn('circle_feed_page', $m$not in ('all', 'following') then$m$, $m$not in ('all', 'following', 'foryou') then$m$);
select _lot2_patch_fn('circle_feed_page', $m$and (coalesce(p_scope, 'all') = 'all' or exists$m$, $m$and (coalesce(p_scope, 'all') = 'all' or (p_scope = 'foryou' and auth.uid() is not null and p.author_id <> auth.uid() and _lot2_matches(p.id, auth.uid())) or p_scope = 'following' and exists$m$);
drop function _lot2_patch_fn(text, text, text);

-- Besoins des entreprises : proposés d'abord, et signalés (à ceux qui l'ont demandé), aux étudiants du secteur, de la filière ou de la catégorie.
create or replace function _need_matches(p_mission uuid, p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from missions m
      left join company_profiles c on c.owner_id = m.client_id
      cross join lateral unnest(array[c.sector, m.filiere, _need_category(m.category, m.description)]) w
     where m.id = p_mission and btrim(coalesce(w, '')) <> '' and lower(btrim(w)) = any (_lot2_terms(p_user)))
$$;
revoke all on function _need_matches(uuid, uuid) from public, anon, authenticated;

create or replace function _lot2_notify_need() returns trigger
language plpgsql security definer set search_path = public as $$
declare m missions%rowtype; v_user uuid;
begin
  select * into m from missions where id = new.id;
  -- les missions réservées à un département ne sont pas diffusées largement
  if m.status is distinct from 'published' or m.kind = 'mission' then return null; end if;
  for v_user in
    select i.user_id from member_interests i join profiles p on p.id = i.user_id
     where i.notify_matches and p.role::text = 'student' and i.user_id <> m.client_id and _need_matches(m.id, i.user_id) limit 500
  loop
    if _h132_can_notify(v_user, m.client_id)
       and not exists (select 1 from notifications n where n.user_id = v_user and n.kind = 'need_match' and n.data->>'mission_id' = m.id::text) then
      perform notify_user(v_user, 'need_match', 'Un besoin dans votre domaine', left(coalesce(m.title, m.number), 200), jsonb_build_object('mission_id', m.id));
    end if;
  end loop;
  return null;
end $$;
revoke all on function _lot2_notify_need() from public, anon, authenticated;
drop trigger if exists trg_lot2_notify_need on missions;
create constraint trigger trg_lot2_notify_need after insert or update of status, category, filiere on missions
  deferrable initially deferred for each row execute function _lot2_notify_need();

create or replace function _lot2_patch_need(p_old text, p_new text) returns void
language plpgsql set search_path = public as $patch$
declare v_def text := replace(pg_get_functiondef('public.open_needs()'::regprocedure), chr(13), ''); pos integer;
begin
  if position(p_new in v_def) > 0 then return; end if;
  pos := position(p_old in v_def);
  if pos = 0 then raise exception 'lot2 : motif introuvable dans open_needs'; end if;
  execute overlay(v_def placing p_new from pos for char_length(p_old));
end $patch$;
revoke all on function _lot2_patch_need(text, text) from public, anon, authenticated;
select _lot2_patch_need($m$'number', m.number,$m$, $m$'number', m.number, 'match', _need_matches(m.id, auth.uid()),$m$);
select _lot2_patch_need($m$order by m.created_at desc)$m$, $m$order by _need_matches(m.id, auth.uid()) desc, m.created_at desc)$m$);
drop function _lot2_patch_need(text, text);
