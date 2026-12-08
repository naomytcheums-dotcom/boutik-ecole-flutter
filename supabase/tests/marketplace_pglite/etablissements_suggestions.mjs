// Établissements, passeport des acteurs, mise en relation expliquée, familles de badges (migrations 20261209050000 et 080000).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000066${String(n).padStart(2, '0')}`;
  const [direction, admin, prof, etu, org, autreDir, client] = [id(1), id(2), id(3), id(4), id(5), id(6), id(7)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const as = async (u) => { await db.exec('reset role'); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false)`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const one = async (sql) => (await q(sql))[0].r;
  await db.exec('reset role; set session_replication_role = replica');
  const inst = (await q(`insert into institutions (name, city, status) values ('IUT Essai Lot6', 'Douala', 'verified') returning id`))[0].id;
  const inst2 = (await q(`insert into institutions (name, status) values ('École proposée Lot6', 'proposed') returning id`))[0].id;
  await db.exec(`insert into departments (institution_id, name, status) values ('${inst}', 'Génie civil', 'verified'), ('${inst}', 'En attente', 'proposed')`);
  for (const [i, nm, role, inI] of [[direction, 'Dora Direction', 'direction', inst], [admin, 'Ada Admin', 'admin', null], [prof, 'Paul Prof', 'client', inst], [etu, 'Eve Etu', 'student', inst], [org, 'Chantiers', 'company', null], [autreDir, 'Autre Direction', 'direction', inst2], [client, 'Carl Client', 'client', null]]) {
    await db.exec(`insert into auth.users(id,email) values ('${i}','e${i.slice(-2)}@t.cm'); insert into profiles(id,name,role,email,city,institution_id) values ('${i}','${nm}','${role}','e${i.slice(-2)}@t.cm','Douala',${inI ? `'${inI}'` : 'null'})`);
  }
  await db.exec(`insert into company_profiles (owner_id, company_name, status, sector, city, phone, contact_name) values ('${org}', 'Chantiers', 'approved', 'BTP', 'Douala', '699', 'M')`);
  await db.exec(`insert into teacher_profiles (user_id, status, institution, department, specialties) values ('${prof}', 'approved', 'IUT Essai Lot6', 'Génie civil', '{BTP}')`);
  await db.exec(`insert into projects (owner_id, title, status, visibility, details) values ('${etu}', 'Passerelle en bambou', 'approved', 'public', '{"domain":"BTP"}')`);
  await db.exec(`insert into supervisions (teacher_id, student_id, topic, status, answered_at) values ('${prof}', '${etu}', 'Passerelle', 'ended', now())`);
  await db.exec('set session_replication_role = origin');

  await as(direction);
  await q(`select institution_page_save('${inst}', 'Institut de technologie.', 'https://iut.exemple.cm')`);
  await refuse('site sans http refusé', `select institution_page_save('${inst}', 'x', 'iut.cm')`, /http/);
  await as(autreDir); await refuse('la direction d’un autre établissement ne modifie pas', `select institution_page_save('${inst}', 'Piraté')`, /Réservé/);
  await as(etu); await refuse('un étudiant non plus', `select institution_page_save('${inst}', 'Piraté')`, /Réservé/);
  let p = await one(`select institution_public('${inst}') r`);
  check('page : présentation, départements vérifiés seulement', p.presentation.startsWith('Institut') && JSON.stringify(p.departments) === '["Génie civil"]' && p.can_edit === false, JSON.stringify(p));
  check('page : enseignant et projet réels', p.teachers.length === 1 && p.projects[0].title === 'Passerelle en bambou', JSON.stringify(p));
  check('établissement non vérifié : pas de page', await one(`select institution_public('${inst2}') r`) === null);
  check('annuaire : vérifiés seulement', JSON.stringify(await one(`select institutions_directory('Lot6') r`)).includes('IUT Essai') && !JSON.stringify(await one(`select institutions_directory('Lot6') r`)).includes('proposée'));

  await as(client);
  const rec = await one(`select actor_record('${prof}') r`);
  check('passeport enseignant : encadrement avec son origine', rec.some((s) => s.title.startsWith('Encadrements') && s.origin && s.items[0].label === 'Passerelle'), JSON.stringify(rec));
  check('rien d’inventé : pas de rubrique vide', rec.every((s) => s.items.length > 0));
  const badges = await one(`select profile_badges('${prof}') r`);
  check('badges enseignant et leur famille', badges.some((b) => b.code === 'enseignant_verifie' && b.family === 'enseignant') && badges.some((b) => b.code === 'encadrant'), JSON.stringify(badges));
  const bOrg = await one(`select profile_badges('${org}') r`);
  check('badge organisation vérifiée', bOrg.some((b) => b.code === 'entreprise_verifiee' && b.family === 'entreprise'), JSON.stringify(bOrg));
  check('un simple client n’a aucun badge', (await one(`select profile_badges('${client}') r`)).length === 0);

  await as(client);
  let s = await one(`select suggestions() r`);
  check('sans mots renseignés : aucune suggestion', s.has_terms === false && s.organisations.length === 0 && s.projects.length === 0, JSON.stringify(s));
  await q(`select interests_set('{"sectors":["BTP"]}')`);
  s = await one(`select suggestions() r`);
  check('suggestions expliquées', s.organisations.some((o) => o.id === org && o.reasons.includes('BTP') && o.reasons.some((x) => x.startsWith('même ville'))), JSON.stringify(s.organisations));
  check('projet et enseignant proposés avec la raison', s.projects.some((x) => x.reasons.includes('BTP')) && s.teachers.some((x) => x.id === prof), JSON.stringify(s));
  check('un particulier ne reçoit pas de talents', s.talents.length === 0);
  check('aucune note de compatibilité', !JSON.stringify(s).includes('score'));
  await db.exec('reset role');
  await db.exec(`select set_config('request.jwt.claim.sub', '', false)`);
  await refuse('visiteur : pas de suggestions', `select suggestions()`, /Connexion/);
  await db.exec('reset role; set role authenticated');
  await refuse('table des pages fermée', `select * from institution_pages`, /permission denied/);
  await db.exec('reset role');
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}
