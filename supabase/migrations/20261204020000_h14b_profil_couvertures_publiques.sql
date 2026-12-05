-- H14b PROFIL (F-022, F-035) : les trois couvertures d'un profil sont lisibles SANS compte (visiteur), selon la visibilité du profil.
-- Avant : profile_covers_get exigeait une connexion pour tout appel, donc un profil ouvert par un lien ou un QR avant la création d'un compte
-- s'affichait sans ses trois cadres. Désormais : sans connexion, seules les couvertures d'une personne PUBLIQUE (profile_visibility = 'public')
-- sont rendues ; « mes couvertures » (p_user nul) exige toujours une connexion. Aucune donnée écrite, aucune suppression.
-- Retour arrière : rejouer profile_covers_get depuis 20261117020100_s2_confidentialite_profil.sql et révoquer le droit d'exécution à anon.

create or replace function profile_covers_get(p_user uuid default null) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if p_user is null and auth.uid() is null then raise exception 'Connexion requise'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('slot', c.slot, 'path', c.path, 'kind', c.kind) order by c.slot)
                   from profile_covers c
                   where c.user_id = coalesce(p_user, auth.uid()) and profile_visible(c.user_id)
                     and not exists (select 1 from profiles s where s.id = c.user_id and coalesce(s.suspended, false))), '[]'::jsonb);
end $$;
revoke all on function profile_covers_get(uuid) from public;
grant execute on function profile_covers_get(uuid) to anon, authenticated;
