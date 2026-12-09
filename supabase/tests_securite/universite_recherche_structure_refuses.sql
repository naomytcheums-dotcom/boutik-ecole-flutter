begin;
-- Essai de sécurité (annulé) : un simple enseignant de l'université ne peut ni chercher des comptes ni ajouter une structure ; un gestionnaire peut (rang 5), sans doublon ni niveau inconnu.
do $$
declare u uuid; g uuid; i uuid; rep text := '';
begin
  select id into u from profiles order by created_at limit 1;
  select id into g from profiles where id <> u order by created_at limit 1;
  insert into institutions (name, kind, status, level, account_status) values ('Université essai', 'universite_etat', 'verified', 'universite', 'verified') returning id into i;
  delete from inst_members where user_id in (u, g) and institution_id = i;
  insert into inst_members (institution_id, user_id, role, granted_by) values (i, g, 'manager', g);
  insert into inst_members (institution_id, user_id, role, granted_by) values (i, u, 'teacher', g);

  perform set_config('request.jwt.claims', json_build_object('sub', u, 'role', 'authenticated')::text, true);
  set local role authenticated;
  begin perform inst_user_find(i, 'abc'); rep := rep || 'FAILLE: recherche sans rôle; '; exception when others then rep := rep || 'ok sans rôle: recherche refusée; '; end;
  begin perform inst_unit_add(i, 'Faculté piratée', 'faculte'); rep := rep || 'FAILLE: ajout sans rôle; '; exception when others then rep := rep || 'ok sans rôle: ajout refusé; '; end;

  perform set_config('request.jwt.claims', json_build_object('sub', g, 'role', 'authenticated')::text, true);
  begin perform inst_user_find(i, 'abc'); rep := rep || 'ok gestionnaire: recherche permise; '; exception when others then rep := rep || 'ERREUR gestionnaire recherche: ' || sqlerrm || '; '; end;
  begin perform inst_unit_add(i, 'Faculté des sciences', 'faculte'); rep := rep || 'ok gestionnaire ajoute; '; exception when others then rep := rep || 'ERREUR gestionnaire ajout: ' || sqlerrm || '; '; end;
  begin perform inst_unit_add(i, 'Faculté des sciences', 'faculte'); rep := rep || 'FAILLE: doublon; '; exception when others then rep := rep || 'ok doublon refusé; '; end;
  begin perform inst_unit_add(i, 'Autre', 'ministere'); rep := rep || 'FAILLE: niveau inconnu; '; exception when others then rep := rep || 'ok niveau refusé; '; end;
  raise exception '%', rep;
end $$;
rollback;
