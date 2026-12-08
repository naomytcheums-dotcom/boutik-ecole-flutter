// Lot 3 : enseignants, encadrements et suivi par étapes (migration 20261209020000).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000088${String(n).padStart(2, '0')}`;
  const [prof, etu, admin, chef, autreChef, autre, boite] = [id(1), id(2), id(3), id(4), id(5), id(6), id(7)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const as = async (u) => { await db.exec('reset role'); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false)`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const one = async (sql) => (await q(sql))[0].r;
  await db.exec('reset role; set session_replication_role = replica');
  for (const [i, nm, role] of [[prof, 'Paul Prof', 'client'], [etu, 'Eve Etu', 'student'], [admin, 'Ada Admin', 'admin'], [chef, 'Chef Info', 'dept'], [autreChef, 'Chef BTP', 'dept'], [autre, 'Aline Autre', 'client'], [boite, 'Boite', 'company']]) {
    await db.exec(`insert into auth.users(id,email) values ('${i}','t${i.slice(-2)}@t.cm'); insert into profiles(id,name,role,email) values ('${i}','${nm}','${role}','t${i.slice(-2)}@t.cm')`);
  }
  const inst = (await q(`insert into institutions(name) values ('Établissement essai') returning id`))[0].id;
  const d1 = (await q(`insert into departments(name,institution_id,status) values ('Informatique essai','${inst}','verified') returning id`))[0].id;
  const d2 = (await q(`insert into departments(name,institution_id,status) values ('BTP essai','${inst}','verified') returning id`))[0].id;
  await db.exec(`insert into department_accounts(user_id,department_id) values ('${chef}','${d1}'), ('${autreChef}','${d2}')`);
  await db.exec('set session_replication_role = origin');
  const demande = `'{"institution":"IUT","department":"Informatique essai","grade":"Maître assistant","specialties":["Réseaux"]}'`;

  await as(etu); await refuse('un étudiant ne devient pas enseignant', `select teacher_apply(${demande})`, /étudiant ou entreprise/);
  await as(boite); await refuse('une entreprise non plus', `select teacher_apply(${demande})`, /étudiant ou entreprise/);
  await as(prof);
  let r = await one(`select teacher_apply(${demande}) r`);
  check('demande en attente', r.status === 'pending', JSON.stringify(r));
  await as(etu);
  check('non validé : aucune page publique', await one(`select teacher_public('${prof}') r`) === null);
  check('non validé : absent de l’annuaire', (await one(`select teacher_directory('') r`)).length === 0);
  await refuse('un étudiant ne valide pas', `select teacher_review('${prof}','approve')`, /introuvable/);
  await as(prof); await refuse('on ne se valide pas soi-même', `select teacher_review('${prof}','approve')`, /introuvable/);
  await as(autreChef);
  await refuse('le chef d’un autre département ne valide pas', `select teacher_review('${prof}','approve')`, /introuvable|rattach/);
  check('et ne voit pas la demande', (await one(`select teacher_review_list() r`)).length === 0);
  await as(chef);
  const liste = await one(`select teacher_review_list() r`);
  check('le chef du département voit la demande', liste.length === 1, JSON.stringify(liste));
  await refuse('refus sans motif impossible', `select teacher_review('${prof}','reject')`, /motif/);
  check('validation par le chef du département', (await one(`select teacher_review('${prof}','approve') r`)).status === 'approved');
  await db.exec('reset role');
  check('aucun droit d’administration : le rôle ne change pas', (await q(`select role::text r from profiles where id='${prof}'`))[0].r === 'client');
  await as(prof);
  await refuse('un enseignant ne valide personne', `select teacher_review_list()`, /non autorisée/);

  await q(`select teacher_work_save('{"kind":"publication","title":"Réseaux ruraux","year":2025,"link":"https://exemple.cm/a"}')`);
  await refuse('lien invalide refusé', `select teacher_work_save('{"kind":"travail","title":"Essai","link":"exemple.cm"}')`, /http/);
  await as(etu);
  let pub = await one(`select teacher_public('${prof}') r`);
  check('page publique : profil et publication', pub && pub.verified && pub.works.length === 1 && pub.specialties[0] === 'Réseaux', JSON.stringify(pub));
  let pp = await one(`select public_profile('${prof}') r`);
  check('page unique : rôle enseignant', pp && pp.role === 'teacher', JSON.stringify(pp));
  check('annuaire : trouvé par spécialité', (await one(`select teacher_directory('réseaux') r`)).length === 1);
  await as(prof); await db.exec('reset role');
  check('ciblage : compté comme enseignant', (await q(`select _member_kind('${prof}') r`))[0].r === 'teacher');

  await db.exec('reset role; set session_replication_role = replica');
  const projet = (await q(`insert into projects(owner_id,title,status) values ('${etu}','Antenne solaire','approved') returning id`))[0].id;
  await db.exec('set session_replication_role = origin');
  await as(autre); await refuse('encadrement réservé aux étudiants', `select supervision_request('${prof}','Mémoire')`, /réservée aux étudiants/);
  await as(etu);
  const sup = await one(`select supervision_request('${prof}','Antenne solaire','Bonjour','${projet}') r`);
  await refuse('pas deux demandes ouvertes', `select supervision_request('${prof}','Autre sujet')`, /déjà/);
  await refuse('l’étudiant n’accepte pas sa propre demande', `select supervision_respond('${sup}', true)`, /introuvable/);
  await as(prof);
  check('l’enseignant voit la demande', (await one(`select supervision_list() r`)).length === 1);
  check('acceptation', await one(`select supervision_respond('${sup}', true, 'Avec plaisir') r`) === 'accepted');
  await refuse('une seule réponse', `select supervision_respond('${sup}', false)`, /déjà reçu/);
  // suivi par étapes
  await as(autre); await refuse('un tiers ne lit pas le suivi', `select supervision_steps_list('${sup}')`, /introuvable/);
  await refuse('un tiers n’ajoute pas d’étape', `select supervision_step_add('${sup}', 'Intrusion')`, /introuvable/);
  await as(prof);
  const etape = await one(`select supervision_step_add('${sup}', 'Rendre le plan de l’antenne', current_date + 7) r`);
  await refuse('rien à valider avant réalisation', `select supervision_step_update('${etape}', 'validate')`, /Aucune réalisation/);
  await as(etu);
  await refuse('réalisation à décrire', `select supervision_step_update('${etape}', 'done', 'ok')`, /Décrivez/);
  await q(`select supervision_step_update('${etape}', 'done', 'Plan dessiné et mesures prises sur le toit.')`);
  await refuse('l’étudiant ne valide pas', `select supervision_step_update('${etape}', 'validate')`, /enseignant/);
  await as(prof);
  await refuse('reprise sans explication', `select supervision_step_update('${etape}', 'redo', '')`, /reprendre/);
  await q(`select supervision_step_update('${etape}', 'redo', 'Ajoutez les cotes.')`);
  await as(etu); await q(`select supervision_step_update('${etape}', 'done', 'Plan complété avec les cotes demandées.')`);
  await as(prof); check('étape validée', (await one(`select supervision_step_update('${etape}', 'validate') r`)) === 'validated');
  const suivi = await one(`select supervision_steps_list('${sup}') r`);
  check('suivi relu', suivi.as_teacher === true && suivi.steps.length === 1 && suivi.steps[0].status === 'validated' && suivi.steps[0].work_note.includes('cotes'), JSON.stringify(suivi));
  await as(etu); await refuse('étape validée : plus modifiable', `select supervision_step_update('${etape}', 'done', 'Encore une nouvelle version.')`, /déjà validée/);
  await as(autre);
  pub = await one(`select teacher_public('${prof}') r`);
  check('projet encadré public affiché', pub.supervised.length === 1 && pub.supervised[0].title === 'Antenne solaire', JSON.stringify(pub.supervised));

  await as(prof);
  const ev = await one(`select event_create('Atelier réseaux','','atelier', now() + interval '3 days', null, 'Salle 2', 0, 20) r`);
  check('un enseignant crée un atelier gratuit', !!ev);
  await refuse('pas d’événement payant', `select event_create('Atelier payant','','atelier', now() + interval '3 days', null, '', 5000, 20)`, /gratuits/);
  check('il gère ses événements', (await one(`select events_managed() r`)).length === 1);
  pub = await one(`select teacher_public('${prof}') r`);
  check('atelier affiché sur sa page', pub.events.length === 1);
  await as(autre);
  await refuse('un compte ordinaire ne crée pas d’événement', `select event_create('Intrus','','atelier', now() + interval '3 days', null, '', 0, 5)`, /non autorisée/);
  await refuse('et ne lit pas les inscrits', `select event_registrants('${ev}')`, /introuvable/);

  await as(admin);
  await q(`select teacher_review('${prof}','suspend','Vérification à refaire')`);
  await as(etu);
  check('suspendu : page retirée', await one(`select teacher_public('${prof}') r`) === null);
  await as(prof);
  await refuse('suspendu : plus d’événements', `select event_create('Après','','atelier', now() + interval '3 days', null, '', 0, 5)`, /non autorisée/);
  await refuse('suspendu : pas de nouvelle demande', `select teacher_apply(${demande})`, /suspendu/);
  await db.exec('reset role; set role authenticated');
  await refuse('tables illisibles en direct', `select * from teacher_profiles`, /permission denied/);
  await db.exec('reset role');
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}

