-- Lot 4 : investisseur / accompagnateur de projets, acteur distinct de l'entreprise.
--  * investor_profiles : profil demandé depuis un compte personnel ou par une entreprise déjà vérifiée, validé par l'administration seule ;
--    aucun droit d'administration ; zones, domaines, formes de financement et fourchette sont DÉCLARÉS par l'investisseur ;
--  * porteur : peut proposer son projet publié à un investisseur ; documents confidentiels lisibles par lui seul et par les investisseurs
--    auxquels il a ouvert l'accès dans un suivi en cours ;
--  * découverte : uniquement les projets déjà approuvés ET publics ; le dossier ne montre jamais les contacts du porteur ;
--  * investor_deals + investor_deal_items : suivi d'un intérêt (messages, rendez-vous, engagement proposé). Le porteur accepte ou refuse.
--    AUCUNE somme ne transite : un « engagement » est une intention écrite et confirmée par les deux parties, pas un paiement ;
--  * page publique : seuls les soutiens que le porteur a accepté de rendre publics sont montrés.
-- Additif. Retour arrière : drop function investor_apply(jsonb), investor_me(), investor_review_list(), investor_review(uuid, text, text), investor_public(uuid),
--   investor_projects(text, boolean), investor_favorite(uuid, boolean), deal_open(uuid, text), deal_message(uuid, text), deal_meeting(uuid, timestamptz, text, text),
--   deal_support(uuid, text, text), deal_answer(bigint, boolean, text, boolean), deal_close(uuid, text), deal_list(), deal_get(uuid), _is_investor(uuid), _deal_of(uuid),
--   _deal_notify(uuid, text, text) ; drop table investor_deal_items, investor_deals, investor_favorites, investor_profiles ;
--   retirer « _is_investor » de public_profile.

