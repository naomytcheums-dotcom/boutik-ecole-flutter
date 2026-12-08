// Cloisonnement des départements : un chef de département n'agit jamais sur les annonces, comptes ou profils d'un autre département
// (correctif 20261209000000 de ann_decide, et les fonctions ajoutées depuis).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000077${String(n).padStart(2, '0')}`;
  const [chefInfo, chefGestion, auteurGestion, admin, etuInfo, entreprise, sansDept] = [1, 2, 3, 4, 5, 6, 7].map(id);
  const [INST, DINFO, DGEST] = [id(90), id(91), id(92)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const root = () => db.exec("reset role; select set_config('request.jwt.claim.sub', '', false)");
  const as = async (u) => { await root(); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false); set role authenticated`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const one = async (sql) => (await q(sql))[0].r;
  await root();
  await db.exec('set session_replication_role = replica');
  await db.exec(`insert into institutions (id, name, status) values ('${INST}', 'Établissement P', 'verified');
    insert into departments (id, institution_id, name, status) values ('${DINFO}', '${INST}', 'Informatique', 'verified'), ('${DGEST}', '${INST}', 'Gestion', 'verified')`);
  for (const [u, nm, role, dept] of [[chefInfo, 'Chef Info', 'dept', DINFO], [chefGestion, 'Chef Gestion', 'dept', DGEST], [auteurGestion, 'Auteur Gestion', 'dept', DGEST],
    [admin, 'Admin', 'admin', null], [etuInfo, 'Etu Info', 'student', DINFO], [entreprise, 'Entreprise', 'company', null], [sansDept, 'Chef sans rattachement', 'dept', null]]) {
    await db.exec(`insert into auth.users(id,email) values ('${u}','p${u.slice(-2)}@t.cm'); insert into profiles(id,name,role,email,institution_id,department_id) values ('${u}','${nm}','${role}','p${u.slice(-2)}@t.cm','${INST}',${dept ? `'${dept}'` : 'null'})`);
    if (role === 'dept' && dept) await db.exec(`insert into department_accounts (user_id, department_id, assigned_by) values ('${u}', '${dept}', '${admin}')`);
  }
  const annonce = async (poster, titre) => (await q(`insert into contest_announcements (poster_id, title, kind, organizer, status, official_url, media_path, media_kind) values ('${poster}', '${titre}', 'contest', 'Gestion', 'pending', 'https://exemple.cm/x', '${poster}/v.png', 'image') returning id`))[0].id;
  const a = await annonce(auteurGestion, 'Annonce de Gestion'), ent = await annonce(entreprise, 'Annonce entreprise');
  await db.exec('set session_replication_role = origin');

  const autre = /département|introuvable/i;
  for (const [qui, u] of [['chef d’un autre département', chefInfo], ['chef non rattaché', sansDept]]) {
    await as(u);
    await refuse(`${qui} : ne valide pas`, `select ann_decide('${a}', true)`, autre);
    await refuse(`${qui} : ne refuse pas`, `select ann_decide('${a}', false, false, 'motif du refus')`, autre);
    await refuse(`${qui} : ne demande pas de corrections`, `select ann_request_changes('${a}', 'Précisez la description.')`, autre);
    await refuse(`${qui} : ne lit pas l’historique`, `select ann_history('${a}')`, autre);
    check(`${qui} : n’a pas l’annonce dans sa file`, !(await one('select ann_my_posted() r')).some((x) => x.id === a || x.id === ent));
    check(`${qui} : ne voit pas le visuel non publié`, !JSON.stringify(await one(`select ann_media(array['${a}','${ent}']::uuid[]) r`)).includes('v.png'));
    await refuse(`${qui} : ne décide pas l’annonce d’une entreprise`, `select ann_decide('${ent}', true)`, autre);
  }
  await root();
  check('rien n’a changé après les refus', (await q(`select count(*)::int r from contest_announcements where id in ('${a}','${ent}') and status = 'pending'`))[0].r === 2);
  await as(etuInfo);
  await refuse('un étudiant ne décide pas', `select ann_decide('${a}', true)`, /équipe/);
  await refuse('la fonction intérieure est fermée', `select _au_ann_decide('${a}', true)`, /permission denied/);

  await as(chefGestion);
  check('le chef concerné voit l’annonce', (await one('select ann_my_posted() r')).some((x) => x.id === a));
  check('et son visuel', JSON.stringify(await one(`select ann_media(array['${a}']::uuid[]) r`)).includes('v.png'));
  await q(`select ann_request_changes('${a}', 'Précisez la date limite.')`);
  await root();
  check('sa décision est appliquée', (await q(`select status r from contest_announcements where id = '${a}'`))[0].r === 'changes');
  await db.exec(`update contest_announcements set status = 'pending' where id = '${a}'`);
  await as(chefGestion);
  await q(`select ann_decide('${a}', true)`);
  await root();
  check('validation par le chef concerné, journalisée', (await q(`select count(*)::int r from audit_log where action = 'Annonce de concours décidée' and target like '%${a}%'`))[0].r === 1);
  await as(admin);
  check('l’administration décide partout', (await one(`select ann_decide('${ent}', true) r`)) === 'published');

  // autres décisions réservées au département de la personne concernée
  await as(chefGestion);
  await refuse('certification d’un étudiant d’un autre département', `select decide_certification('${etuInfo}', 'review')`, autre);
  await refuse('certificat pour un étudiant d’un autre département', `select issue_certificate('talent', 'Compétence', 'p05@t.cm', 'Etu Info', 'Gestion')`, autre);
  await refuse('mentor d’un autre département', `select mentor_validate('${etuInfo}', true)`, autre);
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}
