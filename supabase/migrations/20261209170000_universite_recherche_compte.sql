-- Additif : recherche d'un compte pour lui attribuer un rôle dans une université.
-- Réservé aux responsables (rang 5 et plus) ; au moins 3 caractères ; 8 résultats au plus ; l'adresse e-mail n'est renvoyée que masquée.
create or replace function inst_user_find(p_inst uuid, p_query text) returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare q text := lower(trim(coalesce(p_query, ''))); mine text := _inst_role(p_inst);
begin
  if mine is null or _inst_rank(mine) < 5 then raise exception 'Recherche réservée aux responsables de l''université'; end if;
  if char_length(q) < 3 then raise exception 'Saisissez au moins 3 caractères'; end if;
  return coalesce((select jsonb_agg(jsonb_build_object('id', s.id, 'name', s.name, 'hint', s.hint)) from (
    select p.id, p.name, left(split_part(p.email, '@', 1), 2) || '***@' || split_part(p.email, '@', 2) as hint
    from profiles p
    where not coalesce(p.suspended, false) and (lower(p.name) like '%' || q || '%' or lower(p.email) = q)
    order by p.name limit 8) s), '[]'::jsonb);
end $$;
revoke all on function inst_user_find(uuid, text) from public, anon;
grant execute on function inst_user_find(uuid, text) to authenticated;

-- Facultés, écoles et instituts rattachés à l'université (niveau inférieur). Gérés par les responsables de l'université parente.
create or replace function inst_unit_add(p_inst uuid, p_name text, p_level text) returns uuid
language plpgsql security definer set search_path = public as $$
declare v uuid; n text := trim(coalesce(p_name, ''));
begin
  if not _inst_has(p_inst, array['admin', 'head', 'manager']) then raise exception 'Réservé aux gestionnaires de l''université'; end if;
  if p_level not in ('faculte', 'ecole', 'institut') then raise exception 'Niveau inconnu'; end if;
  if char_length(n) < 3 then raise exception 'Nom trop court (3 caractères au moins)'; end if;
  if exists (select 1 from institutions where parent_id = p_inst and lower(name) = lower(n)) then raise exception 'Cette structure existe déjà'; end if;
  insert into institutions (name, kind, status, proposed_by, reviewed_by, reviewed_at, parent_id, level, account_status)
    values (n, 'autre', 'verified', auth.uid(), auth.uid(), now(), p_inst, p_level, 'verified') returning id into v;
  perform _inst_log(p_inst, 'structure_ajoutee', v::text, jsonb_build_object('name', n, 'level', p_level));
  return v;
end $$;
revoke all on function inst_unit_add(uuid, text, text) from public, anon;
grant execute on function inst_unit_add(uuid, text, text) to authenticated;

create or replace function inst_structure(p_inst uuid) returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  if _inst_role(p_inst) is null then raise exception 'Accès refusé'; end if;
  return jsonb_build_object(
    'departments', coalesce((select jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'status', d.status) order by d.name) from departments d where d.institution_id = p_inst), '[]'::jsonb),
    'units', coalesce((select jsonb_agg(jsonb_build_object('id', u.id, 'name', u.name, 'level', u.level) order by u.name) from institutions u where u.parent_id = p_inst), '[]'::jsonb),
    'members', coalesce((select jsonb_agg(jsonb_build_object('id', m.id, 'user_id', m.user_id, 'name', display_name(m.user_id), 'role', m.role, 'scope_id', m.scope_id, 'granted_at', m.granted_at) order by _inst_rank(m.role) desc, m.granted_at)
      from inst_members m where m.institution_id = p_inst and m.revoked_at is null and _inst_rank(_inst_role(p_inst)) >= 5), '[]'::jsonb));
end $$;