create table if not exists investor_profiles (
  user_id uuid primary key references profiles(id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'approved', 'rejected', 'suspended')),
  kind text not null default 'individual' check (kind in ('individual', 'fund', 'incubator', 'institution', 'association', 'company')),
  organisation text not null default '' check (char_length(organisation) <= 120),
  title text not null default '' check (char_length(title) <= 80),
  bio text not null check (char_length(btrim(bio)) between 30 and 1500),
  support_types text[] not null default '{}',
  sectors text[] not null default '{}',
  criteria text not null default '' check (char_length(criteria) <= 1500),
  domains text[] not null default '{}',
  zones text[] not null default '{}',
  funding_types text[] not null default '{}',
  ticket_min bigint check (ticket_min >= 0),
  ticket_max bigint check (ticket_max >= 0),
  contact text not null default '' check (char_length(contact) <= 160),
  review_note text not null default '' check (char_length(review_note) <= 500),
  reviewed_by uuid references profiles(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create table if not exists investor_favorites (
  investor_id uuid not null references investor_profiles(user_id) on delete cascade,
  project_id uuid not null references projects(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (investor_id, project_id)
);
create table if not exists investor_deals (
  id uuid primary key default gen_random_uuid(),
  investor_id uuid not null references investor_profiles(user_id) on delete cascade,
  project_id uuid not null references projects(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  status text not null default 'open' check (status in ('open', 'supported', 'closed')),
  public boolean not null default false,
  opened_by text not null default 'investor' check (opened_by in ('investor', 'owner')),
  docs_granted boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (investor_id, project_id)
);
create index if not exists investor_deals_owner on investor_deals (owner_id, updated_at desc);
create table if not exists investor_deal_items (
  id bigint generated always as identity primary key,
  deal_id uuid not null references investor_deals(id) on delete cascade,
  author_id uuid not null references profiles(id) on delete cascade,
  kind text not null check (kind in ('message', 'meeting', 'support', 'closure')),
  body text not null default '' check (char_length(body) <= 1500),
  at_time timestamptz,
  place text not null default '' check (char_length(place) <= 160),
  support_type text not null default '' check (support_type in ('', 'funding', 'mentoring', 'technical', 'equipment', 'incubation', 'partnership', 'networking', 'expertise', 'market')),
  state text not null default 'info' check (state in ('info', 'proposed', 'accepted', 'refused', 'cancelled')),
  answer text not null default '' check (char_length(answer) <= 500),
  created_at timestamptz not null default now()
);
create index if not exists investor_deal_items_deal on investor_deal_items (deal_id, id);
alter table investor_profiles enable row level security;
alter table investor_favorites enable row level security;
alter table investor_deals enable row level security;
alter table investor_deal_items enable row level security;
revoke all on investor_profiles, investor_favorites, investor_deals, investor_deal_items from anon, authenticated;

create or replace function _is_investor(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from investor_profiles i join profiles p on p.id = i.user_id
                  where i.user_id = p_user and i.status = 'approved' and not coalesce(p.suspended, false)
                    and (p.role::text <> 'company' or _org_approved(p.id)))
$$;
revoke all on function _is_investor(uuid) from public, anon;
grant execute on function _is_investor(uuid) to authenticated;

create or replace function investor_apply(p jsonb) returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_old investor_profiles%rowtype; v_status text; v_role text;
  v_kind text := coalesce(nullif(p->>'kind', ''), 'individual'); v_org text := btrim(coalesce(p->>'organisation', ''));
  v_bio text := btrim(coalesce(p->>'bio', '')); v_types text[]; v_funding text[]; v_min bigint; v_max bigint;
begin
  perform _assert_active();
  select role::text into v_role from profiles where id = me;
  if v_role = 'company' then
    if not _org_approved(me) then raise exception 'Faites d''abord vérifier votre entreprise'; end if;
    v_kind := 'company';
  elsif v_role is distinct from 'client' then raise exception 'Le profil investisseur se demande depuis un compte personnel ou une entreprise vérifiée';
  elsif v_kind not in ('individual', 'fund', 'incubator', 'institution', 'association') then raise exception 'Type d''investisseur inconnu';
  end if;
  if v_kind <> 'individual' and char_length(v_org) < 2 then raise exception 'Indiquez le nom de votre structure'; end if;
  if char_length(v_bio) not between 30 and 1500 then raise exception 'Présentez-vous en 30 caractères au moins'; end if;
  select coalesce(array_agg(distinct x), '{}') into v_types from jsonb_array_elements_text(case when jsonb_typeof(p->'support_types') = 'array' then p->'support_types' else '[]'::jsonb end) x
   where x in ('funding', 'mentoring', 'technical', 'equipment', 'incubation', 'partnership', 'networking', 'expertise', 'market');
  if coalesce(array_length(v_types, 1), 0) = 0 then raise exception 'Choisissez au moins un type de soutien'; end if;
  select coalesce(array_agg(distinct x), '{}') into v_funding from jsonb_array_elements_text(case when jsonb_typeof(p->'funding_types') = 'array' then p->'funding_types' else '[]'::jsonb end) x
   where x in ('grant', 'loan', 'equity', 'sponsoring', 'prize');
  begin
    v_min := nullif(btrim(coalesce(p->>'ticket_min', '')), '')::bigint;
    v_max := nullif(btrim(coalesce(p->>'ticket_max', '')), '')::bigint;
  exception when others then raise exception 'Montants : des nombres entiers en francs CFA';
  end;
  if v_min < 0 or v_max < 0 or v_max < v_min then raise exception 'La fourchette de financement est incohérente'; end if;
  select * into v_old from investor_profiles where user_id = me for update;
  if v_old.status = 'suspended' then raise exception 'Ce profil est suspendu : contactez l''administration'; end if;
  -- un profil validé le reste tant que le type et la structure ne changent pas
  v_status := case when v_old.status = 'approved' and v_old.kind = v_kind and lower(v_old.organisation) = lower(v_org) then 'approved' else 'pending' end;
  insert into investor_profiles (user_id, status, kind, organisation, title, bio, support_types, sectors, criteria, domains, zones, funding_types, ticket_min, ticket_max, contact)
  values (me, v_status, v_kind, v_org, left(btrim(coalesce(p->>'title', '')), 80), v_bio, v_types, _lot2_list(p->'sectors'), left(btrim(coalesce(p->>'criteria', '')), 1500),
          _lot2_list(p->'domains'), _lot2_list(p->'zones'), v_funding, v_min, v_max, left(btrim(coalesce(p->>'contact', '')), 160))
  on conflict (user_id) do update set status = excluded.status, kind = excluded.kind, organisation = excluded.organisation, title = excluded.title, bio = excluded.bio,
    support_types = excluded.support_types, sectors = excluded.sectors, criteria = excluded.criteria,
    domains = excluded.domains, zones = excluded.zones, funding_types = excluded.funding_types, ticket_min = excluded.ticket_min,
    ticket_max = excluded.ticket_max, contact = excluded.contact,
    review_note = case when excluded.status = 'pending' then '' else investor_profiles.review_note end, updated_at = now();
  if v_status = 'pending' and v_old.status is distinct from 'pending' then
    insert into notifications (user_id, kind, title, body, data)
      select a.id, 'investor_review', 'Profil investisseur à valider', display_name(me) || ' demande la validation de son profil investisseur.', jsonb_build_object('user', me)
        from profiles a where a.role::text = 'admin' and a.id <> me and not coalesce(a.suspended, false);
  end if;
  return investor_me();
end $$;

create or replace function investor_me() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  return (select jsonb_build_object('status', i.status, 'kind', i.kind, 'organisation', i.organisation, 'title', i.title, 'bio', i.bio,
                    'support_types', to_jsonb(i.support_types), 'sectors', to_jsonb(i.sectors), 'criteria', i.criteria, 'review_note', i.review_note,
                    'domains', to_jsonb(i.domains), 'zones', to_jsonb(i.zones), 'funding_types', to_jsonb(i.funding_types),
                    'ticket_min', i.ticket_min, 'ticket_max', i.ticket_max, 'contact', i.contact)
            from investor_profiles i where i.user_id = auth.uid());
end $$;

create or replace function investor_review_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null or coalesce(current_role_name()::text, '') <> 'admin' then raise exception 'Action non autorisée'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('user_id', i.user_id, 'name', p.name, 'status', i.status, 'kind', i.kind, 'organisation', i.organisation,
                      'title', i.title, 'bio', i.bio, 'sectors', to_jsonb(i.sectors), 'criteria', i.criteria, 'updated_at', i.updated_at)
                    order by (i.status <> 'pending'), i.updated_at desc)
                     from investor_profiles i join profiles p on p.id = i.user_id where i.user_id <> auth.uid()), '[]'::jsonb);
