-- Droits et circuits : université, département, enseignant (migrations 202612100…). Base jetable uniquement (voir replay.sh).
set client_min_messages = notice;

create temp table ids (k text primary key, v uuid);
grant select on ids to authenticated, anon;
create function pg_temp.id(k text) returns uuid language sql as $$ select v from ids where ids.k = id.k $$;
create function pg_temp.act(k text) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(pg_temp.id(k)::text, ''), false);
  perform set_config('request.jwt.claim.role', case when k = '' then 'anon' else 'authenticated' end, false);
end $$;
create function pg_temp.ok(label text, cond boolean, detail text default '') returns void language plpgsql as $$
begin
  if coalesce(cond, false) then raise notice 'OK %', label; else raise notice 'ECHEC % %', label, detail; end if;
end $$;
create function pg_temp.refus(label text, q text) returns void language plpgsql as $$
begin
  execute q;
  raise notice 'ECHEC % (accepté)', label;
exception when others then raise notice 'OK % : %', label, left(sqlerrm, 90);
end $$;

-- ------------------------------------------------------------------ données
set session_replication_role = replica;
insert into ids select k, gen_random_uuid() from unnest(array['admin', 'univ', 'univb', 'inconnu', 'chef', 'chef2', 'etu', 'etu2', 'prof', 'prof2', 'entreprise', 'direction', 'support', 'inst', 'instb', 'dept', 'dept2']) k;
insert into institutions (id, name, status, account_status, public_page) values (pg_temp.id('inst'), 'Université Essai', 'verified', 'verified', true), (pg_temp.id('instb'), 'Université Autre', 'verified', 'verified', true);
insert into departments (id, institution_id, name, status, public_page) values (pg_temp.id('dept'), pg_temp.id('inst'), 'Génie informatique', 'verified', true), (pg_temp.id('dept2'), pg_temp.id('instb'), 'Génie civil', 'verified', true);
insert into auth.users (id, email) select v, k || '@essai.cm' from ids where k not in ('inst', 'instb', 'dept', 'dept2');
insert into profiles (id, name, email, role, institution_id, department_id)
select pg_temp.id(x.k), x.n, x.k || '@essai.cm', x.r::app_role, case when x.i = '' then null else pg_temp.id(x.i) end, case when x.d = '' then null else pg_temp.id(x.d) end
from (values ('admin', 'Ada Admin', 'admin', '', ''), ('univ', 'Ulysse Univ', 'client', '', ''), ('univb', 'Ursule Autre', 'client', '', ''), ('inconnu', 'Zoe Inconnue', 'client', '', ''),
  ('chef', 'Chef Info', 'dept', 'inst', 'dept'), ('chef2', 'Chef Civil', 'dept', 'instb', 'dept2'), ('etu', 'Eve Etu', 'student', 'inst', 'dept'), ('etu2', 'Marc Etu', 'student', 'instb', 'dept2'),
  ('prof', 'Paul Prof', 'client', 'inst', 'dept'), ('prof2', 'Pia Prof', 'client', 'instb', 'dept2'), ('entreprise', 'Chantiers SA', 'company', '', ''), ('direction', 'Dora Direction', 'direction', 'inst', ''), ('support', 'Sam Support', 'support', '', '')) x(k, n, r, i, d);
insert into admin_team_members (user_id, team_code, permissions) values (pg_temp.id('support'), 'support', array['support.tickets']);
insert into storage.objects (bucket_id, name) values ('inst-proofs', pg_temp.id('univ') || '/piece.pdf');
insert into department_accounts (user_id, department_id) values (pg_temp.id('chef'), pg_temp.id('dept')), (pg_temp.id('chef2'), pg_temp.id('dept2'));
insert into inst_members (institution_id, user_id, role) values (pg_temp.id('inst'), pg_temp.id('univ'), 'admin'), (pg_temp.id('instb'), pg_temp.id('univb'), 'admin');
insert into teacher_profiles (user_id, status, institution, department, grade) values (pg_temp.id('prof'), 'approved', 'Université Essai', 'Génie informatique', 'Docteur'), (pg_temp.id('prof2'), 'approved', 'Université Autre', 'Génie civil', '');
insert into company_profiles (owner_id, company_name, status, sector, city, phone, contact_name) values (pg_temp.id('entreprise'), 'Chantiers SA', 'approved', 'BTP', 'Douala', '699000000', 'M');
set session_replication_role = origin;
grant select, insert on storage.objects to authenticated, anon;

