-- H14b · Lot COMPTE (1/2) : numéros de téléphone supplémentaires et rappel de profil incomplet.
--  1. profile_phones : autres numéros d'un compte (en plus du numéro d'inscription, qui reste dans profiles.phone). Table additive ; lecture par le titulaire seulement ;
--     toute écriture passe par les fonctions ci-dessous. Un numéro ajouté est « déclaré » (verified = false) et n'a AUCUN pouvoir (ni connexion, ni récupération, ni SMS/WhatsApp)
--     tant qu'il n'a pas été vérifié par code (fonction profile_phone_verify_apply, appelable par le service seulement).
--  2. Un numéro VÉRIFIÉ ne peut exister que sur un seul compte : déclencheur sur profile_phones, et _profiles_phone_verified_guard (déclencheur profiles_phone_verified_guard,
--     inchangé dans son principe) contrôle aussi les numéros supplémentaires vérifiés. Un simple numéro déclaré ne bloque personne.
--  3. profile_completion_reminder() : liste ce qui manque au profil du compte connecté et dépose, au plus une fois par jour, une notification « Complétez votre profil ».
-- Strictement additive, rejouable. Aucune donnée existante n'est modifiée ni supprimée.
-- Retour arrière : drop function profile_phones_list(), profile_phone_add(text, text), profile_phone_remove(uuid), profile_phone_verify_apply(uuid, text), profile_completion_reminder(),
--   _profile_phones_guard() ; drop table profile_phones ; recréer _profiles_phone_verified_guard() depuis 20261129900100.

create table if not exists profile_phones (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references profiles(id) on delete cascade,
  phone text not null check (phone ~ '^\+[1-9][0-9]{7,14}$'),
  label text not null default '' check (char_length(label) <= 40),
  verified boolean not null default false,
  created_at timestamptz not null default now(),
  unique (user_id, phone)
);
create index if not exists profile_phones_user on profile_phones (user_id);
do $$ begin
  create unique index if not exists profile_phones_verified_uk on profile_phones ((right(regexp_replace(phone, '\D', '', 'g'), 9))) where verified;
exception when others then raise notice 'index unique des numéros supplémentaires vérifiés non créé : %', sqlerrm;
end $$;

alter table profile_phones enable row level security;
revoke all on profile_phones from anon, authenticated;
grant select on profile_phones to authenticated;
drop policy if exists "numéros supplémentaires : titulaire" on profile_phones;
create policy "numéros supplémentaires : titulaire" on profile_phones for select using (user_id = auth.uid());

-- ============================================================ 2. un numéro vérifié = un seul compte (profils ET numéros supplémentaires)
create or replace function _phone_verified_elsewhere(p_user uuid, p_phone text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from profiles p where p.id <> p_user and p.phone_verified and coalesce(p.phone, '') <> '' and right(regexp_replace(p.phone, '\D', '', 'g'), 9) = right(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), 9))
      or exists (select 1 from profile_phones x where x.user_id <> p_user and x.verified and right(regexp_replace(x.phone, '\D', '', 'g'), 9) = right(regexp_replace(coalesce(p_phone, ''), '\D', '', 'g'), 9))
$$;
revoke all on function _phone_verified_elsewhere(uuid, text) from public, anon, authenticated;

create or replace function _profile_phones_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if not coalesce(new.verified, false) then return new; end if;
  if tg_op = 'UPDATE' and new.phone is not distinct from old.phone and new.verified is not distinct from old.verified then return new; end if;
  if _phone_verified_elsewhere(new.user_id, new.phone) then raise exception 'Ce numéro est déjà utilisé' using errcode = '23505'; end if;
  return new;
end $$;
revoke all on function _profile_phones_guard() from public, anon, authenticated;
drop trigger if exists profile_phones_verified_guard on profile_phones;
create trigger profile_phones_verified_guard before insert or update of phone, verified on profile_phones for each row execute function _profile_phones_guard();

-- Même contrôle qu'avant sur profiles (numéro vérifié ailleurs refusé), étendu aux numéros supplémentaires vérifiés.
create or replace function _profiles_phone_verified_guard() returns trigger
language plpgsql security definer set search_path = public as $$
declare k text;
begin
  if not coalesce(new.phone_verified, false) or coalesce(new.phone, '') = '' then return new; end if;
  if tg_op = 'UPDATE' and new.phone is not distinct from old.phone and new.phone_verified is not distinct from old.phone_verified then return new; end if;
  k := right(regexp_replace(new.phone, '\D', '', 'g'), 9);
  if exists (select 1 from profiles p where p.id <> new.id and p.phone_verified and coalesce(p.phone, '') <> '' and right(regexp_replace(p.phone, '\D', '', 'g'), 9) = k)
     or exists (select 1 from profile_phones x where x.user_id <> new.id and x.verified and right(regexp_replace(x.phone, '\D', '', 'g'), 9) = k) then
    raise exception 'Ce numéro est déjà utilisé' using errcode = '23505';
  end if;
  return new;
end $$;
revoke all on function _profiles_phone_verified_guard() from public, anon, authenticated;

-- ============================================================ 3. fonctions
create or replace function profile_phones_list() returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare pr profiles%rowtype;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into pr from profiles where id = auth.uid();
  return jsonb_build_object(
    'primary', case when coalesce(pr.phone, '') = '' then null else jsonb_build_object('phone', normalize_msisdn(pr.phone), 'verified', coalesce(pr.phone_verified, false)) end,
    'extras', coalesce((select jsonb_agg(jsonb_build_object('id', x.id, 'phone', x.phone, 'label', x.label, 'verified', x.verified) order by x.created_at) from profile_phones x where x.user_id = auth.uid()), '[]'::jsonb)
  );
