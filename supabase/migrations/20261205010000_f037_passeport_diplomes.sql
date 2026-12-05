-- F-037 · Passeport numérique : diplômes, attestations, certifications et qualifications déposés par la personne, contrôlés par l'administrateur Boutik-École.
-- Circuit : la personne obtient son diplôme puis le fait authentifier elle-même auprès de l'organisme compétent ; elle dépose le scan du diplôme et la preuve d'authentification ;
-- l'administrateur compare et décide (accepter, refuser avec motif, demander un complément, mettre en attente). RIEN n'est validé automatiquement.
-- Une validation Boutik-École n'est ni une délivrance ni une authentification officielle du diplôme.
-- Confidentialité : scans dans un compartiment privé ; aucune table n'est lisible directement (tout passe par des fonctions) ; la preuve est une empreinte SHA-256 d'un contenu
-- salé (le sel reste privé) ; seule la racine d'un arbre de Merkle est destinée à l'ancrage public (migration 20261205010100).
-- Additive et rejouable. Retour arrière : supprimer les fonctions diploma_* / _diploma_*, les tables diploma_dossiers, diploma_documents, diploma_events, diploma_proofs,
-- le déclencheur profiles_diplomas_on_anonymize et les politiques « diplômes : … » sur storage.objects (le compartiment diplomas-private se vide d'abord).

create extension if not exists pgcrypto;

-- ============================================================ 1. tables (aucun droit direct)
create table if not exists diploma_dossiers (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references profiles(id) on delete cascade,
  kind text not null default 'diploma' check (kind in ('diploma', 'student_card', 'attestation', 'certification', 'qualification')),
  title text not null check (char_length(title) between 3 and 160),
  field text not null default '' check (char_length(field) <= 120), -- filière
  level text not null default '' check (char_length(level) <= 40),
  specialty text not null default '' check (char_length(specialty) <= 120),
  establishment text not null default '' check (char_length(establishment) <= 160),
  academic_year text not null default '' check (char_length(academic_year) <= 20),
  -- déclaration de la personne titulaire : une authentification officielle n'est jamais obligatoire pour déposer
  authentication_status text not null default 'not_authenticated' check (authentication_status in ('authenticated', 'pending', 'not_authenticated')),
  holder_name text not null default '' check (char_length(holder_name) <= 120),
  awarding_body text not null default '' check (char_length(awarding_body) <= 160),
  award_date date,
  diploma_number text not null default '' check (char_length(diploma_number) <= 80),
  authenticating_body text not null default '' check (char_length(authenticating_body) <= 160),
  authentication_reference text not null default '' check (char_length(authentication_reference) <= 80),
  authentication_date date,
  student_note text not null default '' check (char_length(student_note) <= 500),
  status text not null default 'draft' check (status in ('draft', 'submitted', 'in_review', 'needs_info', 'on_hold', 'verified', 'rejected', 'revoked')),
  decision_reason text,
  submitted_at timestamptz,
  reviewed_by uuid,
  reviewed_at timestamptz,
  verified_at timestamptz,
  revoked_at timestamptz,
  public_ref text unique check (public_ref is null or public_ref ~ '^[0-9a-f]{32}$'),
  share_enabled boolean not null default false,
  share_fields text[] not null default '{}' check (share_fields <@ array['name', 'title', 'field', 'awarding_body', 'award_date', 'authentication']),
  contest_status text check (contest_status is null or contest_status in ('open', 'accepted', 'dismissed')),
  contest_message text,
  contest_response text,
  contest_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists diploma_dossiers_owner_idx on diploma_dossiers (owner_id, created_at desc);
create index if not exists diploma_dossiers_status_idx on diploma_dossiers (status, submitted_at);

create table if not exists diploma_documents (
  id uuid primary key default gen_random_uuid(),
  dossier_id uuid not null references diploma_dossiers(id) on delete cascade,
  owner_id uuid not null references profiles(id) on delete cascade,
  role text not null check (role in ('diploma', 'authentication', 'complement')),
  path text not null unique check (char_length(path) between 10 and 400),
  file_name text not null check (char_length(file_name) between 1 and 160),
  mime text not null check (mime in ('application/pdf', 'image/jpeg', 'image/png', 'image/webp')),
  size_bytes bigint not null check (size_bytes between 1 and 15728640),
  sha256 text not null check (sha256 ~ '^[0-9a-f]{64}$'),
  added_at timestamptz not null default now(),
  removed_at timestamptz
);
create index if not exists diploma_documents_dossier_idx on diploma_documents (dossier_id);
create index if not exists diploma_documents_sha_idx on diploma_documents (sha256);
create index if not exists diploma_documents_owner_idx on diploma_documents (owner_id);
create unique index if not exists diploma_documents_one_main_idx on diploma_documents (dossier_id, role) where removed_at is null and role <> 'complement';

-- Historique en ajout seul, chaîné par empreintes : toute réécriture d'une ligne passée devient détectable.
create table if not exists diploma_events (
  id bigint generated always as identity primary key,
  dossier_id uuid not null references diploma_dossiers(id) on delete cascade,
  at timestamptz not null default clock_timestamp(),
  actor uuid,
  actor_role text not null check (actor_role in ('owner', 'admin', 'system')),
  action text not null check (char_length(action) <= 40),
  note text not null default '' check (char_length(note) <= 1000),
  internal boolean not null default false,
  checks jsonb,
  prev_hash text not null default '',
  event_hash text not null default ''
);
create index if not exists diploma_events_dossier_idx on diploma_events (dossier_id, id);

create table if not exists diploma_proofs (
  id uuid primary key default gen_random_uuid(),
  dossier_id uuid not null references diploma_dossiers(id) on delete cascade,
  salt text not null check (salt ~ '^[0-9a-f]{64}$'),
  content_hash text not null unique check (content_hash ~ '^[0-9a-f]{64}$'),
  signature text,
  signature_key_id text,
  verified_at timestamptz not null,
  created_at timestamptz not null default now(),
  invalidated_at timestamptz,
  invalidated_reason text
);
create index if not exists diploma_proofs_dossier_idx on diploma_proofs (dossier_id, created_at desc);
create unique index if not exists diploma_proofs_active_idx on diploma_proofs (dossier_id) where invalidated_at is null;

alter table diploma_dossiers enable row level security;
alter table diploma_documents enable row level security;
alter table diploma_events enable row level security;
alter table diploma_proofs enable row level security;
revoke all on diploma_dossiers, diploma_documents, diploma_events, diploma_proofs from public, anon, authenticated;

-- ============================================================ 2. historique : chaînage et interdiction de réécriture
create or replace function _diploma_event_hash(p_prev text, p_dossier uuid, p_at timestamptz, p_actor uuid, p_role text, p_action text, p_note text) returns text
language sql immutable set search_path = public, extensions as $$
  select encode(digest(convert_to(coalesce(p_prev, '') || '|' || p_dossier::text || '|' || to_char(p_at at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS.US') || '|'
    || coalesce(p_actor::text, '') || '|' || p_role || '|' || p_action || '|' || coalesce(p_note, ''), 'UTF8'), 'sha256'), 'hex')
$$;

create or replace function _diploma_events_seal() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if tg_op = 'INSERT' then
    new.prev_hash := coalesce((select event_hash from diploma_events where dossier_id = new.dossier_id order by id desc limit 1), '');
    new.event_hash := _diploma_event_hash(new.prev_hash, new.dossier_id, new.at, new.actor, new.actor_role, new.action, new.note);
    return new;
  end if;
  if current_setting('app.diploma_purge', true) = 'on' then return case when tg_op = 'DELETE' then old else new end; end if;
  raise exception 'L''historique d''un dossier ne se modifie pas';
end $$;
drop trigger if exists diploma_events_seal on diploma_events;
create trigger diploma_events_seal before insert or update or delete on diploma_events for each row execute function _diploma_events_seal();

create or replace function _diploma_chain_ok(p_dossier uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare e diploma_events%rowtype; v_prev text := '';
begin
  for e in select * from diploma_events where dossier_id = p_dossier order by id loop
    if e.prev_hash <> v_prev or e.event_hash <> _diploma_event_hash(v_prev, e.dossier_id, e.at, e.actor, e.actor_role, e.action, e.note) then return false; end if;
    v_prev := e.event_hash;
  end loop;
  return true;
end $$;

create or replace function _diploma_log(p_dossier uuid, p_role text, p_action text, p_note text default '', p_internal boolean default false, p_checks jsonb default null) returns void
language sql security definer set search_path = public as $$
  insert into diploma_events (dossier_id, actor, actor_role, action, note, internal, checks)
  values (p_dossier, auth.uid(), p_role, p_action, left(coalesce(p_note, ''), 1000), p_internal, p_checks)
$$;

-- ============================================================ 3. gardes
create or replace function _diploma_me() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if exists (select 1 from profiles where id = auth.uid() and coalesce(suspended, false)) or coalesce(current_role_name()::text, '') = '' then raise exception 'Compte indisponible'; end if;
  return auth.uid();
end $$;

create or replace function _diploma_admin() returns uuid
language plpgsql stable security definer set search_path = public as $$
begin
  if auth.uid() is null or coalesce(current_role_name()::text, '') <> 'admin' then raise exception 'Réservé à l''administrateur Boutik-École'; end if;
  perform _require_staff_aal2();
  return auth.uid();
end $$;

-- Dossier du demandeur, verrouillé ; « modifiable » = brouillon ou complément demandé.
create or replace function _diploma_own(p_id uuid, p_editable boolean) returns diploma_dossiers
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v_me uuid := _diploma_me();
begin
  select * into d from diploma_dossiers where id = p_id and owner_id = v_me for update;
  if not found then raise exception 'Dossier introuvable'; end if;
  if p_editable and d.status not in ('draft', 'needs_info') then raise exception 'Ce dossier n''est plus modifiable'; end if;
  return d;
end $$;

-- ============================================================ 4. preuve : contenu canonique salé, empreinte, signature serveur
create or replace function _diploma_manifest(p_dossier uuid, p_salt text, p_verified timestamptz) returns text
language sql stable security definer set search_path = public as $$
  select 'BE-DIP/1|' || d.public_ref || '|' || p_salt || '|'
    || coalesce((select sha256 from diploma_documents x where x.dossier_id = d.id and x.role = 'diploma' and x.removed_at is null), '') || '|'
    || coalesce((select sha256 from diploma_documents x where x.dossier_id = d.id and x.role = 'authentication' and x.removed_at is null), '') || '|'
    || d.kind || '|' || _trust_esc(d.title) || '|' || _trust_esc(d.field) || '|' || _trust_esc(d.holder_name) || '|' || _trust_esc(d.awarding_body) || '|'
    || coalesce(to_char(d.award_date, 'YYYY-MM-DD'), '') || '|' || _trust_esc(d.diploma_number) || '|' || _trust_esc(d.authenticating_body) || '|'
    || _trust_esc(d.authentication_reference) || '|' || coalesce(to_char(d.authentication_date, 'YYYY-MM-DD'), '') || '|'
    || _trust_esc(d.level) || '|' || _trust_esc(d.specialty) || '|' || _trust_esc(d.establishment) || '|' || _trust_esc(d.academic_year) || '|' || d.authentication_status || '|'
    || to_char(p_verified at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"')
  from diploma_dossiers d where d.id = p_dossier
$$;

create or replace function _diploma_hash(p_text text) returns text
language sql immutable set search_path = public, extensions as $$
  select encode(digest(convert_to(coalesce(p_text, ''), 'UTF8'), 'sha256'), 'hex')
$$;

create or replace function _diploma_random_hex(p_bytes integer) returns text
language sql volatile set search_path = public, extensions as $$
  select encode(gen_random_bytes(p_bytes), 'hex')
$$;

-- « intact » : le contenu actuel du dossier redonne l'empreinte scellée à la validation.
create or replace function _diploma_integrity(p_proof uuid) returns text
language sql stable security definer set search_path = public as $$
  select case when _diploma_hash(_diploma_manifest(p.dossier_id, p.salt, p.verified_at)) = p.content_hash then 'intact' else 'altered' end
  from diploma_proofs p where p.id = p_proof
$$;

create or replace function _diploma_signature_status(p_proof uuid) returns text
language plpgsql stable security definer set search_path = public as $$
declare p diploma_proofs%rowtype; v_secret text;
begin
  select * into p from diploma_proofs where id = p_proof;
  if not found or p.signature is null then return 'unsigned'; end if;
  v_secret := _trust_key_secret(p.signature_key_id);
  if v_secret is null then return 'key_unavailable'; end if;
  return case when _trust_sign(_diploma_manifest(p.dossier_id, p.salt, p.verified_at), v_secret) = p.signature then 'valid' else 'invalid' end;
end $$;

-- Contenu figé d'un dossier validé ou révoqué : seuls le statut, le partage et la contestation évoluent.
create or replace function _diploma_frozen() returns trigger
language plpgsql set search_path = public as $$
begin
  if old.status in ('verified', 'revoked') and new.status in ('verified', 'revoked') and
     (old.owner_id, old.kind, old.title, old.field, old.holder_name, old.awarding_body, old.award_date, old.diploma_number, old.authenticating_body, old.authentication_reference, old.authentication_date, old.level, old.specialty, old.establishment, old.academic_year, old.authentication_status, old.public_ref, old.verified_at)
     is distinct from
     (new.owner_id, new.kind, new.title, new.field, new.holder_name, new.awarding_body, new.award_date, new.diploma_number, new.authenticating_body, new.authentication_reference, new.authentication_date, new.level, new.specialty, new.establishment, new.academic_year, new.authentication_status, new.public_ref, new.verified_at) then
    raise exception 'Un diplôme validé ne se modifie pas : révoquez-le puis réexaminez le dossier';
  end if;
  return new;
end $$;
drop trigger if exists diploma_frozen on diploma_dossiers;
create trigger diploma_frozen before update on diploma_dossiers for each row execute function _diploma_frozen();

-- ============================================================ 5. fichiers privés
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('diplomas-private', 'diplomas-private', false, 15728640, array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit, allowed_mime_types = excluded.allowed_mime_types;

-- Chemin : <compte>/<dossier>/<fichier>.
create or replace function _diploma_can_upload(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (storage.foldername(p_name))[1] = auth.uid()::text
    and exists (select 1 from diploma_dossiers d where d.owner_id = auth.uid() and d.id::text = (storage.foldername(p_name))[2] and d.status in ('draft', 'needs_info'))
$$;
create or replace function _diploma_can_read(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (
    ((storage.foldername(p_name))[1] = auth.uid()::text and coalesce(current_role_name()::text, '') <> '')
    or (coalesce(current_role_name()::text, '') = 'admin' and exists (select 1 from diploma_documents x join diploma_dossiers d on d.id = x.dossier_id where x.path = p_name and d.status <> 'draft')))
$$;
-- Un fichier déjà rattaché à un dossier est conservé (piste de contrôle) ; seul un envoi non rattaché se retire.
create or replace function _diploma_can_delete(p_name text) returns boolean
language sql stable security definer set search_path = public as $$
  select auth.uid() is not null and (storage.foldername(p_name))[1] = auth.uid()::text and not exists (select 1 from diploma_documents where path = p_name)
$$;
revoke all on function _diploma_can_upload(text), _diploma_can_read(text), _diploma_can_delete(text) from public, anon;
grant execute on function _diploma_can_upload(text), _diploma_can_read(text), _diploma_can_delete(text) to authenticated;

drop policy if exists "diplômes : dépôt dans son dossier" on storage.objects;
create policy "diplômes : dépôt dans son dossier" on storage.objects for insert to authenticated with check (bucket_id = 'diplomas-private' and _diploma_can_upload(name));
drop policy if exists "diplômes : lecture titulaire ou administrateur" on storage.objects;
create policy "diplômes : lecture titulaire ou administrateur" on storage.objects for select to authenticated using (bucket_id = 'diplomas-private' and _diploma_can_read(name));
drop policy if exists "diplômes : retrait d'un envoi non rattaché" on storage.objects;
create policy "diplômes : retrait d'un envoi non rattaché" on storage.objects for delete to authenticated using (bucket_id = 'diplomas-private' and _diploma_can_delete(name));

-- ============================================================ 6. côté titulaire
create or replace function diploma_save(p_id uuid, p jsonb) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_me uuid := _diploma_me(); v_id uuid; v_title text := _clean_text(coalesce(p ->> 'title', ''));
  v_kind text := coalesce(nullif(p ->> 'kind', ''), 'diploma'); v_award date; v_auth date;
  v_state text := coalesce(nullif(p ->> 'authentication_status', ''), case when btrim(coalesce(p ->> 'authenticating_body', '')) <> '' then 'authenticated' else 'not_authenticated' end);
begin
  if v_kind not in ('diploma', 'student_card', 'attestation', 'certification', 'qualification') then raise exception 'Type de pièce inconnu'; end if;
  if v_state not in ('authenticated', 'pending', 'not_authenticated') then raise exception 'Statut d''authentification inconnu'; end if;
  if char_length(v_title) < 3 then raise exception 'Indiquez l''intitulé (3 caractères au moins)'; end if;
  begin
    v_award := nullif(p ->> 'award_date', '')::date; v_auth := nullif(p ->> 'authentication_date', '')::date;
  exception when others then raise exception 'Date invalide (AAAA-MM-JJ)'; end;
  if v_award > current_date or v_auth > current_date then raise exception 'Une date ne peut pas être dans le futur'; end if;
  if v_award is not null and v_auth is not null and v_auth < v_award then raise exception 'L''authentification ne peut pas précéder l''obtention'; end if;
  if p_id is null then
    if (select count(*) from diploma_dossiers where owner_id = v_me) >= 30 then raise exception 'Trente dossiers au plus'; end if;
    insert into diploma_dossiers (owner_id, kind, title) values (v_me, v_kind, left(v_title, 160)) returning id into v_id;
    perform _diploma_log(v_id, 'owner', 'created');
  else
    v_id := (_diploma_own(p_id, true)).id;
  end if;
  update diploma_dossiers set kind = v_kind, title = left(v_title, 160),
    field = left(_clean_text(coalesce(p ->> 'field', '')), 120),
    holder_name = left(_clean_text(coalesce(p ->> 'holder_name', '')), 120),
    awarding_body = left(_clean_text(coalesce(p ->> 'awarding_body', '')), 160),
    award_date = v_award,
    diploma_number = left(_clean_text(coalesce(p ->> 'diploma_number', '')), 80),
    authenticating_body = left(_clean_text(coalesce(p ->> 'authenticating_body', '')), 160),
    authentication_reference = left(_clean_text(coalesce(p ->> 'authentication_reference', '')), 80),
    authentication_date = v_auth,
    level = left(_clean_text(coalesce(p ->> 'level', '')), 40),
    specialty = left(_clean_text(coalesce(p ->> 'specialty', '')), 120),
    establishment = left(_clean_text(coalesce(p ->> 'establishment', '')), 160),
    academic_year = left(_clean_text(coalesce(p ->> 'academic_year', '')), 20),
    authentication_status = v_state,
    student_note = left(_clean_text(coalesce(p ->> 'student_note', '')), 500),
    updated_at = now()
  where id = v_id;
  return v_id;
end $$;

create or replace function diploma_document_add(p_dossier uuid, p_role text, p_path text, p_file_name text, p_sha256 text) returns uuid
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v_meta jsonb; v_mime text; v_size bigint; v_id uuid; v_sha text := lower(coalesce(p_sha256, ''));
begin
  d := _diploma_own(p_dossier, true);
  if p_role not in ('diploma', 'authentication', 'complement') then raise exception 'Rôle de document inconnu'; end if;
  if v_sha !~ '^[0-9a-f]{64}$' then raise exception 'Empreinte du fichier invalide'; end if;
  if coalesce(p_path, '') not like d.owner_id::text || '/' || d.id::text || '/%' or p_path like '%..%' then raise exception 'Emplacement du fichier refusé'; end if;
  select metadata into v_meta from storage.objects where bucket_id = 'diplomas-private' and name = p_path;
  if not found then raise exception 'Fichier introuvable : envoyez-le à nouveau'; end if;
  v_mime := v_meta ->> 'mimetype'; v_size := coalesce((v_meta ->> 'size')::bigint, 0);
  if v_mime is null or v_mime not in ('application/pdf', 'image/jpeg', 'image/png', 'image/webp') then raise exception 'Formats acceptés : PDF, JPEG, PNG, WebP'; end if;
  if v_size < 1 or v_size > 15728640 then raise exception 'Taille maximale : 15 Mo'; end if;
  if exists (select 1 from diploma_documents where path = p_path) then raise exception 'Ce fichier est déjà enregistré'; end if;
  if (select count(*) from diploma_documents where dossier_id = d.id) >= 20 then raise exception 'Trop de fichiers sur ce dossier'; end if;
  if p_role <> 'complement' then update diploma_documents set removed_at = now() where dossier_id = d.id and role = p_role and removed_at is null; end if;
  insert into diploma_documents (dossier_id, owner_id, role, path, file_name, mime, size_bytes, sha256)
    values (d.id, d.owner_id, p_role, p_path, left(coalesce(nullif(_clean_text(p_file_name), ''), 'document'), 160), v_mime, v_size, v_sha) returning id into v_id;
  update diploma_dossiers set updated_at = now() where id = d.id;
  perform _diploma_log(d.id, 'owner', 'document_added', p_role);
  return v_id;
end $$;

create or replace function diploma_document_remove(p_id uuid) returns boolean
language plpgsql security definer set search_path = public as $$
declare x diploma_documents%rowtype;
begin
  select * into x from diploma_documents where id = p_id and owner_id = _diploma_me() and removed_at is null;
  if not found then raise exception 'Document introuvable'; end if;
  perform _diploma_own(x.dossier_id, true);
  update diploma_documents set removed_at = now() where id = p_id;
  perform _diploma_log(x.dossier_id, 'owner', 'document_removed', x.role);
  return true;
end $$;

create or replace function diploma_delete_draft(p_id uuid) returns boolean
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype;
begin
  d := _diploma_own(p_id, true);
  if d.submitted_at is not null then raise exception 'Un dossier déjà envoyé est conservé'; end if;
  perform set_config('app.diploma_purge', 'on', true);
  delete from diploma_dossiers where id = d.id;
  perform set_config('app.diploma_purge', '', true);
  return true;
end $$;

create or replace function diploma_submit(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v_missing text[] := '{}';
begin
  d := _diploma_own(p_id, true);
  if d.holder_name = '' then v_missing := v_missing || 'nom inscrit sur le document'::text; end if;
  if d.awarding_body = '' then v_missing := v_missing || 'organisme qui a délivré'::text; end if;
  if d.kind in ('diploma', 'student_card') and d.level = '' then v_missing := v_missing || 'niveau'::text; end if;
  if d.kind = 'student_card' then
    if d.academic_year = '' then v_missing := v_missing || 'année académique'::text; end if;
  elsif d.award_date is null then v_missing := v_missing || 'date d''obtention'::text;
  end if;
  if not exists (select 1 from diploma_documents where dossier_id = d.id and role = 'diploma' and removed_at is null) then v_missing := v_missing || 'document original'::text; end if;
  -- les pièces d'authentification ne sont exigées que si la personne déclare le document authentifié
  if d.authentication_status = 'authenticated' then
    if d.authenticating_body = '' then v_missing := v_missing || 'organisme qui a authentifié'::text; end if;
    if not exists (select 1 from diploma_documents where dossier_id = d.id and role = 'authentication' and removed_at is null) then v_missing := v_missing || 'preuve officielle d''authentification'::text; end if;
  end if;
  if cardinality(v_missing) > 0 then raise exception 'À compléter : %', array_to_string(v_missing, ', '); end if;
  update diploma_dossiers set status = 'submitted', submitted_at = now(), decision_reason = null, updated_at = now() where id = d.id;
  perform _diploma_log(d.id, 'owner', 'submitted');
  insert into notifications (user_id, kind, title, body, data)
    select p.id, 'verification', 'Diplôme à contrôler', 'Un dossier de diplôme attend votre contrôle.', jsonb_build_object('diploma', d.id)
    from profiles p where p.role::text = 'admin' and not coalesce(p.suspended, false);
  return 'submitted';
end $$;

create or replace function _diploma_proof_json(p_dossier uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', p.id, 'content_hash', p.content_hash, 'created_at', p.created_at, 'verified_at', p.verified_at,
    'invalidated_at', p.invalidated_at, 'integrity', _diploma_integrity(p.id), 'signature', _diploma_signature_status(p.id))
  from diploma_proofs p where p.dossier_id = p_dossier order by p.created_at desc, p.invalidated_at desc nulls first limit 1
$$;

create or replace function _diploma_json(p_dossier uuid, p_admin boolean) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', d.id, 'kind', d.kind, 'title', d.title, 'field', d.field, 'level', d.level, 'specialty', d.specialty, 'establishment', d.establishment,
    'academic_year', d.academic_year, 'authentication_status', d.authentication_status, 'holder_name', d.holder_name, 'awarding_body', d.awarding_body,
    'award_date', d.award_date, 'diploma_number', d.diploma_number, 'authenticating_body', d.authenticating_body, 'authentication_reference', d.authentication_reference,
    'authentication_date', d.authentication_date, 'student_note', d.student_note, 'status', d.status, 'decision_reason', d.decision_reason,
    'submitted_at', d.submitted_at, 'reviewed_at', d.reviewed_at, 'verified_at', d.verified_at, 'revoked_at', d.revoked_at, 'public_ref', d.public_ref,
    'share_enabled', d.share_enabled, 'share_fields', to_jsonb(d.share_fields), 'contest_status', d.contest_status, 'contest_message', d.contest_message,
    'contest_response', d.contest_response, 'updated_at', d.updated_at,
    'documents', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'role', x.role, 'path', x.path, 'file_name', x.file_name, 'mime', x.mime, 'size', x.size_bytes, 'sha256', x.sha256, 'added_at', x.added_at) order by x.role, x.added_at)
      from diploma_documents x where x.dossier_id = d.id and x.removed_at is null), '[]'::jsonb),
    'history', coalesce((select jsonb_agg(jsonb_build_object('at', e.at, 'by', e.actor_role, 'action', e.action, 'note', e.note, 'internal', e.internal, 'checks', case when p_admin then e.checks end) order by e.id)
      from diploma_events e where e.dossier_id = d.id and (p_admin or not e.internal)), '[]'::jsonb),
    'history_intact', _diploma_chain_ok(d.id),
    'proof', _diploma_proof_json(d.id))
  from diploma_dossiers d where d.id = p_dossier
$$;

create or replace function diploma_mine() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare v_me uuid := _diploma_me();
begin
  return coalesce((select jsonb_agg(_diploma_json(d.id, false) order by d.created_at desc) from diploma_dossiers d where d.owner_id = v_me), '[]'::jsonb);
end $$;

create or replace function diploma_share_set(p_id uuid, p_enabled boolean, p_fields text[]) returns boolean
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v_fields text[];
begin
  d := _diploma_own(p_id, false);
  if d.status not in ('verified', 'revoked') then raise exception 'Seul un diplôme validé se partage'; end if;
  select coalesce(array_agg(distinct f order by f), '{}') into v_fields from unnest(coalesce(p_fields, '{}')) f;
  if not (v_fields <@ array['name', 'title', 'field', 'awarding_body', 'award_date', 'authentication']) then raise exception 'Information inconnue'; end if;
  update diploma_dossiers set share_enabled = coalesce(p_enabled, false), share_fields = v_fields, updated_at = now() where id = d.id;
  perform _diploma_log(d.id, 'owner', case when coalesce(p_enabled, false) then 'share_enabled' else 'share_disabled' end, array_to_string(v_fields, ', '));
  return coalesce(p_enabled, false);
end $$;

create or replace function diploma_contest(p_id uuid, p_message text) returns boolean
language plpgsql security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v text := _clean_text(coalesce(p_message, ''));
begin
  d := _diploma_own(p_id, false);
  if d.status not in ('rejected', 'revoked') then raise exception 'Seul un refus ou une révocation se conteste'; end if;
  if d.contest_status = 'open' then raise exception 'Une contestation est déjà en cours'; end if;
  if char_length(v) < 20 then raise exception 'Expliquez votre contestation (20 caractères au moins)'; end if;
  update diploma_dossiers set contest_status = 'open', contest_message = left(v, 1000), contest_response = null, contest_at = now(), updated_at = now() where id = d.id;
  perform _diploma_log(d.id, 'owner', 'contested', left(v, 1000));
  insert into notifications (user_id, kind, title, body, data)
    select p.id, 'verification', 'Contestation sur un diplôme', 'Une contestation attend votre réponse.', jsonb_build_object('diploma', d.id)
    from profiles p where p.role::text = 'admin' and not coalesce(p.suspended, false);
  return true;
end $$;

-- ============================================================ 7. contrôle par l'administrateur
create or replace function diploma_admin_queue(p_filter text default 'open') returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform _diploma_admin();
  return coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'kind', d.kind, 'level', d.level, 'field', d.field, 'authentication_status', d.authentication_status, 'holder_name', d.holder_name, 'account_name', p.name, 'status', d.status,
      'submitted_at', d.submitted_at, 'contest_status', d.contest_status) order by (d.contest_status = 'open') desc nulls last, d.submitted_at)
    from diploma_dossiers d join profiles p on p.id = d.owner_id
    where d.status <> 'draft' and case coalesce(p_filter, 'open')
      when 'open' then d.status in ('submitted', 'in_review', 'on_hold') or d.contest_status = 'open'
      when 'waiting' then d.status = 'needs_info'
      when 'verified' then d.status = 'verified'
      when 'closed' then d.status in ('rejected', 'revoked')
      else true end), '[]'::jsonb);
