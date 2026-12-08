-- Un besoin n'est mis en ligne qu'avec au moins une image ou une vidéo (la règle n'existait que dans l'application).
-- Contrôle à la première mise en ligne seulement (brouillon → publié) : les besoins déjà publiés restent en ligne et modifiables.
-- À appliquer en même temps que la mise en ligne de l'application, qui enregistre d'abord le brouillon, puis les fichiers, puis publie.
-- Retour arrière : drop trigger trg_need_media_required on missions; drop function _need_media_required();
create or replace function _need_media_required() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if new.kind = 'besoin' and new.status = 'published' and (tg_op = 'INSERT' or old.status = 'draft')
     and not exists (select 1 from need_media m where m.mission_id = new.id and m.removed_at is null and m.kind in ('image', 'video')) then
    raise exception 'Ajoutez au moins une image ou une vidéo avant de publier ce besoin';
  end if;
  return new;
end $$;
revoke all on function _need_media_required() from public, anon, authenticated;
drop trigger if exists trg_need_media_required on missions;
create trigger trg_need_media_required before insert or update of status on missions for each row execute function _need_media_required();