end $$;
revoke all on function profile_phones_list() from public, anon;
grant execute on function profile_phones_list() to authenticated;

create or replace function profile_phone_add(p_phone text, p_label text default '') returns jsonb
language plpgsql security definer set search_path = public as $$
declare v text := normalize_msisdn(p_phone); pr profiles%rowtype; v_id uuid; v_label text := left(btrim(coalesce(p_label, '')), 40);
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if v is null then raise exception 'Numéro invalide : utilisez le format +237 6XX XX XX XX'; end if;
  select * into pr from profiles where id = auth.uid();
  if not found then raise exception 'Profil introuvable'; end if;
  if coalesce(pr.phone, '') <> '' and right(regexp_replace(pr.phone, '\D', '', 'g'), 9) = right(regexp_replace(v, '\D', '', 'g'), 9) then raise exception 'Ce numéro est déjà votre numéro principal'; end if;
  if exists (select 1 from profile_phones where user_id = auth.uid() and right(regexp_replace(phone, '\D', '', 'g'), 9) = right(regexp_replace(v, '\D', '', 'g'), 9)) then raise exception 'Ce numéro figure déjà dans votre liste'; end if;
  if (select count(*) from profile_phones where user_id = auth.uid()) >= 4 then raise exception 'Vous pouvez enregistrer 4 numéros supplémentaires au maximum'; end if;
  if _phone_verified_elsewhere(auth.uid(), v) then raise exception 'Ce numéro est déjà utilisé'; end if;
  insert into profile_phones (user_id, phone, label) values (auth.uid(), v, v_label) returning id into v_id;
  return jsonb_build_object('id', v_id, 'phone', v, 'label', v_label, 'verified', false);
end $$;
revoke all on function profile_phone_add(text, text) from public, anon;
grant execute on function profile_phone_add(text, text) to authenticated;

create or replace function profile_phone_remove(p_id uuid) returns text
language plpgsql security definer set search_path = public as $$
declare n integer;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  delete from profile_phones where id = p_id and user_id = auth.uid();
  get diagnostics n = row_count;
  if n = 0 then raise exception 'Numéro introuvable'; end if;
  return 'removed';
end $$;
revoke all on function profile_phone_remove(uuid) from public, anon;
grant execute on function profile_phone_remove(uuid) to authenticated;

-- Appelée uniquement par le service (Edge Function) après contrôle du code reçu sur ce numéro.
create or replace function profile_phone_verify_apply(p_user uuid, p_phone text) returns void
language plpgsql security definer set search_path = public as $$
declare v text := normalize_msisdn(p_phone);
begin
  if v is null then raise exception 'Numéro invalide'; end if;
  if _phone_verified_elsewhere(p_user, v) then raise exception 'Ce numéro est déjà utilisé'; end if;
  update profile_phones set verified = true where user_id = p_user and phone = v;
  if not found then raise exception 'Numéro introuvable'; end if;
end $$;
revoke all on function profile_phone_verify_apply(uuid, text) from public, anon, authenticated;
grant execute on function profile_phone_verify_apply(uuid, text) to service_role;

-- ============================================================ 4. rappel de profil incomplet (au plus une notification par jour)
create or replace function profile_completion_reminder() returns jsonb
language plpgsql security definer set search_path = public as $$
declare pr profiles%rowtype; v_missing text[] := '{}'; v_notified boolean := false;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  select * into pr from profiles where id = auth.uid();
  if not found or coalesce(pr.suspended, false) or pr.role::text not in ('client', 'student', 'company', 'other') then
    return jsonb_build_object('missing', '[]'::jsonb, 'notified', false);
  end if;
  if coalesce(pr.phone, '') = '' then v_missing := array_append(v_missing, 'numéro de téléphone'::text);
  elsif not coalesce(pr.phone_verified, false) then v_missing := array_append(v_missing, 'vérification du numéro de téléphone'::text); end if;
  if coalesce(btrim(pr.city), '') = '' then v_missing := array_append(v_missing, 'ville'::text); end if;
  if coalesce(btrim(pr.avatar_url), '') = '' then v_missing := array_append(v_missing, 'photo de profil'::text); end if;
  if coalesce(btrim(pr.bio), '') = '' then v_missing := array_append(v_missing, 'présentation'::text); end if;
  if cardinality(v_missing) > 0
     and not exists (select 1 from notifications where user_id = auth.uid() and kind = 'profile_reminder' and created_at > now() - interval '20 hours') then
    insert into notifications (user_id, kind, title, body, data)
    values (auth.uid(), 'profile_reminder', 'Complétez votre profil', 'Il manque : ' || array_to_string(v_missing, ', ') || '. Un profil complet inspire plus confiance.', jsonb_build_object('missing', to_jsonb(v_missing)));
    v_notified := true;
  end if;
  return jsonb_build_object('missing', to_jsonb(v_missing), 'notified', v_notified);
end $$;
revoke all on function profile_completion_reminder() from public, anon;
grant execute on function profile_completion_reminder() to authenticated;

-- ============================================================ 5. suppression de compte : les numéros supplémentaires partent avec l'anonymisation
-- _anonymize_account() (20261119010000) efface le numéro principal mais ne connaît pas cette table : sans ce déclencheur, les autres numéros resteraient lisibles après la suppression.
create or replace function _profile_phones_on_anonymize() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.name = 'Compte supprimé' and old.name is distinct from new.name then
    delete from profile_phones where user_id = new.id;
  end if;
  return null;
end $$;
revoke all on function _profile_phones_on_anonymize() from public, anon, authenticated;
drop trigger if exists profiles_phones_on_anonymize on profiles;
create trigger profiles_phones_on_anonymize after update of name on profiles for each row execute function _profile_phones_on_anonymize();
