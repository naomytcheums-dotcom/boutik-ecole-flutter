-- Une annonce (concours, hackathon, bourse, appel à projets…) se dépose avec une image ou une vidéo (retour du 07/12/2026).
-- Additif : deux colonnes vides pour les annonces existantes, qui restent visibles telles quelles.
-- Le dépôt passe désormais par ann_publish : ann_save n'est plus appelable directement par l'application.
-- Retour arrière : grant execute on function ann_save(jsonb, uuid) to authenticated; drop function ann_publish(jsonb, text, text, uuid), ann_media(uuid[]);

alter table contest_announcements add column if not exists media_path text not null default '';
alter table contest_announcements add column if not exists media_kind text not null default '';

create or replace function ann_publish(p jsonb, p_path text, p_kind text, p_owner uuid default null) returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if auth.uid() is null then raise exception 'Connexion requise'; end if;
  if coalesce(p_kind, '') not in ('image', 'video') then raise exception 'Ajoutez une image ou une vidéo à l''annonce'; end if;
  if split_part(coalesce(p_path, ''), '/', 1) <> auth.uid()::text or length(p_path) > 300 then raise exception 'Fichier invalide : déposez-le d''abord dans votre dossier'; end if;
  v_id := ann_save(p, p_owner); -- mêmes droits, quotas et contrôles qu'avant
  update contest_announcements set media_path = p_path, media_kind = p_kind where id = v_id;
  return v_id;
end $$;

-- Médias des annonces que l'appelant a le droit de voir : publiées, les siennes, ou toutes pour l'équipe qui valide.
create or replace function ann_media(p_ids uuid[]) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_object_agg(a.id, jsonb_build_object('path', a.media_path, 'kind', a.media_kind)), '{}'::jsonb)
  from contest_announcements a
  where a.id = any(p_ids[1:200]) and a.media_path <> ''
    and (a.status = 'published' or a.poster_id = auth.uid() or (coalesce(current_role_name()::text, '') in ('admin', 'dept') and _dept_visible(a.poster_id)))
$$;

revoke all on function ann_publish(jsonb, text, text, uuid), ann_media(uuid[]) from public, anon;
grant execute on function ann_publish(jsonb, text, text, uuid) to authenticated;
grant execute on function ann_media(uuid[]) to anon, authenticated;
revoke execute on function ann_save(jsonb, uuid) from authenticated;