-- ------------------------------------------------------------------ université
set role authenticated;
select pg_temp.act('univ');
select pg_temp.ok('université : le département du chef est reconnu', (select jsonb_array_length(inst_structure(pg_temp.id('inst'))->'departments')) = 1);
select pg_temp.ok('recherche : e-mail exact d’un compte quelconque', jsonb_array_length(inst_user_find(pg_temp.id('inst'), 'inconnu@essai.cm')) = 1);
select pg_temp.ok('recherche : un nom étranger à l’université ne remonte pas', jsonb_array_length(inst_user_find(pg_temp.id('inst'), 'Zoe')) = 0);
select pg_temp.ok('recherche : un nom de son université remonte', jsonb_array_length(inst_user_find(pg_temp.id('inst'), 'Eve')) = 1);
select pg_temp.refus('recherche dans une autre université', format('select inst_user_find(%L, ''Marc'')', pg_temp.id('instb')));
select inst_program_save(pg_temp.id('inst'), null, jsonb_build_object('name', 'Réseaux', 'level', 'Licence', 'department_id', pg_temp.id('dept')));
select pg_temp.ok('filière enregistrée et publique', inst_public_get(pg_temp.id('inst'))->'programs'->0->>'name' = 'Réseaux');
select pg_temp.refus('filière sur le département d’une autre université', format('select inst_program_save(%L, null, %L)', pg_temp.id('inst'), jsonb_build_object('name', 'Pirate', 'department_id', pg_temp.id('dept2'))));
select pg_temp.refus('filière dans une autre université', format('select inst_program_save(%L, null, ''{"name":"Pirate"}'')', pg_temp.id('instb')));
select pg_temp.refus('logo d’un autre dossier', format('select inst_update(%L, %L)', pg_temp.id('inst'), jsonb_build_object('logo_path', pg_temp.id('instb') || '/x.png')));
select inst_update(pg_temp.id('inst'), '{"history":"Fondée pour l’essai","mission":"Former"}');
select pg_temp.ok('historique et mission publiés', inst_public_get(pg_temp.id('inst'))->>'history' like 'Fondée%');
insert into storage.objects (bucket_id, name) values ('inst-logos', pg_temp.id('inst') || '/logo.png');
select pg_temp.refus('déposer un logo chez une autre université', format('insert into storage.objects (bucket_id, name) values (''inst-logos'', %L)', pg_temp.id('instb') || '/logo.png'));
select inst_partnership_propose(pg_temp.id('inst'), pg_temp.id('instb'), '', 'research', 'Recherche commune');
select pg_temp.ok('collaboration : l’émetteur ne peut pas s’accepter', (inst_partnerships_list(pg_temp.id('inst'))->0->>'can_decide')::boolean = false);
select pg_temp.refus('collaboration acceptée par l’émetteur', format('select inst_partnership_decide(%L, ''accept'')', (select inst_partnerships_list(pg_temp.id('inst'))->0->>'id')));
select pg_temp.act('univb');
select inst_partnership_decide((inst_partnerships_list(pg_temp.id('instb'))->0->>'id')::uuid, 'accept');
select pg_temp.ok('collaboration active visible des deux côtés', jsonb_array_length(inst_public_get(pg_temp.id('instb'))->'partnerships') = 1 and jsonb_array_length(inst_public_get(pg_temp.id('inst'))->'partnerships') = 1);
select pg_temp.act('univ');
select inst_post_save(pg_temp.id('inst'), null, '{"kind":"opportunity","title":"Bourses ouvertes","body":"Texte"}', true);
select pg_temp.ok('rubrique opportunités publiée', inst_public_get(pg_temp.id('inst'))->'posts' @> '[{"kind":"opportunity"}]');
select pg_temp.ok('statistiques calculées pour son université', inst_stats(pg_temp.id('inst')) is not null);
select pg_temp.refus('statistiques d’une autre université', format('select inst_stats(%L)', pg_temp.id('instb')));
select pg_temp.act('univb');
select pg_temp.refus('une autre université lit mes publications', format('select inst_posts_manage(%L)', pg_temp.id('inst')));
select pg_temp.refus('un responsable d’université ne suspend pas', format('select inst_suspend(%L, true, ''motif'')', pg_temp.id('inst')));

