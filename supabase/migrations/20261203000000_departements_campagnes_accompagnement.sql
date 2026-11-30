-- Corrige 20261201000000 : « _can_review_project » sert aussi à la validation des campagnes et de leurs jalons et au traitement des
-- demandes d'accompagnement ; en la limitant à l'administrateur, les départements ont perdu ces droits sans que ce soit demandé.
-- On rétablit la définition d'origine (20261120020000). La validation des PROJETS et innovations reste réservée à l'administrateur :
-- « review_project » refuse elle-même tout autre rôle.
-- Rejouable. Retour arrière : réappliquer _can_review_project de 20261201000000.

create or replace function _can_review_project(p_project uuid) returns boolean
language plpgsql stable security definer set search_path = public as $$
declare r text := coalesce(current_role_name()::text, ''); v_owner uuid;
begin
  if auth.uid() is null then return false; end if;
  if r = 'admin' then return true; end if;
  if r <> 'dept' then return false; end if;
  select owner_id into v_owner from projects where id = p_project;
  return v_owner is not null and _dept_sees(v_owner);
end $$;
revoke all on function _can_review_project(uuid) from public, anon, authenticated;
grant execute on function _can_review_project(uuid) to authenticated;