end $$;

create or replace function investor_review(p_user uuid, p_decision text, p_note text default '') returns jsonb
language plpgsql security definer set search_path = public as $$
declare v_status text; v_note text := left(btrim(coalesce(p_note, '')), 500);
begin
  perform _assert_active();
  if coalesce(current_role_name()::text, '') <> 'admin' or p_user = auth.uid() then raise exception 'Demande introuvable'; end if;
  v_status := case p_decision when 'approve' then 'approved' when 'reject' then 'rejected' when 'suspend' then 'suspended' end;
  if v_status is null then raise exception 'Décision inconnue'; end if;
  if v_status <> 'approved' and char_length(v_note) < 5 then raise exception 'Indiquez le motif (5 caractères au moins)'; end if;
  update investor_profiles set status = v_status, review_note = v_note, reviewed_by = auth.uid(), reviewed_at = now(), updated_at = now() where user_id = p_user;
  if not found then raise exception 'Demande introuvable'; end if;
  perform notify_user(p_user, 'investor_status',
    case v_status when 'approved' then 'Profil investisseur validé' when 'rejected' then 'Profil investisseur refusé' else 'Profil investisseur suspendu' end,
    case v_status when 'approved' then 'Vous pouvez découvrir les projets publiés.' else v_note end, jsonb_build_object('status', v_status));
  return jsonb_build_object('status', v_status);
end $$;

create or replace function investor_public(p_user uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare i investor_profiles%rowtype; v_own boolean := coalesce(p_user = auth.uid(), false);
begin
  select * into i from investor_profiles where user_id = p_user;
  if not found or not (_is_investor(p_user) or v_own) then return null; end if;
  return jsonb_build_object('status', i.status, 'verified', i.status = 'approved', 'kind', i.kind, 'organisation', i.organisation, 'title', i.title, 'bio', i.bio,
    'support_types', to_jsonb(i.support_types), 'sectors', to_jsonb(i.sectors), 'criteria', i.criteria,
    'domains', to_jsonb(i.domains), 'zones', to_jsonb(i.zones), 'funding_types', to_jsonb(i.funding_types), 'ticket_min', i.ticket_min, 'ticket_max', i.ticket_max,
    'contact', case when auth.uid() is null then '' else i.contact end,
    'portfolio', coalesce((select jsonb_agg(jsonb_build_object('project', p.id, 'title', p.title, 'owner', display_name(p.owner_id),
                     'support', coalesce((select jsonb_agg(distinct t.support_type) from investor_deal_items t where t.deal_id = d.id and t.kind = 'support' and t.state = 'accepted'), '[]'::jsonb))
                   order by d.updated_at desc)
                   from investor_deals d join projects p on p.id = d.project_id
                  where d.investor_id = p_user and d.status = 'supported' and d.public and p.status = 'approved' and p.visibility = 'public'), '[]'::jsonb));
end $$;

-- Pourquoi un projet correspond : chaque raison cite le critère déclaré qui est retrouvé dans le projet.
create or replace function _investor_reasons(p_sectors text[], p_zones text[], p_domain text, p_department text, p_city text) returns text[]
language sql immutable set search_path = public as $$
  select array(select distinct 'Secteur : ' || s from unnest(p_sectors) s
                where btrim(s) <> '' and (strpos(lower(coalesce(p_domain, '')), lower(s)) > 0 or strpos(lower(coalesce(p_department, '')), lower(s)) > 0))
      || array(select distinct 'Zone : ' || z from unnest(p_zones) z where btrim(z) <> '' and strpos(lower(coalesce(p_city, '')), lower(z)) > 0)
$$;
revoke all on function _investor_reasons(text[], text[], text, text, text) from public, anon, authenticated;

-- Découverte : projets approuvés et publics seulement ; ceux qui correspondent aux critères remontent en tête.
create or replace function investor_projects(p_query text default '', p_favorites boolean default false) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); v_sectors text[]; v_zones text[]; v_q text := lower(btrim(coalesce(p_query, '')));
begin
  if me is null or not _is_investor(me) then raise exception 'Réservé aux investisseurs validés'; end if;
  select sectors || domains, zones into v_sectors, v_zones from investor_profiles where user_id = me;
  return coalesce((select jsonb_agg(x.j) from (
    select jsonb_build_object('id', p.id, 'kind', p.kind, 'title', p.title, 'summary', left(coalesce(p.summary, ''), 300), 'department', p.department,
             'domain', coalesce(p.details->>'domain', ''), 'progress', coalesce(p.details->>'progress', ''), 'owner_id', p.owner_id, 'owner', display_name(p.owner_id),
             'match', m.hit, 'reasons', to_jsonb(_investor_reasons(v_sectors, v_zones, p.details->>'domain', p.department, o.city)),
             'favorite', f.project_id is not null, 'deal', d.id) j
      from projects p
      join profiles o on o.id = p.owner_id
      cross join lateral (select cardinality(_investor_reasons(v_sectors, v_zones, p.details->>'domain', p.department, o.city)) > 0 as hit) m
      left join investor_favorites f on f.project_id = p.id and f.investor_id = me
      left join investor_deals d on d.project_id = p.id and d.investor_id = me
     where p.status = 'approved' and p.visibility = 'public' and p.owner_id <> me
       and _h132_author_visible(p.owner_id, true) and not _h131_blocked(me, p.owner_id)
       and (not coalesce(p_favorites, false) or f.project_id is not null)
       and (v_q = '' or lower(p.title || ' ' || coalesce(p.summary, '') || ' ' || coalesce(p.details->>'domain', '') || ' ' || coalesce(p.department, '')) like '%' || v_q || '%')
     order by m.hit desc, p.updated_at desc limit 100) x), '[]'::jsonb);
