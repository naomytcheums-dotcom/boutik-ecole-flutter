// Annonces : nouveaux types, corrections demandées, renvoi, historique (migration 20261209070000).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000088${String(n).padStart(2, '0')}`;
  const [org, admin, autre, etu] = [id(1), id(2), id(3), id(4)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const as = async (u) => { await db.exec('reset role'); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false)`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const one = async (sql) => (await q(sql))[0].r;
  await db.exec('reset role; set session_replication_role = replica');
  for (const [i, nm, role] of [[org, 'Chantiers', 'company'], [admin, 'Ada', 'admin'], [autre, 'Autre', 'company'], [etu, 'Eve', 'student']]) {
    await db.exec(`insert into auth.users(id,email) values ('${i}','a${i.slice(-2)}@t.cm'); insert into profiles(id,name,role,email) values ('${i}','${nm}','${role}','a${i.slice(-2)}@t.cm')`);
  }
  await db.exec(`insert into company_profiles (owner_id, company_name, status, sector, city, phone, contact_name) values
    ('${org}', 'Chantiers', 'approved', 'BTP', 'Douala', '699', 'M'), ('${autre}', 'Autre', 'approved', 'BTP', 'Douala', '699', 'M')`);
  await db.exec(`insert into company_subscriptions (owner_id, plan_code, status, starts_at, ends_at) values ('${org}', 'pro', 'active', now() - interval '1 day', now() + interval '30 days')`);
  await db.exec("update company_plans set max_contests = 100 where code = 'pro'"); // quota existant, relevé pour l’essai
  await db.exec('set session_replication_role = origin');
  const publier = (kind, titre) => `select ann_publish('{"title":"${titre}","kind":"${kind}","official_url":"https://exemple.cm/x"}', '${org}/a.png', 'image') r`;

  await as(org);
  let nb = 0;
  for (const kind of ['challenge', 'innovation_challenge', 'event', 'partnership', 'innovation', 'funding', 'collaboration']) {
    try { await q(publier(kind, 'Annonce ' + kind)); nb++; } catch (e) { check('type ' + kind, false, e.message); }
  }
  check('les sept nouveaux types sont acceptés', nb === 7, String(nb));
  await refuse('type inconnu toujours refusé', publier('loterie', 'Non'), /Type inconnu/);
  const ann = await one(publier('partnership', 'Partenariat matériaux'));
  await refuse('l’organisateur ne se demande pas de corrections', `select ann_request_changes('${ann}', 'Précisez la description.')`, /équipe/);
  await as(admin);
  await refuse('demande trop courte', `select ann_request_changes('${ann}', 'non')`, /corriger/);
  await q(`select ann_request_changes('${ann}', 'Précisez la description du partenariat.')`);
  await refuse('pas deux demandes', `select ann_request_changes('${ann}', 'Précisez encore la description.')`, /pas de décision/);
  await db.exec('reset role');
  check('organisateur prévenu', (await q(`select count(*)::int r from notifications where user_id='${org}' and title='Corrections demandées'`))[0].r === 1);
  await as(etu); check('non visible du public', !JSON.stringify(await one(`select ann_media(array['${ann}']::uuid[]) r`)).includes('a.png'));
  await as(autre); await refuse('un tiers ne renvoie pas', `select ann_resubmit('${ann}', '{}')`, /./);
  await refuse('un tiers ne lit pas l’historique', `select ann_history('${ann}')`, /introuvable/);
  await as(org);
  const liste = await one(`select ann_my_posted() r`);
  check('l’organisateur voit le motif', liste.find((a) => a.id === ann)?.review_note?.includes('Précisez'), JSON.stringify(liste.find((a) => a.id === ann)));
  await refuse('lien invalide', `select ann_resubmit('${ann}', '{"official_url":"rien"}')`, /lien officiel/);
  await refuse('date passée', `select ann_resubmit('${ann}', '{"deadline":"2020-01-01"}')`, /futur/);
  await refuse('média d’un autre dossier', `select ann_resubmit('${ann}', '{}', '${autre}/b.png', 'image')`, /Fichier invalide/);
  check('renvoyée', await one(`select ann_resubmit('${ann}', '{"description":"Nous cherchons un fournisseur de briques."}') r`) === 'pending');
  await as(admin);
  check('de retour dans la file de l’équipe', (await one(`select ann_my_posted() r`)).some((a) => a.id === ann && a.status === 'pending'));
  await q(`select ann_decide('${ann}', true)`);
  const h = await one(`select ann_history('${ann}') r`);
  check('historique complet', JSON.stringify(h.map((x) => x.action)) === JSON.stringify(['submitted', 'changes', 'resubmitted', 'published']) && h[1].note.includes('Précisez') && h[1].by, JSON.stringify(h));
  await as(org);
  check('l’organisateur ne voit pas le nom du modérateur', (await one(`select ann_history('${ann}') r`)).every((x) => x.by === null));
  await db.exec('reset role; set role authenticated');
  await refuse('table de l’historique fermée', `select * from contest_ann_history`, /permission denied/);
  await db.exec('reset role');
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}
