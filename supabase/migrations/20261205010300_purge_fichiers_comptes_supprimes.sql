-- Purge des fichiers personnels après suppression de compte.
-- Supabase refuse désormais l'effacement direct de lignes dans storage.objects (déclencheur protect_delete) : les suppressions écrites dans
-- _anonymize_account échouaient en silence et les fichiers restaient sur le serveur. La base note désormais les fichiers à effacer ; la fonction
-- Edge « storage-purge » les efface par l'API de stockage et consigne le résultat. Aucune donnée existante n'est modifiée : le rattrapage
-- ne fait qu'inscrire dans la file les fichiers des comptes DÉJÀ supprimés.
-- Retour arrière : drop trigger profiles_storage_purge_on_anonymize on profiles ; drop function storage_purge_pending, storage_purge_result,
-- storage_purge_status, _purge_on_anonymize, _queue_personal_files ; drop table storage_purge_queue ;

create table if not exists storage_purge_queue (
  id bigint generated always as identity primary key,
  bucket text not null,
  path text not null,
  user_id uuid not null,
  queued_at timestamptz not null default now(),
  done_at timestamptz,
  attempts integer not null default 0,
  last_error text,
  unique (bucket, path)
);
create index if not exists storage_purge_queue_pending on storage_purge_queue (attempts, queued_at) where done_at is null;
alter table storage_purge_queue enable row level security;
revoke all on storage_purge_queue from public, anon, authenticated;

-- Compartiments dont les fichiers sont strictement personnels (premier dossier du chemin = identifiant du compte).
create or replace function _queue_personal_files(p_user uuid) returns integer
language plpgsql security definer set search_path = public as $$
declare v integer;
begin
  insert into storage_purge_queue (bucket, path, user_id)
    select o.bucket_id, o.name, p_user from storage.objects o
    where o.bucket_id in ('profile-documents', 'avatars', 'diplomas-private') and (storage.foldername(o.name))[1] = p_user::text
  on conflict (bucket, path) do nothing;
  get diagnostics v = row_count;
  return v;
end $$;

create or replace function _purge_on_anonymize() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.name = 'Compte supprimé' and old.name is distinct from new.name then
    perform _queue_personal_files(new.id);
  end if;
  return null;
end $$;
drop trigger if exists profiles_storage_purge_on_anonymize on profiles;
create trigger profiles_storage_purge_on_anonymize after update of name on profiles for each row execute function _purge_on_anonymize();

create or replace function storage_purge_pending(p_limit integer default 200) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', x.id, 'bucket', x.bucket, 'path', x.path) order by x.attempts, x.queued_at), '[]'::jsonb)
  from (select id, bucket, path, attempts, queued_at from storage_purge_queue where done_at is null order by attempts, queued_at limit least(greatest(coalesce(p_limit, 200), 1), 500)) x
$$;

create or replace function storage_purge_result(p_ids bigint[], p_error text default null) returns integer
language plpgsql security definer set search_path = public as $$
declare v integer;
begin
  if p_error is null then
    update storage_purge_queue set done_at = now(), last_error = null where id = any(p_ids) and done_at is null;
  else
    update storage_purge_queue set attempts = attempts + 1, last_error = left(p_error, 300) where id = any(p_ids) and done_at is null;
  end if;
  get diagnostics v = row_count;
  return v;
end $$;

create or replace function storage_purge_status() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not is_platform_staff() then raise exception 'Action non autorisée'; end if;
  return (select jsonb_build_object('pending', count(*) filter (where done_at is null), 'failed', count(*) filter (where done_at is null and attempts > 0), 'done', count(*) filter (where done_at is not null)) from storage_purge_queue);
end $$;

revoke all on function _queue_personal_files(uuid), _purge_on_anonymize(), storage_purge_pending(integer), storage_purge_result(bigint[], text), storage_purge_status() from public, anon, authenticated;
grant execute on function storage_purge_pending(integer), storage_purge_result(bigint[], text) to service_role;
grant execute on function storage_purge_status() to authenticated;

-- Rattrapage : comptes supprimés avant cette migration dont des fichiers personnels subsistent.
select _queue_personal_files(id) from profiles where name = 'Compte supprimé';
