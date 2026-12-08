// Lot 6 : assistance (fil, pièces jointes), archivage et badges (migration 20261209050000).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000066${String(n).padStart(2, '0')}`;
  const [client, admin, autre, etu] = [id(1), id(2), id(3), id(4)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const as = async (u) => { await db.exec('reset role'); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false)`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const one = async (sql) => (await q(sql))[0].r;
  await db.exec('reset role; set session_replication_role = replica');
  for (const [i, nm, role] of [[client, 'Carl', 'client'], [admin, 'Ada', 'admin'], [autre, 'Aline', 'client'], [etu, 'Eve', 'student']]) {
    await db.exec(`insert into auth.users(id,email) values ('${i}','s${i.slice(-2)}@t.cm'); insert into profiles(id,name,role,email) values ('${i}','${nm}','${role}','s${i.slice(-2)}@t.cm')`);
  }
  await db.exec('set session_replication_role = origin');

  await as(client);
  await refuse('message vide', `select support_chat_send('  ')`, /1 à 2000/);
  await q(`select support_chat_send('Bonjour, ma commande est bloquée')`);
  await q(`select support_chat_send('Pouvez-vous regarder ?')`);
  await db.exec('reset role');
  check('une seule alerte à l’équipe tant qu’elle n’a pas répondu', (await q(`select count(*)::int r from notifications where kind='support_chat' and user_id='${admin}'`))[0].r === 1);
  await as(autre);
  await refuse('un tiers ne lit pas le fil', `select support_chat_get('${client}')`, /introuvable/);
  await refuse('un tiers ne répond pas', `select support_chat_send('coucou','${client}')`, /introuvable/);
  await refuse('un tiers ne voit pas la boîte', `select support_chat_inbox()`, /non autorisée/);
  check('chacun son fil', (await one(`select support_chat_get() r`)).messages.length === 0);
  await as(admin);
  let box = await one(`select support_chat_inbox() r`);
  check('l’équipe voit le fil en attente', box.length === 1 && box[0].waiting === true, JSON.stringify(box));
  await refuse('pas de fil créé par l’équipe pour quelqu’un qui n’a pas écrit', `select support_chat_send('x','${autre}')`, /introuvable/);
  await q(`select support_chat_send('Nous regardons.','${client}')`);
  check('fil répondu', (await one(`select support_chat_inbox() r`))[0].waiting === false);
  await as(client);
  let s = await one(`select support_chat_summary() r`);
  check('une réponse non lue', s.unread === 1 && s.agent === false, JSON.stringify(s));
  let g = await one(`select support_chat_get() r`);
  check('fil complet, côté personne', g.messages.length === 3 && g.messages[2].from_support === true && g.messages[2].mine === false);
  check('lu après ouverture', (await one(`select support_chat_summary() r`)).unread === 0);

  await db.exec('reset role; set session_replication_role = replica');
  const conv = (await q(`insert into conversations(created_by, last_message_at) values ('${client}', now() - interval '1 hour') returning id`))[0].id;
  await db.exec(`insert into conversation_participants(conversation_id,user_id) values ('${conv}','${client}'), ('${conv}','${autre}')`);
  await db.exec('set session_replication_role = origin');
  await as(etu); await refuse('on n’archive pas la conversation d’autrui', `select conversation_archive('${conv}', true)`, /introuvable/);
  await as(client); await q(`select conversation_archive('${conv}', true)`);
  check('archivée pour moi', (await one(`select conversation_archived() r`)).includes(conv));
  await as(autre); check('pas pour l’autre', (await one(`select conversation_archived() r`)).length === 0);
  await db.exec(`reset role; update conversations set last_message_at = now() + interval '1 minute' where id='${conv}'`);
  await as(client); check('un nouveau message la fait revenir', (await one(`select conversation_archived() r`)).length === 0);

  await as(etu);
  check('aucun fait : aucun badge', (await one(`select profile_badges('${etu}') r`)).length === 0);
  await db.exec('reset role; set session_replication_role = replica');
  const projet = (await q(`insert into projects(owner_id,title,status,visibility) values ('${etu}','Four solaire','approved','public') returning id`))[0].id;
  await db.exec('set session_replication_role = origin');
  await as(etu);
  let b = await one(`select profile_badges('${etu}') r`);
  check('projet validé : badge avec critère', b.length === 1 && b[0].code === 'projet_valide' && b[0].criterion.length > 5, JSON.stringify(b));
  await db.exec(`reset role; update projects set status='rejected' where id='${projet}'`);
  await as(etu); check('le fait disparaît : le badge aussi', (await one(`select profile_badges('${etu}') r`)).length === 0);
  // dépôt d'une carte d'étudiant -> validation par l'équipe -> badge « Étudiant vérifié »
  await db.exec('reset role; set session_replication_role = replica');
  const piece = (await q(`insert into user_documents (owner_id, kind, name, path, mime, size_bytes) values ('${etu}', 'student_card', 'carte.pdf', '${etu}/carte.pdf', 'application/pdf', 1000) returning id`))[0].id;
  await db.exec('set session_replication_role = origin');
  await as(etu);
  check('pièce en attente : pas de badge', (await one(`select profile_badges('${etu}') r`)).length === 0);
  await refuse('on ne valide pas sa propre pièce', `select document_decide('${piece}', 'verified')`, /autorisée|propres/);
  await as(client); await refuse('un autre compte ne la valide pas', `select document_decide('${piece}', 'verified')`, /autorisée/);
  await db.exec('reset role'); const adm = (await q(`select id from profiles where role = 'admin' limit 1`))[0].id;
  await as(adm); await q(`select document_decide('${piece}', 'verified')`);
  await as(etu); check('pièce validée : badge « Étudiant vérifié »', (await one(`select profile_badges('${etu}') r`)).some((x) => x.code === 'etudiant_verifie'));
  await as(adm); await q(`select document_decide('${piece}', 'rejected', 'Carte expirée depuis un an')`);
  await as(etu); check('pièce refusée ensuite : le badge disparaît', !(await one(`select profile_badges('${etu}') r`)).some((x) => x.code === 'etudiant_verifie'));
  // pièces jointes
  await db.exec(`reset role; insert into storage.objects (bucket_id, name) values ('support-files', '${client}/a.png'), ('support-files', '${autre}/b.png')`);
  await as(client);
  await refuse('pièce jointe d’autrui refusée', `select support_chat_send('', null, '${autre}/b.png', 'b.png')`, /introuvable/);
  await refuse('fichier jamais déposé refusé', `select support_chat_send('', null, '${client}/absent.png', 'x.png')`, /introuvable/);
  await q(`select support_chat_send('', null, '${client}/a.png', 'capture.png')`);
  g = await one(`select support_chat_get() r`);
  const dernier = g.messages[g.messages.length - 1];
  check('pièce jointe gardée avec son nom', dernier.file_path === `${client}/a.png` && dernier.file_name === 'capture.png' && dernier.body === 'capture.png', JSON.stringify(dernier));
  await db.exec('reset role');
  check('lecture du dossier limitée à la personne et à l’équipe', (await q(`select qual from pg_policies where policyname = 'assistance : lecture'`))[0].qual.includes('_support_agent'));
  const lit = async (u) => { await as(u); await db.exec('set role authenticated'); const n = (await q(`select count(*)::int r from storage.objects where bucket_id = 'support-files' and name = '${client}/a.png'`))[0].r; await db.exec('reset role'); return n; };
  await db.exec('grant select, insert on storage.objects to authenticated');
  check('la personne lit son fichier', (await lit(client)) === 1);
  check('un tiers ne le lit pas', (await lit(autre)) === 0);
  check('l’équipe le lit', (await lit(admin)) === 1);
  await db.exec('reset role; set role authenticated');
  await refuse('tables fermées', `select * from support_chat_messages`, /permission|denied/);
  await db.exec('reset role');
  console.log(`LOT6 ${ok} OK / ${ko} ECHEC`);
}

