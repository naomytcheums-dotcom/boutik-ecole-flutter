begin;
-- Essai de sécurité (annulé à la fin) : offres, demandes, carnet de l'enseignant et statistiques de département.
-- On crée 2 enseignants approuvés et 1 simple étudiant, puis on vérifie que chaque action interdite est refusée.
do $$
declare ta uuid; tb uuid; st uuid; oa uuid; rq uuid; rep text := ''; r jsonb; d uuid;
  procedure_ok boolean;
begin
  select id into ta from profiles order by created_at limit 1;
  select id into tb from profiles where id <> ta order by created_at limit 1;
  select id into st from profiles where id not in (ta, tb) order by created_at limit 1;
  select id into d from departments limit 1;
  insert into teacher_profiles (user_id, status, institution, department) values (ta, 'approved', 'Univ essai', 'Dept essai') on conflict (user_id) do update set status = 'approved';
  insert into teacher_profiles (user_id, status, institution, department) values (tb, 'approved', 'Univ essai', 'Dept essai') on conflict (user_id) do update set status = 'approved';
  delete from teacher_profiles where user_id = st;

  -- A crée une offre
  perform set_config('request.jwt.claims', json_build_object('sub', ta, 'role', 'authenticated')::text, true);
  set local role authenticated;
  oa := teacher_offer_save(null, '{"kind":"mentoring","title":"Mentorat essai","price_fcfa":"15 000"}'::jsonb);
  rep := rep || 'A offre créée ok; ';
  perform teacher_note_save(null, '{"title":"Idée secrète","body":"x"}'::jsonb);

  -- B (autre enseignant) : ne peut ni lire ni décider ni fermer l'offre de A, ni lire le carnet de A
  perform set_config('request.jwt.claims', json_build_object('sub', tb, 'role', 'authenticated')::text, true);
  begin perform teacher_offer_request(oa, 'je veux'); rep := rep || 'B demande ok (normal); ';
  exception when others then rep := rep || 'ERREUR B demande: ' || sqlerrm || '; '; end;
  begin perform teacher_offer_requests_list(oa); rep := rep || 'FAILLE: B lit les demandes de A; ';
  exception when others then rep := rep || 'ok B refusé lecture demandes; '; end;
  begin
    select id into rq from teacher_offer_requests where offer_id = oa limit 1;
    perform teacher_offer_request_decide(rq, true); rep := rep || 'FAILLE: B décide; ';
  exception when others then rep := rep || 'ok B refusé décision; '; end;
  perform teacher_offer_close(oa);
  r := teacher_offers_mine();
  if jsonb_array_length(r) <> 0 then rep := rep || 'FAILLE: B voit les offres de A; '; else rep := rep || 'ok B ne voit pas les offres de A; '; end if;
  r := teacher_notes_mine();
  if jsonb_array_length(r) <> 0 then rep := rep || 'FAILLE: B voit le carnet de A; '; else rep := rep || 'ok carnet privé; '; end if;
  begin perform teacher_offer_save(oa, '{"title":"Piraté"}'::jsonb); rep := rep || 'FAILLE: B modifie offre de A; ';
  exception when others then rep := rep || 'ok B refusé modification; '; end;
  reset role;
  if (select status from teacher_offers where id = oa) <> 'published' then rep := rep || 'FAILLE: B ferme l''offre de A; '; else rep := rep || 'ok B ne ferme pas l''offre de A; '; end if;
  set local role authenticated;
  begin perform dept_posts_stats(d); rep := rep || 'FAILLE: stats département accessibles à un enseignant sans rôle; ';
  exception when others then rep := rep || 'ok stats département refusées; '; end;

  -- Étudiant non enseignant : ne peut ni publier d'offre ni écrire dans un carnet
  perform set_config('request.jwt.claims', json_build_object('sub', st, 'role', 'authenticated')::text, true);
  begin perform teacher_offer_save(null, '{"kind":"expertise","title":"Faux"}'::jsonb); rep := rep || 'FAILLE: étudiant publie une offre; ';
  exception when others then rep := rep || 'ok étudiant refusé offre; '; end;
  begin perform teacher_note_save(null, '{"title":"Faux"}'::jsonb); rep := rep || 'FAILLE: étudiant écrit un carnet; ';
  exception when others then rep := rep || 'ok étudiant refusé carnet; '; end;
  begin perform teacher_offer_request(oa, 'bonjour'); rep := rep || 'ok étudiant peut demander; ';
  exception when others then rep := rep || 'ERREUR étudiant demande: ' || sqlerrm || '; '; end;
  begin perform teacher_offer_request(oa, 'bonjour'); rep := rep || 'FAILLE: double demande; ';
  exception when others then rep := rep || 'ok double demande refusée; '; end;
  begin if (select count(*) from teacher_offers) > 0 then rep := rep || 'FAILLE: lecture directe de la table; '; end if;
  exception when others then rep := rep || 'ok lecture directe refusée; '; end;

  raise exception '%', rep;
end $$;
rollback;