-- ------------------------------------------------------------------ département
select pg_temp.act('chef');
select dept_post_save(pg_temp.id('dept'), null, '{"kind":"official","title":"Communiqué de rentrée","body":"Texte"}', true);
select pg_temp.ok('communiqué officiel : en attente, invisible du public', dept_posts_manage(pg_temp.id('dept'))->0->>'status' = 'pending' and jsonb_array_length(dept_page_public(pg_temp.id('dept'))->'posts') = 0);
select pg_temp.refus('le chef valide son propre communiqué officiel', format('select dept_post_review(%L, ''validate'')', dept_posts_manage(pg_temp.id('dept'))->0->>'id'));
select pg_temp.act('univb');
select pg_temp.refus('une autre université lit les communiqués en attente', format('select inst_dept_posts_pending(%L)', pg_temp.id('inst')));
select pg_temp.act('univ');
select dept_post_review((inst_dept_posts_pending(pg_temp.id('inst'))->0->>'id')::uuid, 'validate');
select pg_temp.ok('communiqué validé par l’université, avec la mention', dept_page_public(pg_temp.id('dept'))->'posts'->0->>'validated_by' = 'Université Essai');
reset role;
select pg_temp.ok('publication présente dans le réseau social commun', (select count(*) from posts where body like 'Département Génie informatique%' and status = 'published') = 1);
set role authenticated;
select pg_temp.act('chef');
select dept_post_save(pg_temp.id('dept'), null, '{"kind":"news","title":"Interne au département","audience":"department"}', true);
select pg_temp.act('etu');
select pg_temp.ok('portée « département » : visible du membre', dept_page_public(pg_temp.id('dept'))->'posts' @> '[{"title":"Interne au département"}]');
select pg_temp.act('etu2');
select pg_temp.ok('portée « département » : invisible ailleurs', not (dept_page_public(pg_temp.id('dept'))->'posts' @> '[{"title":"Interne au département"}]'));
reset role;
select pg_temp.ok('contenu restreint absent du réseau social', (select count(*) from posts where body like '%Interne au département%') = 0);
set role authenticated;
select pg_temp.refus('le chef d’un autre département publie ici', format('select dept_post_save(%L, null, ''{"title":"Intrus"}'', true)', pg_temp.id('dept')));
select pg_temp.act('chef2');
select pg_temp.refus('le chef d’un autre département publie ici (chef)', format('select dept_post_save(%L, null, ''{"title":"Intrus"}'', true)', pg_temp.id('dept')));
select pg_temp.refus('image restreinte refusée', format('select dept_post_save(%L, null, %L, false)', pg_temp.id('dept2'), jsonb_build_object('title', 'Essai', 'audience', 'department', 'media', jsonb_build_array(jsonb_build_object('path', pg_temp.id('chef2') || '/a.jpg', 'kind', 'image')))));
select pg_temp.refus('image d’une autre personne', format('select dept_post_save(%L, null, %L, false)', pg_temp.id('dept2'), jsonb_build_object('title', 'Essai', 'media', jsonb_build_array(jsonb_build_object('path', pg_temp.id('chef') || '/a.jpg', 'kind', 'image')))));
select pg_temp.act('chef');
select dept_contributor_set(pg_temp.id('dept'), pg_temp.id('etu'), true);
select dept_contributor_rights_set(pg_temp.id('dept'), pg_temp.id('etu'), array['event'], false);
select pg_temp.act('etu');
select pg_temp.refus('contributeur : type non autorisé', format('select dept_post_save(%L, null, ''{"kind":"news","title":"Hors droits"}'', true)', pg_temp.id('dept')));
select pg_temp.refus('contributeur : fichiers non autorisés', format('select dept_post_save(%L, null, %L, true)', pg_temp.id('dept'), jsonb_build_object('kind', 'event', 'title', 'Avec fichier', 'attachments', jsonb_build_array(jsonb_build_object('path', pg_temp.id('dept') || '/a.pdf', 'name', 'a.pdf')))));
select dept_post_save(pg_temp.id('dept'), null, '{"kind":"event","title":"Journée portes ouvertes"}', true);
select pg_temp.ok('contributeur : sa publication reste en attente', dept_posts_manage(pg_temp.id('dept'))->0->>'status' = 'pending');
select pg_temp.act('chef');
select dept_post_save(pg_temp.id('dept'), null, jsonb_build_object('title', 'Document interne', 'audience', 'department', 'attachments', jsonb_build_array(jsonb_build_object('path', pg_temp.id('dept') || '/notes.pdf', 'name', 'notes.pdf'))), true);
insert into storage.objects (bucket_id, name) values ('dept-files', pg_temp.id('dept') || '/notes.pdf');
select pg_temp.act('etu');
select pg_temp.ok('document interne lisible par un membre', (select count(*) from storage.objects where bucket_id = 'dept-files') = 1);
select pg_temp.act('etu2');
select pg_temp.ok('document interne illisible ailleurs', (select count(*) from storage.objects where bucket_id = 'dept-files') = 0);
select pg_temp.refus('déposer un document chez un autre département', format('insert into storage.objects (bucket_id, name) values (''dept-files'', %L)', pg_temp.id('dept') || '/x.pdf'));
select dept_follow(pg_temp.id('dept'), true);
select pg_temp.ok('suivi enregistré', (dept_page_public(pg_temp.id('dept'))->>'following')::boolean);
select pg_temp.ok('recherche des départements', jsonb_array_length(dept_search('informatique')) = 1);