end $$;

create or replace function investor_favorite(p_project uuid, p_on boolean) returns boolean
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  perform _assert_active();
  if not _is_investor(me) then raise exception 'Réservé aux investisseurs validés'; end if;
  if not coalesce(p_on, false) then
    delete from investor_favorites where investor_id = me and project_id = p_project;
    return false;
  end if;
  if not exists (select 1 from projects where id = p_project and status = 'approved' and visibility = 'public') then raise exception 'Projet introuvable'; end if;
  insert into investor_favorites (investor_id, project_id) values (me, p_project) on conflict do nothing;
  return true;
end $$;

-- Un suivi, vu par l'une de ses deux parties seulement. Verrouille la ligne.
create or replace function _deal_of(p_deal uuid) returns investor_deals
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype;
begin
  perform _assert_active();
  select * into d from investor_deals where id = p_deal and auth.uid() in (investor_id, owner_id) for update;
  if not found then raise exception 'Suivi introuvable'; end if;
  if _h131_blocked(d.investor_id, d.owner_id) then raise exception 'Les échanges avec cette personne sont bloqués'; end if;
  return d;
end $$;
revoke all on function _deal_of(uuid) from public, anon, authenticated;

create or replace function _deal_notify(p_deal uuid, p_title text, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype;
begin
  select * into d from investor_deals where id = p_deal;
  perform notify_user(case when auth.uid() = d.investor_id then d.owner_id else d.investor_id end, 'investor_deal', p_title, left(p_body, 300),
                      jsonb_build_object('deal', d.id, 'project_id', d.project_id));
end $$;
revoke all on function _deal_notify(uuid, text, text) from public, anon, authenticated;

create or replace function deal_open(p_project uuid, p_message text) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); p projects%rowtype; v_id uuid; v_msg text := btrim(coalesce(p_message, ''));
begin
  perform _assert_active();
  if not _is_investor(me) then raise exception 'Réservé aux investisseurs validés'; end if;
  if char_length(v_msg) not between 10 and 1500 then raise exception 'Écrivez votre demande en 10 caractères au moins'; end if;
  select * into p from projects where id = p_project and status = 'approved' and visibility = 'public';
  if not found or p.owner_id = me then raise exception 'Projet introuvable'; end if;
  if _h131_blocked(me, p.owner_id) then raise exception 'Les échanges avec cette personne sont bloqués'; end if;
  if exists (select 1 from investor_deals where investor_id = me and project_id = p_project and status <> 'closed') then raise exception 'Vous suivez déjà ce projet : continuez dans « Mes suivis »'; end if;
  if (select count(*) from investor_deals where investor_id = me and created_at > now() - interval '1 day') >= 10 then raise exception 'Dix nouveaux projets contactés par jour au plus'; end if;
  insert into investor_deals (investor_id, project_id, owner_id) values (me, p_project, p.owner_id)
    on conflict (investor_id, project_id) do update set status = 'open', public = false, opened_by = 'investor', docs_granted = false, updated_at = now()
    returning id into v_id;
  insert into investor_deal_items (deal_id, author_id, kind, body) values (v_id, me, 'message', v_msg);
  perform _deal_notify(v_id, 'Un investisseur s’intéresse à votre projet', '« ' || p.title || ' » : ' || v_msg);
  return v_id;
end $$;

create or replace function deal_message(p_deal uuid, p_body text) returns void
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype := _deal_of(p_deal); v text := btrim(coalesce(p_body, ''));
begin
  if d.status = 'closed' then raise exception 'Ce suivi est clos'; end if;
  if char_length(v) not between 2 and 1500 then raise exception 'Message : 2 à 1500 caractères'; end if;
  if (select count(*) from investor_deal_items where deal_id = d.id and author_id = auth.uid() and created_at > now() - interval '1 day') >= 40 then raise exception 'Trop de messages aujourd''hui'; end if;
  insert into investor_deal_items (deal_id, author_id, kind, body) values (d.id, auth.uid(), 'message', v);
  update investor_deals set updated_at = now() where id = d.id;
  perform _deal_notify(d.id, 'Nouveau message sur un suivi de projet', v);
