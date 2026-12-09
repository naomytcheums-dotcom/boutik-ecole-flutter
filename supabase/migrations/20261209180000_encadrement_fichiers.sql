-- Additif : fichiers joints aux documents d'encadrement (en plus des liens).
-- Compartiment privé « supervision-files » ; dossier = identifiant de l'encadrement ; seuls l'enseignant et l'étudiant d'un encadrement accepté lisent et déposent.

alter table supervision_documents add column if not exists file_path text check (file_path is null or char_length(file_path) <= 300);
alter table supervision_documents add column if not exists file_name text check (file_name is null or char_length(file_name) <= 160);

grant execute on function _supervision_party(uuid) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('supervision-files', 'supervision-files', false, 15728640, array['image/jpeg', 'image/png', 'image/webp', 'application/pdf',
  'application/msword', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 'text/plain'])
on conflict (id) do nothing;

drop policy if exists "encadrement : lecture" on storage.objects;
create policy "encadrement : lecture" on storage.objects for select to authenticated
  using (bucket_id = 'supervision-files' and (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' and _supervision_party(((storage.foldername(name))[1])::uuid));
drop policy if exists "encadrement : depot" on storage.objects;
create policy "encadrement : depot" on storage.objects for insert to authenticated
  with check (bucket_id = 'supervision-files' and (storage.foldername(name))[1] ~ '^[0-9a-f-]{36}$' and _supervision_party(((storage.foldername(name))[1])::uuid));

drop function if exists supervision_document_add(uuid, text, text, text);
create or replace function supervision_document_add(p_sup uuid, p_title text, p_url text, p_note text, p_path text default null, p_file_name text default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; n int; t text := trim(coalesce(p_title, ''));
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  if char_length(t) < 2 then raise exception 'Titre requis'; end if;
  if p_path is not null and split_part(p_path, '/', 1) <> p_sup::text then raise exception 'Fichier étranger à cet encadrement'; end if;
  select coalesce(max(version), 0) + 1 into n from supervision_documents where supervision_id = p_sup and lower(title) = lower(t);
  insert into supervision_documents (supervision_id, author_id, title, version, url, note, file_path, file_name)
    values (p_sup, auth.uid(), t, n, left(coalesce(p_url, ''), 500), left(coalesce(p_note, ''), 1000), nullif(p_path, ''), nullif(left(coalesce(p_file_name, ''), 160), '')) returning id into v;
  return v;
end $$;
revoke all on function supervision_document_add(uuid, text, text, text, text, text) from public, anon;
grant execute on function supervision_document_add(uuid, text, text, text, text, text) to authenticated;

create or replace function supervision_documents_list(p_sup uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if not _supervision_party(p_sup) then raise exception 'Accès refusé à cet encadrement'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'title', d.title, 'version', d.version, 'url', d.url, 'note', d.note, 'file_path', d.file_path, 'file_name', d.file_name,
      'author', display_name(d.author_id), 'created_at', d.created_at,
      'comments', coalesce((select jsonb_agg(jsonb_build_object('author', display_name(c.author_id), 'body', c.body, 'created_at', c.created_at) order by c.created_at) from supervision_comments c where c.document_id = d.id), '[]'::jsonb))
    order by d.title, d.version desc) from supervision_documents d where d.supervision_id = p_sup), '[]'::jsonb);
end $$;