-- circuit des projets d'innovation
select pg_temp.act('etu');
select dept_innovation_submit(null, 'Capteur solaire', 'Un capteur d’humidité alimenté par le soleil.');
select pg_temp.refus('l’étudiant décide de son propre projet', format('select dept_innovation_decide(%L, ''approved'')', dept_innovations_list()->0->>'id'));
select pg_temp.act('chef2');
select pg_temp.ok('un autre département ne voit pas le projet', jsonb_array_length(dept_innovations_inbox()) = 0);
select pg_temp.act('direction');
select pg_temp.ok('la direction ne voit rien avant transmission', jsonb_array_length(dept_innovations_inbox()) = 0);
select pg_temp.act('chef');
select dept_innovation_decide((dept_innovations_inbox()->0->>'id')::uuid, 'approved');
select dept_innovation_decide((dept_innovations_inbox()->0->>'id')::uuid, 'forwarded');
select pg_temp.act('direction');
select dept_innovation_decide((dept_innovations_inbox()->0->>'id')::uuid, 'direction_accepted');
select pg_temp.ok('circuit complet jusqu’à la direction', dept_innovations_inbox()->0->>'status' = 'direction_accepted');

-- ------------------------------------------------------------------ enseignant et étudiant
select pg_temp.act('prof');
select teacher_topic_save(null, '{"title":"Sécurité des réseaux","kind":"memoire"}');
select teacher_resource_save(null, '{"title":"Cours réservé","visibility":"students"}');
select teacher_resource_save(null, '{"title":"Brouillon privé","visibility":"private"}');
select pg_temp.act('etu');
select pg_temp.ok('l’étudiant voit les sujets ouverts', jsonb_array_length(teacher_topics_open(pg_temp.id('prof'))) = 1);
select pg_temp.ok('ressource réservée cachée avant encadrement', jsonb_array_length(teacher_resources_visible(pg_temp.id('prof'))) = 0);
select supervision_request(pg_temp.id('prof'), 'Sécurité des réseaux');
select pg_temp.act('prof');
select supervision_respond((supervision_list()->0->>'id')::uuid, true);
reset role;
insert into ids select 'sup', id from supervisions where student_id = pg_temp.id('etu');
set role authenticated;
select pg_temp.act('etu');
select pg_temp.ok('ressource réservée visible après acceptation', jsonb_array_length(teacher_resources_visible(pg_temp.id('prof'))) = 1);
select supervision_meeting_propose(pg_temp.id('sup'), now() + interval '2 days', 'Bureau 3', 'Plan');
select supervision_document_add(pg_temp.id('sup'), 'Mémoire', '', 'v1');
select pg_temp.ok('l’étudiant lit ses réunions et documents', jsonb_array_length(supervision_meetings_list(pg_temp.id('sup'))) = 1 and jsonb_array_length(supervision_documents_list(pg_temp.id('sup'))) = 1);
select pg_temp.act('etu2');
select pg_temp.refus('un autre étudiant lit les documents', format('select supervision_documents_list(%L)', pg_temp.id('sup')));
select pg_temp.refus('un autre étudiant lit les réunions', format('select supervision_meetings_list(%L)', pg_temp.id('sup')));
select pg_temp.refus('un autre étudiant dépose un fichier', format('insert into storage.objects (bucket_id, name) values (''supervision-files'', %L)', pg_temp.id('sup') || '/x.pdf'));
select pg_temp.act('prof');
select evaluation_save(pg_temp.id('sup'), 'Mi-parcours', '[{"label":"Rédaction","score":14,"max":20}]', 'Bien', false);
select evaluation_save(pg_temp.id('sup'), 'Final', '[{"label":"Soutenance","score":15,"max":20}]', '', true);
select pg_temp.refus('note au-dessus du maximum', format('select evaluation_save(%L, ''Faux'', ''[{"label":"a","score":30,"max":20}]'', '''', false)', pg_temp.id('sup')));
select pg_temp.act('etu');
select pg_temp.ok('l’étudiant ne voit que l’évaluation partagée', jsonb_array_length(evaluations_list(pg_temp.id('sup'))) = 1);
select pg_temp.act('prof2');
select pg_temp.refus('un autre enseignant lit les évaluations', format('select evaluations_list(%L)', pg_temp.id('sup')));

-- soutenance et jury
select pg_temp.act('prof');
select defense_save(null, pg_temp.id('sup'), jsonb_build_object('title', 'Soutenance Eve', 'scheduled_at', now() + interval '10 days'));
select defense_jury_invite((defenses_mine()->0->>'id')::uuid, pg_temp.id('prof2'), 'president');
select pg_temp.act('prof2');
select defense_jury_respond((defenses_mine()->0->>'id')::uuid, true);
select defense_score((defenses_mine()->0->>'id')::uuid, 16, 'Solide');
select pg_temp.act('etu');
select pg_temp.ok('résultat caché avant publication', defenses_mine()->0->>'average' is null and defenses_mine()->0->'jury'->0->>'score' is null);
select pg_temp.act('prof');
select defense_save((defenses_mine()->0->>'id')::uuid, null, '{"status":"held","result_published":true}');
select pg_temp.act('etu');
select pg_temp.ok('résultat visible après publication', (defenses_mine()->0->>'average')::numeric = 16);
select pg_temp.act('etu2');
select pg_temp.ok('un autre étudiant ne voit aucune soutenance', jsonb_array_length(defenses_mine()) = 0);

-- offres, séances, prestation
select pg_temp.act('prof');
select teacher_offer_save(null, '{"kind":"mentoring","title":"Mentorat réseaux"}');
select teacher_session_add((teacher_offers_mine()->0->>'id')::uuid, now() + interval '3 days', 'En ligne', 1);
reset role;
insert into ids select 'offre', id from teacher_offers limit 1;
insert into ids select 'seance', id from teacher_sessions limit 1;
set role authenticated;
select pg_temp.act('etu');
select pg_temp.refus('inscription au mentorat sans acceptation', format('select teacher_session_register(%L, true)', pg_temp.id('seance')));
select teacher_offer_request(pg_temp.id('offre'), 'Bonjour');
select pg_temp.act('prof');
select teacher_offer_request_decide((teacher_offer_requests_list(pg_temp.id('offre'))->0->>'id')::uuid, true);
select pg_temp.act('etu');
select teacher_session_register(pg_temp.id('seance'), true);
select pg_temp.refus('le demandeur marque la prestation livrée', format('select teacher_mission_update(%L, ''delivered'', '''')', teacher_missions_mine()->0->>'id'));
select pg_temp.act('prof');
select teacher_mission_update((teacher_missions_mine()->0->>'id')::uuid, 'delivered', 'Fait');
select pg_temp.act('etu');
select teacher_mission_update((teacher_missions_mine()->0->>'id')::uuid, 'closed', '');
select pg_temp.ok('prestation clôturée par le demandeur', teacher_missions_mine()->0->>'progress' = 'closed');
select pg_temp.ok('agenda de l’étudiant', jsonb_array_length(teacher_agenda()) >= 2);

