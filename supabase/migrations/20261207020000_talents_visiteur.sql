-- Visiteur non connecté : découvrir des talents avant de créer un compte (mission du 07/12/2026, §14).
-- Additif : nouvelle fonction, talents_list et talents_search restent réservées aux comptes connectés.
-- Mêmes filtres de visibilité (étudiant vérifié, présent dans l'annuaire, non suspendu) et données minimales :
-- nom abrégé, filière, établissement, compétences, photo, couverture. Ni ville, ni CV, ni contact.
-- Retour arrière : drop function talents_public(int);
create or replace function talents_public(p_limit int default 12) returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'id', t.id, 'name', _short_name(t.name), 'name_full', false,
           'department', coalesce(t.department, ''), 'institution', coalesce(t.institution, ''), 'skills', coalesce(t.skills, ''),
           'avatar_url', t.avatar_url, 'certified', t.certification::text = 'approved',
           'cover_path', t.cover_path, 'cover_kind', t.cover_kind)
           order by (t.certification::text = 'approved') desc, t.created_at desc, t.id), '[]'::jsonb)
  from (
    select p.id, p.name, p.department, p.institution, p.skills, p.avatar_url, p.certification, p.cover_path, p.cover_kind, p.created_at
    from profiles p
    where p.role::text = 'student' and not coalesce(p.suspended, false) and not coalesce(p.is_test, false)
      and nullif(trim(coalesce(p.skills, '')), '') is not null
      and is_verified_student(p.id) and profile_in_directory(p.id) and _talent_visible(p.id)
    order by (p.certification::text = 'approved') desc, p.created_at desc, p.id
    limit least(greatest(coalesce(p_limit, 12), 1), 24)
  ) t
$$;
revoke all on function talents_public(int) from public;
grant execute on function talents_public(int) to anon, authenticated;
