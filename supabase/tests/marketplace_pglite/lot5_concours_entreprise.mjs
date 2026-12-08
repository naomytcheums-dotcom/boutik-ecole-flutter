// Lot 5 : concours et hackathons notés organisés par une entreprise (migration 20261209060000).
let ok = 0, ko = 0;
export async function run(db) {
  const U = (n) => `00000000-0000-0000-0000-0000000c0${String(n).padStart(3, '0')}`;
  const [ADM, ORG, ORG2, NEW, HEAD, STU, STU2, T1, T2, MEMBER] = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(U);
  const as = async (uid, role = 'authenticated') => { await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${uid ?? ''}', false)`); await db.exec(`set role ${role}`); };
  const q = async (sql) => (await db.query(sql)).rows;
  const sup = async (sql) => { await db.exec('reset role'); return q(sql); };
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };

  await db.exec('reset role');
  for (const [id, nm, role] of [[ADM, 'Ada', 'admin'], [ORG, 'Chantiers', 'company'], [ORG2, 'Autre', 'company'], [NEW, 'Neuve', 'company'], [HEAD, 'Chef', 'dept'],
    [STU, 'Sam', 'student'], [STU2, 'Sia', 'student'], [T1, 'Tom', 'client'], [T2, 'Tia', 'client'], [MEMBER, 'Mia', 'client']]) {
    await db.exec(`insert into auth.users(id,email) values ('${id}','${nm.toLowerCase()}@lot5.cm'); insert into profiles(id,name,role,email) values ('${id}','${nm}','${role}','${nm.toLowerCase()}@lot5.cm')`);
  }
  await db.exec(`insert into company_profiles (owner_id, company_name, status, sector, city, phone, contact_name) values
    ('${ORG}', 'Chantiers', 'approved', 'BTP', 'Douala', '699', 'M'), ('${ORG2}', 'Autre', 'approved', 'BTP', 'Douala', '699', 'M'), ('${NEW}', 'Neuve', 'pending', 'BTP', 'Douala', '699', 'M')`);
  for (const t of [T1, T2]) await db.exec(`insert into teacher_profiles (user_id, status, institution, department) values ('${t}', 'approved', 'IUT de Douala', 'Génie civil')`);
  await db.exec(`insert into company_members (owner_id, user_id, role, status) values ('${ORG}', '${MEMBER}', 'viewer', 'active')`);

  const save = (id, o = {}) => `select save_contest(${id ? `'${id}'` : 'null'}, '${o.title ?? 'Défi passerelle'}', 'Concevoir une passerelle piétonne en matériaux locaux.', 'BTP', 'Équipes de cinq au plus.', 'Douala',
    now() + interval '${o.reg ?? '5 days'}', now() + interval '10 days', null, null, ${o.prize ?? 0}, ${o.places ?? 10}, ${o.publish ?? true}) id`;

  await as(NEW);
  await fails('entreprise non vérifiée : refus', save(null), /réservée/);
  await as(STU);
  await fails('un étudiant ne crée pas de concours', save(null), /réservée/);
  await as(ORG);
  await fails('pas de dotation en argent sans séquestre', save(null, { prize: 50000 }), /annonce avec récompense/);
  const C = (await q(save(null)))[0].id;
  check('créé en brouillon même avec « publier »', (await sup(`select status, submitted_at is not null s from contests where id = '${C}'`))[0].status === 'draft');
  check('l administration est prévenue', (await sup(`select count(*)::int n from notifications where user_id = '${ADM}' and data->>'contest_id' = '${C}'`))[0].n === 1);
  await as(ORG);
  check('l organisatrice voit son brouillon', (await q(`select id from contests where id = '${C}'`)).length === 1);
  for (const [nm, u] of [['une autre entreprise', ORG2], ['un étudiant', STU], ['un département', HEAD]]) {
    await as(u);
    check(`${nm} ne voit pas le brouillon`, (await q(`select id from contests where id = '${C}'`)).length === 0);
  }
  await as(STU);
  await fails('pas d inscription avant validation', `select register_contest_team('${C}', 'Les Ponts', '', false, true)`, /ne reçoit pas/);
  await as(ORG);
  await fails('l organisatrice ne se valide pas elle-même', `select contest_org_decide('${C}', true, '')`, /administrateur/);
  await as(ORG2);
  await fails('une autre entreprise ne le modifie pas', save(C), /autre département/);
  await fails('... ni ne l annule', `select set_contest_status('${C}', 'cancelled')`, /autre département/);

  await as(ADM);
  check('file de validation', (await q(`select contest_org_queue() r`))[0].r.some((x) => x.id === C && x.organizer));
  await fails('renvoi sans motif refusé', `select contest_org_decide('${C}', false, '')`, /motif/);
  await q(`select contest_org_decide('${C}', false, 'Précisez le règlement')`);
  await as(ORG);
  let mine = (await q(`select contest_org_mine() r`))[0].r[0];
  check('renvoyé avec le motif', mine.status === 'draft' && !mine.submitted && mine.review_note === 'Précisez le règlement', JSON.stringify(mine));
  await q(save(C));
  await as(ADM);
  check('validé et publié', (await q(`select contest_org_decide('${C}', true, '') r`))[0].r === 'published');
  await as(ORG);
  await fails('après validation, le titre ne change plus', save(C, { title: 'Autre titre' }), /ne change plus/);
  await q(save(C, { places: 20 }));
  check('places élargies, toujours publié', (await sup(`select status, places from contests where id = '${C}'`))[0].places === 20);

  await as(STU);
  const team = (await q(`select register_contest_team('${C}', 'Les Ponts', '', false, true) id`))[0].id;
  await q(`select submit_contest_project('${team}', 'Passerelle bambou', 'Une passerelle de douze mètres en bambou traité.', '', null, null, true, true)`);

  await as(ORG);
  await fails('juré inconnu et juré non éligible : même réponse (inconnu)', `select assign_contest_juror('${C}', 'personne@lot5.cm', true)`, /non éligible/);
  await fails('... (compte existant non éligible)', `select assign_contest_juror('${C}', 'sia@lot5.cm', true)`, /non éligible/);
  for (const m of ['tom@lot5.cm', 'tia@lot5.cm', 'mia@lot5.cm']) await q(`select assign_contest_juror('${C}', '${m}', true)`);
  mine = (await q(`select contest_org_mine() r`))[0].r[0];
  check('suivi : équipe, dépôt et jurés', mine.teams.length === 1 && mine.teams[0].project === 'Passerelle bambou' && mine.jurors.length === 3, JSON.stringify(mine));
  await fails('pas de jury avant la clôture des dépôts', `select set_contest_status('${C}', 'judging')`, /après la clôture/);
  await sup(`update contests set reg_close_at = now() - interval '2 days', submit_close_at = now() - interval '1 day' where id = '${C}'`);
  await as(ORG);
  await q(`select set_contest_status('${C}', 'judging')`);
  await fails('résultats impossibles sans deux notes', `select set_contest_status('${C}', 'results')`, /moins de 2 notes/);
  const sub = (await sup(`select id from contest_submissions where team_id = '${team}'`))[0].id;
  await as(ORG);
  await fails('l organisatrice non jurée ne note pas', `select score_contest_submission('${sub}', 8::smallint, 8::smallint, 8::smallint, 8::smallint, '')`, /jurés/);
  for (const [u, n] of [[T1, 8], [T2, 6]]) {
    await as(u);
    await q(`select score_contest_submission('${sub}', ${n}::smallint, ${n}::smallint, ${n}::smallint, ${n}::smallint, 'ok')`);
  }
  await as(ORG);
  check('résultats publiés par l organisatrice', (await q(`select set_contest_status('${C}', 'results') r`))[0].r === 'results');
  await as(STU);
  const rank = await q(`select * from contest_ranking('${C}')`);
  check('l étudiant lit le classement (28/40)', rank.length === 1 && Number(rank[0].total) === 28, JSON.stringify(rank));
  check('l étudiant est prévenu des résultats', (await sup(`select count(*)::int n from notifications where user_id = '${STU}' and title = 'Résultats publiés'`))[0].n === 1);
  check('aucun certificat officiel émis par une entreprise', (await sup(`select count(*)::int n from certificates where holder_id = '${STU}'`))[0].n === 0);
  console.log(`\n${ok}/${ok + ko}`);
}