-- recherche, collaborations, carnet, profil
select pg_temp.act('prof');
select teacher_publication_save(null, '{"title":"Étude publique","year":"2026","visibility":"public"}');
select teacher_publication_save(null, '{"title":"Étude privée","visibility":"private"}');
select teacher_prototype_save(null, '{"title":"Boîtier","entry":"Premier essai"}');
select teacher_expertise_save(null, '{"domain":"Réseaux"}');
select pg_temp.ok('profil public : seulement le public', jsonb_array_length(teacher_profile_extras(pg_temp.id('prof'))->'publications') = 1 and jsonb_array_length(teacher_profile_extras(pg_temp.id('prof'))->'prototypes') = 0);
select pg_temp.ok('tableau de bord calculé', (teacher_dashboard()->>'publications')::int = 2);
select teacher_partner_propose(pg_temp.id('entreprise'), 'Étude de réseau', '');
select pg_temp.refus('l’émetteur accepte sa propre proposition', format('select teacher_partner_decide(%L, ''accept'')', teacher_partners_mine()->0->>'id'));
select pg_temp.act('entreprise');
select teacher_partner_decide((teacher_partners_mine()->0->>'id')::uuid, 'accept');
select pg_temp.ok('collaboration acceptée', teacher_partners_mine()->0->>'status' = 'accepted');
select pg_temp.act('etu');
select pg_temp.refus('un étudiant propose comme partenaire', format('select teacher_partner_propose(%L, ''Essai'', '''')', pg_temp.id('prof')));
select pg_temp.refus('un étudiant ouvre le laboratoire', 'select teacher_lab_mine()');
select pg_temp.act('prof');
select teacher_note_save(null, '{"kind":"invention","title":"Antenne pliable","body":"Version une"}');
select teacher_note_save((teacher_notes_mine()->0->>'id')::uuid, '{"kind":"invention","title":"Antenne pliable","body":"Version deux"}');
reset role;
insert into ids select 'note', id from teacher_notebook limit 1;
set role authenticated;
select pg_temp.ok('deux versions conservées', jsonb_array_length(teacher_note_detail(pg_temp.id('note'))->'versions') = 2);
select pg_temp.act('prof2');
select pg_temp.refus('un collègue lit la note', format('select teacher_note_detail(%L)', pg_temp.id('note')));
select pg_temp.refus('un collègue dépose une preuve', format('insert into storage.objects (bucket_id, name) values (''teacher-proofs'', %L)', pg_temp.id('note') || '/p.pdf'));
select pg_temp.act('prof');
select teacher_note_coauthor_set(pg_temp.id('note'), 'prof2@essai.cm', null, true);
select pg_temp.act('prof2');
select pg_temp.ok('le coauteur lit la note', teacher_note_detail(pg_temp.id('note'))->>'title' = 'Antenne pliable');
select pg_temp.refus('table du carnet fermée en direct', 'select * from teacher_notebook');
select pg_temp.refus('table des innovations fermée en direct', 'select * from dept_innovations');

-- visiteur non connecté
reset role;
select pg_temp.act('');
set role anon;
select pg_temp.ok('visiteur : page université visible', inst_public_get(pg_temp.id('inst')) is not null);
select pg_temp.ok('visiteur : pas de contenu restreint', not (dept_page_public(pg_temp.id('dept'))->'posts' @> '[{"title":"Interne au département"}]'));
select pg_temp.refus('visiteur : recherche de comptes', format('select inst_user_find(%L, ''Eve'')', pg_temp.id('inst')));
select pg_temp.refus('visiteur : tableau de bord enseignant', 'select teacher_dashboard()');

-- agent sans la permission « établissements »
reset role;
set role authenticated;
select pg_temp.act('support');
select pg_temp.ok('agent Support : aucun justificatif d’université lisible', (select count(*) from storage.objects where bucket_id = 'inst-proofs') = 0);
select pg_temp.refus('agent Support : liste des demandes d’université', 'select inst_request_list()');
select pg_temp.refus('agent Support : suspendre une université', format('select inst_suspend(%L, true, ''motif'')', pg_temp.id('inst')));
select pg_temp.act('admin');
select pg_temp.ok('administrateur : justificatifs lisibles', (select count(*) from storage.objects where bucket_id = 'inst-proofs') = 1);

-- suspension
reset role;
set role authenticated;
select pg_temp.act('admin');
select inst_suspend(pg_temp.id('inst'), true, 'Vérification en cours');
select pg_temp.ok('université suspendue : page retirée', inst_public_get(pg_temp.id('inst')) is null);
select pg_temp.act('univ');
select pg_temp.refus('université suspendue : plus de droits', format('select inst_structure(%L)', pg_temp.id('inst')));
select pg_temp.act('admin');
select inst_suspend(pg_temp.id('inst'), false);
select pg_temp.ok('université rétablie', inst_public_get(pg_temp.id('inst')) is not null);
reset role;