end $$;

create or replace function deal_meeting(p_deal uuid, p_at timestamptz, p_place text, p_note text default '') returns void
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype := _deal_of(p_deal); v_place text := btrim(coalesce(p_place, ''));
begin
  if d.status = 'closed' then raise exception 'Ce suivi est clos'; end if;
  if p_at is null or p_at <= now() then raise exception 'La date du rendez-vous doit être dans le futur'; end if;
  if char_length(v_place) not between 3 and 160 then raise exception 'Indiquez le lieu ou le lien du rendez-vous'; end if;
  if exists (select 1 from investor_deal_items where deal_id = d.id and kind = 'meeting' and state = 'proposed') then raise exception 'Un rendez-vous attend déjà une réponse'; end if;
  insert into investor_deal_items (deal_id, author_id, kind, body, at_time, place, state) values (d.id, auth.uid(), 'meeting', left(btrim(coalesce(p_note, '')), 500), p_at, v_place, 'proposed');
  update investor_deals set updated_at = now() where id = d.id;
  perform _deal_notify(d.id, 'Rendez-vous proposé', to_char(p_at at time zone 'Africa/Douala', 'DD/MM/YYYY "à" HH24"h"MI') || ' · ' || v_place);
end $$;

-- Engagement : proposé par l'investisseur, accepté ou refusé par le porteur. C'est une intention écrite, jamais un paiement.
create or replace function deal_support(p_deal uuid, p_type text, p_terms text) returns void
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype := _deal_of(p_deal); v text := btrim(coalesce(p_terms, ''));
begin
  if auth.uid() <> d.investor_id or not _is_investor(auth.uid()) then raise exception 'Seul l''investisseur propose un engagement'; end if;
  if d.status = 'closed' then raise exception 'Ce suivi est clos'; end if;
  if p_type is null or p_type not in ('funding', 'mentoring', 'technical', 'equipment', 'incubation', 'partnership', 'networking', 'expertise', 'market') then raise exception 'Type de soutien inconnu'; end if;
  if char_length(v) not between 20 and 1500 then raise exception 'Décrivez l''engagement en 20 caractères au moins'; end if;
  if exists (select 1 from investor_deal_items where deal_id = d.id and kind = 'support' and state = 'proposed') then raise exception 'Un engagement attend déjà une réponse'; end if;
  insert into investor_deal_items (deal_id, author_id, kind, body, support_type, state) values (d.id, auth.uid(), 'support', v, p_type, 'proposed');
  update investor_deals set updated_at = now() where id = d.id;
  perform _deal_notify(d.id, 'Proposition de soutien à examiner', v);
end $$;

-- Réponse à un rendez-vous (par l'autre partie) ou à un engagement (par le porteur). L'auteur peut seulement retirer sa proposition.
create or replace function deal_answer(p_item bigint, p_accept boolean, p_note text default '', p_public boolean default false) returns text
language plpgsql security definer set search_path = public as $$
declare t investor_deal_items%rowtype; d investor_deals%rowtype; v_state text;
begin
  select * into t from investor_deal_items where id = p_item;
  if not found then raise exception 'Proposition introuvable'; end if;
  d := _deal_of(t.deal_id);
  select * into t from investor_deal_items where id = p_item for update;
  if t.state <> 'proposed' then raise exception 'Cette proposition a déjà reçu une réponse'; end if;
  if d.status = 'closed' then raise exception 'Ce suivi est clos'; end if;
  if t.author_id = auth.uid() then
    if p_accept then raise exception 'L''autre personne doit répondre'; end if;
    v_state := 'cancelled';
  else
    v_state := case when p_accept then 'accepted' else 'refused' end;
  end if;
  update investor_deal_items set state = v_state, answer = left(btrim(coalesce(p_note, '')), 500) where id = t.id;
  if t.kind = 'support' and v_state = 'accepted' then
    update investor_deals set status = 'supported', public = coalesce(p_public, false), updated_at = now() where id = d.id;
  else
    update investor_deals set updated_at = now() where id = d.id;
  end if;
  perform _deal_notify(d.id,
    case when t.kind = 'meeting' then 'Rendez-vous ' else 'Soutien ' end || case v_state when 'accepted' then 'accepté' when 'refused' then 'refusé' else 'retiré' end,
    coalesce(nullif(btrim(coalesce(p_note, '')), ''), 'Ouvrez le suivi pour le détail.'));
  return v_state;
end $$;

create or replace function deal_close(p_deal uuid, p_reason text default '') returns void
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype := _deal_of(p_deal); v text := left(btrim(coalesce(p_reason, '')), 500);
begin
  if d.status = 'closed' then raise exception 'Ce suivi est déjà clos'; end if;
  if char_length(v) < 3 then raise exception 'Indiquez le motif'; end if;
  update investor_deal_items set state = 'cancelled' where deal_id = d.id and (state = 'proposed' or (kind = 'meeting' and state = 'accepted' and at_time > now()));
  insert into investor_deal_items (deal_id, author_id, kind, body) values (d.id, auth.uid(), 'closure', v);
  update investor_deals set status = 'closed', public = false, docs_granted = false, updated_at = now() where id = d.id;
  perform _deal_notify(d.id, 'Suivi de projet clos', v);
end $$;

create or replace function deal_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'status', d.status, 'public', d.public, 'as_investor', d.investor_id = me,
      'project', d.project_id, 'title', p.title, 'other_id', case when d.investor_id = me then d.owner_id else d.investor_id end,
      'other', display_name(case when d.investor_id = me then d.owner_id else d.investor_id end), 'updated_at', d.updated_at,
      'waiting', exists (select 1 from investor_deal_items t where t.deal_id = d.id and t.state = 'proposed' and t.author_id <> me))
      order by d.updated_at desc)
    from investor_deals d join projects p on p.id = d.project_id where me in (d.investor_id, d.owner_id)), '[]'::jsonb);