end $$;

-- Signaux de copie : même fichier ou même numéro chez le même organisme, déposé par un AUTRE compte.
create or replace function _diploma_duplicates(p_dossier uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(distinct jsonb_build_object('dossier', o.id, 'status', o.status, 'account_name', p.name, 'reason', m.reason)), '[]'::jsonb)
  from diploma_dossiers d
  join lateral (
    select y.dossier_id as other, 'même fichier' as reason from diploma_documents x join diploma_documents y on y.sha256 = x.sha256 and y.dossier_id <> x.dossier_id
      where x.dossier_id = d.id and x.removed_at is null and y.removed_at is null
    union all
    select z.id, 'même numéro chez le même organisme' from diploma_dossiers z where z.id <> d.id and d.diploma_number <> ''
      and lower(z.diploma_number) = lower(d.diploma_number) and lower(z.awarding_body) = lower(d.awarding_body)
  ) m on true
  join diploma_dossiers o on o.id = m.other and o.owner_id <> d.owner_id and o.status <> 'draft'
  join profiles p on p.id = o.owner_id
  where d.id = p_dossier
$$;

create or replace function diploma_admin_get(p_id uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform _diploma_admin();
  if not exists (select 1 from diploma_dossiers where id = p_id and status <> 'draft') then raise exception 'Dossier introuvable'; end if;
  return _diploma_json(p_id, true) || (select jsonb_build_object('account_name', p.name, 'account_id', p.id, 'own_file', p.id = auth.uid())
    from diploma_dossiers d join profiles p on p.id = d.owner_id where d.id = p_id) || jsonb_build_object('duplicates', _diploma_duplicates(p_id));
end $$;

-- Décision. Pour valider : les quatre contrôles cochés, la méthode de vérification consignée, l'empreinte de chaque fichier principal recalculée à partir du fichier
-- réellement consulté (intégrité), et les signaux de copie examinés.
create or replace function diploma_decide(p_id uuid, p_decision text, p_reason text default '', p_internal_note text default '', p_checks jsonb default '{}', p_file_hashes jsonb default '{}') returns text
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := _diploma_admin(); d diploma_dossiers%rowtype; v_reason text := _clean_text(coalesce(p_reason, '')); v_note text := _clean_text(coalesce(p_internal_note, ''));
  x diploma_documents%rowtype; v_status text; v_salt text; v_now timestamptz := date_trunc('second', now()); v_manifest text; k record; v_title text; v_body text;
begin
  select * into d from diploma_dossiers where id = p_id for update;
  if not found or d.status = 'draft' then raise exception 'Dossier introuvable'; end if;
  if d.owner_id = v_admin then raise exception 'Vous ne pouvez pas contrôler votre propre dossier'; end if;
  if p_decision = 'start' then
    if d.status <> 'submitted' then raise exception 'Ce dossier n''est pas en attente de prise en charge'; end if;
    update diploma_dossiers set status = 'in_review', reviewed_by = v_admin, updated_at = now() where id = d.id;
    perform _diploma_log(d.id, 'admin', 'review_started');
    return 'in_review';
  end if;
  if d.status not in ('submitted', 'in_review', 'on_hold') then raise exception 'Ce dossier n''attend pas de décision'; end if;
  if p_decision not in ('verify', 'reject', 'needs_info', 'hold') then raise exception 'Décision inconnue'; end if;
  if p_decision <> 'verify' and char_length(v_reason) < 5 then raise exception 'Indiquez le motif (5 caractères au moins)'; end if;
  if p_decision = 'verify' then
    if not (coalesce(p_checks ->> 'readable', '') = 'true' and coalesce(p_checks ->> 'identity', '') = 'true'
        and coalesce(p_checks ->> 'references', '') = 'true' and (d.authentication_status <> 'authenticated' or coalesce(p_checks ->> 'authentication', '') = 'true')) then
      raise exception 'Tous les contrôles affichés doivent être confirmés avant de valider';
    end if;
    if char_length(v_note) < 10 then raise exception 'Consignez comment l''authenticité a été vérifiée (10 caractères au moins)'; end if;
    for x in select * from diploma_documents where dossier_id = d.id and removed_at is null and role in ('diploma', 'authentication') loop
      if coalesce(lower(p_file_hashes ->> x.id::text), '') <> x.sha256 then
        raise exception 'Intégrité non confirmée pour « % » : ouvrez le fichier ; son empreinte doit correspondre au dépôt', x.file_name;
      end if;
    end loop;
    if not exists (select 1 from diploma_documents where dossier_id = d.id and removed_at is null and role = 'diploma') then raise exception 'Le document original est obligatoire'; end if;
    if d.authentication_status = 'authenticated' and not exists (select 1 from diploma_documents where dossier_id = d.id and removed_at is null and role = 'authentication') then
      raise exception 'La preuve d''authentification annoncée est absente'; end if;
    if jsonb_array_length(_diploma_duplicates(d.id)) > 0 and coalesce(p_checks ->> 'duplicates', '') <> 'true' then raise exception 'Des signaux de copie existent : examinez-les avant de valider'; end if;
    update diploma_dossiers set status = 'verified', reviewed_by = v_admin, reviewed_at = now(), verified_at = v_now, revoked_at = null, decision_reason = null,
      public_ref = coalesce(public_ref, _diploma_random_hex(16)), updated_at = now() where id = d.id;
    v_salt := _diploma_random_hex(32);
    v_manifest := _diploma_manifest(d.id, v_salt, v_now);
    select * into k from _trust_active_key();
    insert into diploma_proofs (dossier_id, salt, content_hash, signature, signature_key_id, verified_at)
      values (d.id, v_salt, _diploma_hash(v_manifest), case when k.secret is not null then _trust_sign(v_manifest, k.secret) end, k.key_id, v_now);
    v_status := 'verified'; v_title := 'Diplôme validé sur Boutik-École';
    v_body := '« ' || d.title || ' » figure dans votre passeport numérique. Vous choisissez ce qui est partagé.';
  else
    v_status := case p_decision when 'reject' then 'rejected' when 'needs_info' then 'needs_info' else 'on_hold' end;
    update diploma_dossiers set status = v_status, reviewed_by = v_admin, reviewed_at = now(), decision_reason = left(v_reason, 500), updated_at = now() where id = d.id;
    v_title := case p_decision when 'reject' then 'Dossier de diplôme refusé' when 'needs_info' then 'Complément demandé pour un diplôme' else 'Dossier de diplôme en attente' end;
    v_body := '« ' || d.title || ' » : ' || v_reason;
  end if;
  perform _diploma_log(d.id, 'admin', v_status, v_reason);
  if v_note <> '' or p_decision = 'verify' then perform _diploma_log(d.id, 'admin', 'observation', v_note, true, p_checks); end if;
  insert into notifications (user_id, kind, title, body, data) values (d.owner_id, 'certification', v_title, left(v_body, 500), jsonb_build_object('diploma', d.id));
  insert into audit_log (actor, action, target, category, level) values (v_admin::text, 'Diplôme : ' || v_status, d.id::text, 'Certificats', 'Sensible');
  return v_status;
end $$;

create or replace function diploma_revoke(p_id uuid, p_reason text) returns boolean
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := _diploma_admin(); d diploma_dossiers%rowtype; v_reason text := _clean_text(coalesce(p_reason, ''));
begin
  select * into d from diploma_dossiers where id = p_id and status = 'verified' for update;
  if not found then raise exception 'Seul un diplôme validé se révoque'; end if;
  if char_length(v_reason) < 5 then raise exception 'Indiquez le motif (5 caractères au moins)'; end if;
  update diploma_dossiers set status = 'revoked', revoked_at = now(), decision_reason = left(v_reason, 500), updated_at = now() where id = d.id;
  update diploma_proofs set invalidated_at = now(), invalidated_reason = left(v_reason, 500) where dossier_id = d.id and invalidated_at is null;
  perform _diploma_log(d.id, 'admin', 'revoked', v_reason);
  insert into notifications (user_id, kind, title, body, data) values (d.owner_id, 'certification', 'Validation d''un diplôme révoquée', left('« ' || d.title || ' » : ' || v_reason, 500), jsonb_build_object('diploma', d.id));
  insert into audit_log (actor, action, target, category, level) values (v_admin::text, 'Diplôme : révoqué', d.id::text, 'Certificats', 'Sensible');
  return true;
end $$;

-- Contestation : acceptée, le dossier repart en examen (une nouvelle validation créera une nouvelle preuve) ; écartée, la décision reste.
create or replace function diploma_contest_resolve(p_id uuid, p_accept boolean, p_response text) returns text
language plpgsql security definer set search_path = public as $$
declare v_admin uuid := _diploma_admin(); d diploma_dossiers%rowtype; v text := _clean_text(coalesce(p_response, ''));
begin
  select * into d from diploma_dossiers where id = p_id and contest_status = 'open' for update;
  if not found then raise exception 'Aucune contestation ouverte'; end if;
  if d.owner_id = v_admin then raise exception 'Vous ne pouvez pas contrôler votre propre dossier'; end if;
  if char_length(v) < 5 then raise exception 'Rédigez une réponse (5 caractères au moins)'; end if;
  update diploma_dossiers set contest_status = case when p_accept then 'accepted' else 'dismissed' end, contest_response = left(v, 1000),
    status = case when p_accept then 'in_review' else status end, updated_at = now() where id = d.id;
  perform _diploma_log(d.id, 'admin', case when p_accept then 'contest_accepted' else 'contest_dismissed' end, v);
  insert into notifications (user_id, kind, title, body, data) values (d.owner_id, 'certification', 'Réponse à votre contestation', left('« ' || d.title || ' » : ' || v, 500), jsonb_build_object('diploma', d.id));
  return case when p_accept then 'in_review' else d.status end;
end $$;

-- ============================================================ 8. vérification publique (QR code) : seulement si le titulaire a activé le partage
create or replace function _diploma_limited() returns boolean
language sql stable security definer set search_path = public as $$
  select (select count(*) from certificate_checks where caller = _trust_caller() and at > now() - interval '10 minutes') >= 20
$$;

-- Complétée par la migration d'ancrage (20261205010100).
create or replace function _diploma_anchor_json(p_proof uuid) returns jsonb
language sql stable security definer set search_path = public as $$ select jsonb_build_object('status', 'not_anchored') $$;

create or replace function diploma_public_verify(p_ref text) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; p diploma_proofs%rowtype; v_ref text := lower(left(coalesce(p_ref, ''), 64)); r jsonb; f text[];
begin
  if _diploma_limited() then return jsonb_build_object('found', false, 'limited', true); end if;
  select x.* into d from diploma_dossiers x join profiles o on o.id = x.owner_id and not coalesce(o.suspended, false)
    where x.public_ref = v_ref and x.share_enabled;
  if not found then
    insert into certificate_checks (caller) values (_trust_caller());
    delete from certificate_checks where at < now() - interval '1 day';
    return jsonb_build_object('found', false);
  end if;
  select * into p from diploma_proofs where dossier_id = d.id order by created_at desc, invalidated_at desc nulls first limit 1;
  f := d.share_fields;
  r := jsonb_build_object('found', true, 'ref', d.public_ref, 'kind', d.kind, 'authentication_status', d.authentication_status,
    'status', case d.status when 'verified' then 'verified' when 'revoked' then 'revoked' else 'under_review' end,
    'validated_at', d.verified_at, 'revoked_at', d.revoked_at,
    'proof', jsonb_build_object('content_hash', p.content_hash, 'integrity', _diploma_integrity(p.id), 'signature', _diploma_signature_status(p.id), 'anchor', _diploma_anchor_json(p.id)));
  if 'name' = any (f) then r := r || jsonb_build_object('holder_name', d.holder_name); else r := r || jsonb_build_object('holder_initials', _trust_initials(d.holder_name)); end if;
  if 'title' = any (f) then r := r || jsonb_build_object('title', d.title); end if;
  if 'field' = any (f) then r := r || jsonb_build_object('field', d.field, 'level', d.level, 'specialty', d.specialty); end if;
  if 'awarding_body' = any (f) then r := r || jsonb_build_object('awarding_body', d.awarding_body); end if;
  if 'award_date' = any (f) then r := r || jsonb_build_object('award_date', d.award_date); end if;
  if 'authentication' = any (f) then r := r || jsonb_build_object('authenticating_body', d.authenticating_body, 'authentication_date', d.authentication_date); end if;
  return r;
end $$;

-- Un tiers qui POSSÈDE déjà un fichier compare son empreinte (calculée sur son appareil, le fichier n'est pas envoyé).
create or replace function diploma_public_check_file(p_ref text, p_sha256 text) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare d diploma_dossiers%rowtype; v_role text;
begin
  if _diploma_limited() then return jsonb_build_object('found', false, 'limited', true); end if;
  select x.* into d from diploma_dossiers x join profiles o on o.id = x.owner_id and not coalesce(o.suspended, false)
    where x.public_ref = lower(left(coalesce(p_ref, ''), 64)) and x.share_enabled and x.status in ('verified', 'revoked');
  if not found then
    insert into certificate_checks (caller) values (_trust_caller());
    return jsonb_build_object('found', false);
  end if;
  select role into v_role from diploma_documents where dossier_id = d.id and removed_at is null and sha256 = lower(coalesce(p_sha256, '')) limit 1;
  if v_role is null then insert into certificate_checks (caller) values (_trust_caller()); end if;
  return jsonb_build_object('found', true, 'matches', v_role is not null, 'role', v_role, 'status', d.status);
end $$;

-- ============================================================ 9. suppression de compte : dossiers et preuves partent avec l'anonymisation
create or replace function _diplomas_on_anonymize() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.name = 'Compte supprimé' and old.name is distinct from new.name then
    -- Les fichiers eux-mêmes sont inscrits dans la file de purge (migration 20261205010300) : Supabase refuse leur effacement en SQL.
    perform set_config('app.diploma_purge', 'on', true);
    delete from diploma_dossiers where owner_id = new.id;
    perform set_config('app.diploma_purge', '', true);
  end if;
  return null;
end $$;
drop trigger if exists profiles_diplomas_on_anonymize on profiles;
create trigger profiles_diplomas_on_anonymize after update of name on profiles for each row execute function _diplomas_on_anonymize();

-- ============================================================ 10. droits
revoke all on function _diploma_event_hash(text, uuid, timestamptz, uuid, text, text, text), _diploma_events_seal(), _diploma_chain_ok(uuid), _diploma_log(uuid, text, text, text, boolean, jsonb),
  _diploma_me(), _diploma_admin(), _diploma_own(uuid, boolean), _diploma_manifest(uuid, text, timestamptz), _diploma_hash(text), _diploma_random_hex(integer), _diploma_integrity(uuid),
  _diploma_signature_status(uuid), _diploma_frozen(), _diploma_proof_json(uuid), _diploma_json(uuid, boolean), _diploma_duplicates(uuid), _diploma_limited(), _diploma_anchor_json(uuid),
  _diplomas_on_anonymize() from public, anon, authenticated;
revoke all on function diploma_save(uuid, jsonb), diploma_document_add(uuid, text, text, text, text), diploma_document_remove(uuid), diploma_delete_draft(uuid), diploma_submit(uuid),
  diploma_mine(), diploma_share_set(uuid, boolean, text[]), diploma_contest(uuid, text), diploma_admin_queue(text), diploma_admin_get(uuid),
  diploma_decide(uuid, text, text, text, jsonb, jsonb), diploma_revoke(uuid, text), diploma_contest_resolve(uuid, boolean, text) from public, anon;
grant execute on function diploma_save(uuid, jsonb), diploma_document_add(uuid, text, text, text, text), diploma_document_remove(uuid), diploma_delete_draft(uuid), diploma_submit(uuid),
  diploma_mine(), diploma_share_set(uuid, boolean, text[]), diploma_contest(uuid, text), diploma_admin_queue(text), diploma_admin_get(uuid),
  diploma_decide(uuid, text, text, text, jsonb, jsonb), diploma_revoke(uuid, text), diploma_contest_resolve(uuid, boolean, text) to authenticated;
revoke all on function diploma_public_verify(text), diploma_public_check_file(text, text) from public;
grant execute on function diploma_public_verify(text), diploma_public_check_file(text, text) to anon, authenticated;