end $$;

create or replace function deal_get(p_deal uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid(); d investor_deals%rowtype;
begin
  select * into d from investor_deals where id = p_deal and me in (investor_id, owner_id);
  if not found then raise exception 'Suivi introuvable'; end if;
  return jsonb_build_object('id', d.id, 'status', d.status, 'public', d.public, 'as_investor', d.investor_id = me, 'project', d.project_id,
    'opened_by', d.opened_by, 'docs_granted', d.docs_granted,
    'title', (select title from projects where id = d.project_id), 'other_id', case when d.investor_id = me then d.owner_id else d.investor_id end,
    'other', display_name(case when d.investor_id = me then d.owner_id else d.investor_id end),
    'items', coalesce((select jsonb_agg(jsonb_build_object('id', t.id, 'mine', t.author_id = me, 'kind', t.kind, 'body', t.body, 'at', t.at_time, 'place', t.place,
                          'support_type', t.support_type, 'state', t.state, 'answer', t.answer, 'created_at', t.created_at) order by t.id)
                        from investor_deal_items t where t.deal_id = d.id), '[]'::jsonb));
end $$;

revoke all on function investor_apply(jsonb), investor_me(), investor_review_list(), investor_review(uuid, text, text), investor_projects(text, boolean),
  investor_favorite(uuid, boolean), deal_open(uuid, text), deal_message(uuid, text), deal_meeting(uuid, timestamptz, text, text), deal_support(uuid, text, text),
  deal_answer(bigint, boolean, text, boolean), deal_close(uuid, text), deal_list(), deal_get(uuid) from public, anon;
grant execute on function investor_apply(jsonb), investor_me(), investor_review_list(), investor_review(uuid, text, text), investor_projects(text, boolean),
  investor_favorite(uuid, boolean), deal_open(uuid, text), deal_message(uuid, text), deal_meeting(uuid, timestamptz, text, text), deal_support(uuid, text, text),
  deal_answer(bigint, boolean, text, boolean), deal_close(uuid, text), deal_list(), deal_get(uuid) to authenticated;
revoke all on function investor_public(uuid) from public;
grant execute on function investor_public(uuid) to anon, authenticated;

-- Page publique unique : rôle 'investor'. Modification sur place de la définition EN VIGUEUR (échec si le motif a disparu).
create or replace function _lot4_patch_fn(p_name text, p_old text, p_new text) returns void
language plpgsql set search_path = public as $patch$
declare r record; v_def text; pos integer; n integer := 0;
begin
  for r in select p.oid from pg_proc p where p.pronamespace = 'public'::regnamespace and p.prokind = 'f' and p.proname = p_name loop
    v_def := pg_get_functiondef(r.oid);
    if position(p_new in v_def) > 0 then n := n + 1; continue; end if;
    pos := position(p_old in v_def);
    if pos = 0 then raise exception 'lot4 : motif introuvable dans %', p_name; end if;
    execute overlay(v_def placing p_new from pos for char_length(p_old));
    n := n + 1;
  end loop;
  if n = 0 then raise exception 'lot4 : fonction introuvable : %', p_name; end if;
end $patch$;
revoke all on function _lot4_patch_fn(text, text, text) from public, anon, authenticated;
select _lot4_patch_fn('public_profile', $m$'role', case when _is_teacher(p.id) then 'teacher'$m$, $m$'role', case when _is_investor(p.id) and p.role::text <> 'company' then 'investor' when _is_teacher(p.id) then 'teacher'$m$);
select _lot4_patch_fn('public_profile', $m$or _is_teacher(p.id) or$m$, $m$or _is_investor(p.id) or _is_teacher(p.id) or$m$);
drop function _lot4_patch_fn(text, text, text);

-- Index des clés étrangères (suppression d'un compte ou d'un projet sans parcours complet).
create index if not exists investor_deal_items_author_id_idx on investor_deal_items (author_id);
create index if not exists investor_deals_project_id_idx on investor_deals (project_id);
create index if not exists investor_favorites_project_id_idx on investor_favorites (project_id);
create index if not exists investor_profiles_reviewed_by_idx on investor_profiles (reviewed_by);

-- Le porteur propose son projet publié à un investisseur validé (« opportunités reçues »).
create or replace function pitchable_projects(p_investor uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null or p_investor = me or not _is_investor(p_investor) or _h131_blocked(me, p_investor) then return '[]'::jsonb; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', p.id, 'title', p.title) order by p.updated_at desc) from projects p
                    where p.owner_id = me and p.status = 'approved' and p.visibility = 'public'
                      and not exists (select 1 from investor_deals d where d.investor_id = p_investor and d.project_id = p.id and d.status <> 'closed')), '[]'::jsonb);
end $$;

create or replace function deal_pitch(p_investor uuid, p_project uuid, p_message text) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_title text; v_id uuid; v_msg text := btrim(coalesce(p_message, ''));
begin
  perform _assert_active();
  if p_investor = me or not _is_investor(p_investor) then raise exception 'Investisseur introuvable'; end if;
  if _h131_blocked(me, p_investor) then raise exception 'Les échanges avec cette personne sont bloqués'; end if;
  if char_length(v_msg) not between 10 and 1500 then raise exception 'Présentez votre demande en 10 caractères au moins'; end if;
  select title into v_title from projects where id = p_project and owner_id = me and status = 'approved' and visibility = 'public';
  if not found then raise exception 'Seul un projet à vous, validé et public, peut être proposé'; end if;
  if exists (select 1 from investor_deals where investor_id = p_investor and project_id = p_project and status <> 'closed') then raise exception 'Un suivi est déjà ouvert pour ce projet'; end if;
  if (select count(*) from investor_deals where owner_id = me and opened_by = 'owner' and updated_at > now() - interval '1 day') >= 5 then raise exception 'Cinq propositions par jour au plus'; end if;
  insert into investor_deals (investor_id, project_id, owner_id, opened_by) values (p_investor, p_project, me, 'owner')
    on conflict (investor_id, project_id) do update set status = 'open', public = false, opened_by = 'owner', docs_granted = false, updated_at = now()
    returning id into v_id;
  insert into investor_deal_items (deal_id, author_id, kind, body) values (v_id, me, 'message', v_msg);
  perform _deal_notify(v_id, 'Un projet vous est proposé', '« ' || v_title || ' » : ' || v_msg);
  return v_id;
end $$;

-- Documents confidentiels d'un projet : déposés par le porteur, ouverts investisseur par investisseur, refermés à la clôture.
create table if not exists project_confidential_docs (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references projects(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  path text not null unique,
  name text not null check (char_length(name) between 1 and 160),
  created_at timestamptz not null default now()
);
create index if not exists project_confidential_docs_project_id_idx on project_confidential_docs (project_id);
create index if not exists project_confidential_docs_owner_id_idx on project_confidential_docs (owner_id);
alter table project_confidential_docs enable row level security;
revoke all on project_confidential_docs from anon, authenticated;

create or replace function _confidential_access(p_project uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (
    exists (select 1 from projects where id = p_project and owner_id = auth.uid())
    or (_is_investor(auth.uid()) and exists (select 1 from investor_deals d where d.project_id = p_project and d.investor_id = auth.uid()
          and d.docs_granted and d.status <> 'closed' and not _h131_blocked(d.investor_id, d.owner_id))))
$$;
create or replace function _confidential_can_read(p_path text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from project_confidential_docs c where c.path = p_path and _confidential_access(c.project_id))
$$;
revoke all on function _confidential_access(uuid), _confidential_can_read(text) from public, anon;
grant execute on function _confidential_access(uuid), _confidential_can_read(text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('project-confidential', 'project-confidential', false, 10485760, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf',
  'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet', 'text/plain'])
on conflict (id) do nothing;
drop policy if exists "dossier confidentiel : lecture" on storage.objects;
create policy "dossier confidentiel : lecture" on storage.objects for select to authenticated
  using (bucket_id = 'project-confidential' and ((storage.foldername(name))[1] = auth.uid()::text or _confidential_can_read(name)));
drop policy if exists "dossier confidentiel : depot" on storage.objects;
create policy "dossier confidentiel : depot" on storage.objects for insert to authenticated
  with check (bucket_id = 'project-confidential' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists "dossier confidentiel : retrait" on storage.objects;
create policy "dossier confidentiel : retrait" on storage.objects for delete to authenticated
  using (bucket_id = 'project-confidential' and (storage.foldername(name))[1] = auth.uid()::text);

create or replace function confidential_add(p_project uuid, p_path text, p_name text) returns uuid
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid(); v_id uuid; v_name text := left(btrim(coalesce(p_name, '')), 160);
begin
  perform _assert_active();
  if not exists (select 1 from projects where id = p_project and owner_id = me) then raise exception 'Projet introuvable'; end if;
  if p_path is null or split_part(p_path, '/', 1) <> me::text or p_path like '%..%' or char_length(p_path) > 300
     or not exists (select 1 from storage.objects o where o.bucket_id = 'project-confidential' and o.name = p_path) then
    raise exception 'Document introuvable';
  end if;
  if (select count(*) from project_confidential_docs where project_id = p_project) >= 15 then raise exception 'Quinze documents au plus par projet'; end if;
  insert into project_confidential_docs (project_id, owner_id, path, name) values (p_project, me, p_path, coalesce(nullif(v_name, ''), 'Document')) returning id into v_id;
  return v_id;
end $$;

create or replace function confidential_remove(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare v_path text;
begin
  perform _assert_active();
  delete from project_confidential_docs where id = p_id and owner_id = auth.uid() returning path into v_path;
  if v_path is null then raise exception 'Document introuvable'; end if;
  return v_path;
end $$;

create or replace function confidential_list(p_project uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_own boolean;
begin
  if not _confidential_access(p_project) then raise exception 'Documents non accessibles'; end if;
  v_own := exists (select 1 from projects where id = p_project and owner_id = auth.uid());
  return jsonb_build_object('owner', v_own, 'title', (select title from projects where id = p_project),
    'documents', coalesce((select jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name, 'path', c.path, 'created_at', c.created_at) order by c.created_at)
                             from project_confidential_docs c where c.project_id = p_project), '[]'::jsonb));
end $$;

create or replace function deal_documents_access(p_deal uuid, p_on boolean) returns boolean
language plpgsql security definer set search_path = public as $$
declare d investor_deals%rowtype := _deal_of(p_deal); v_on boolean := coalesce(p_on, false);
begin
  if auth.uid() <> d.owner_id then raise exception 'Seul le porteur du projet ouvre ses documents'; end if;
  if d.status = 'closed' then raise exception 'Ce suivi est clos'; end if;
  update investor_deals set docs_granted = v_on, updated_at = now() where id = d.id;
  perform _deal_notify(d.id, case when v_on then 'Documents confidentiels ouverts' else 'Accès aux documents retiré' end,
    case when v_on then 'Vous pouvez consulter les documents du projet depuis le suivi.' else 'Le porteur a refermé ses documents.' end);
  return v_on;
end $$;

-- Tableau de bord de l'investisseur : uniquement des faits enregistrés (aucune somme).
create or replace function investor_dashboard() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null or not _is_investor(me) then raise exception 'Réservé aux investisseurs validés'; end if;
  return jsonb_build_object(
    'matching', (select count(*) from jsonb_array_elements(investor_projects('', false)) x where (x->>'match')::boolean),
    'favorites', (select count(*) from investor_favorites where investor_id = me),
    'received', (select count(*) from investor_deals d where d.investor_id = me and d.opened_by = 'owner' and d.status = 'open'
                    and not exists (select 1 from investor_deal_items t where t.deal_id = d.id and t.author_id = me
                          and t.id > coalesce((select max(c.id) from investor_deal_items c where c.deal_id = d.id and c.kind = 'closure'), 0))),
    'interests', (select count(*) from investor_deals where investor_id = me and status = 'open'),
    'portfolio', (select count(*) from investor_deals where investor_id = me and status = 'supported'),
    'waiting', (select count(distinct d.id) from investor_deals d join investor_deal_items t on t.deal_id = d.id
                 where d.investor_id = me and d.status <> 'closed' and t.state = 'proposed' and t.author_id <> me),
    'meetings', coalesce((select jsonb_agg(jsonb_build_object('deal', d.id, 'title', p.title, 'other', display_name(d.owner_id), 'at', t.at_time, 'place', t.place, 'state', t.state) order by t.at_time)
                    from investor_deals d join investor_deal_items t on t.deal_id = d.id join projects p on p.id = d.project_id
                   where d.investor_id = me and d.status <> 'closed' and t.kind = 'meeting' and t.state in ('proposed', 'accepted') and t.at_time > now()), '[]'::jsonb),
    'engagements', coalesce((select jsonb_agg(jsonb_build_object('deal', d.id, 'title', p.title, 'other', display_name(d.owner_id), 'support_type', t.support_type, 'state', t.state, 'at', t.created_at) order by t.id desc)
                    from investor_deals d join investor_deal_items t on t.deal_id = d.id join projects p on p.id = d.project_id
                   where d.investor_id = me and t.kind = 'support' and t.state in ('proposed', 'accepted')), '[]'::jsonb));
end $$;

revoke all on function pitchable_projects(uuid), deal_pitch(uuid, uuid, text), confidential_add(uuid, text, text), confidential_remove(uuid), confidential_list(uuid),
  deal_documents_access(uuid, boolean), investor_dashboard() from public, anon;
grant execute on function pitchable_projects(uuid), deal_pitch(uuid, uuid, text), confidential_add(uuid, text, text), confidential_remove(uuid), confidential_list(uuid),
  deal_documents_access(uuid, boolean), investor_dashboard() to authenticated;
