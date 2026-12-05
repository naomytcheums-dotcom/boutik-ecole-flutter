// Scénario PGlite de 20261204030000 (numéros supplémentaires, rappel de profil) et 20261204030100 (WhatsApp par défaut) — lot COMPTE H14b.
//   Depuis tests\marketplace_pglite (banc copié) : node replay.mjs all ./h14b_compte.mjs
let ok = 0, ko = 0;
export async function run(db) {
  const rawExec = db.exec.bind(db);
  db.exec = (s) => (s === 'reset role' ? rawExec("reset role; select set_config('request.jwt.claim.sub', '', false)") : rawExec(s));
  const U = (n) => `00000000-0000-0000-0000-0000000000${String(n).padStart(2, '0')}`;
  const as = async (uid, role = 'authenticated') => { await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${uid ?? ''}', false)`); if (role) await db.exec(`set role ${role}`); };
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };
  const works = async (name, sql) => { try { await q(sql); check(name, true); } catch (e) { check(name, false, e.message); } };
  const n = async (sql) => Number((await q(sql))[0].c);

  const A = U(81), B = U(82), C = U(83), W = U(84), X = U(85), ADM = U(86);
  await db.exec('reset role');
  const mk = async (id, nm, role, extra = '') => {
    await db.exec(`insert into auth.users(id,email) values ('${id}','u${id.slice(-2)}@t.cm')`);
    await db.exec(`insert into profiles(id,name,role,email) values ('${id}','${nm}','${role}','u${id.slice(-2)}@t.cm')`);
    if (extra) await db.exec(`update profiles set ${extra} where id = '${id}'`);
  };
  await mk(A, 'Alice', 'student', `phone = '677000081'`);
  await mk(B, 'Bruno', 'client', `phone = '677000082'`);
  await mk(C, 'Chloé', 'client');
  await mk(W, 'Wanda', 'student', `phone = '677000084'`);
  await mk(X, 'Xavier', 'client', `phone = '677000085'`);
  await mk(ADM, 'Admin', 'admin');

  // --- 1. numéros supplémentaires : cas autorisés
  await as(A);
  await works('ajout d\'un numéro supplémentaire', `select profile_phone_add('+237 699 11 22 33', 'Professionnel')`);
  const l1 = (await q(`select profile_phones_list() j`))[0].j;
  check('liste : numéro principal + 1 supplémentaire non vérifié', l1.primary.phone === '+237677000081' && l1.extras.length === 1 && l1.extras[0].verified === false && l1.extras[0].phone === '+237699112233', JSON.stringify(l1));
  await works('ajout au format local à 9 chiffres', `select profile_phone_add('655000081', '')`);
  // --- cas refusés
  await fails('doublon dans la liste refusé', `select profile_phone_add('699112233', 'x')`, /figure déjà/);
  await fails('le numéro principal ne s\'ajoute pas', `select profile_phone_add('677000081', 'x')`, /déjà votre numéro principal/);
  await fails('numéro invalide refusé', `select profile_phone_add('12', 'x')`, /Numéro invalide/);
  await works('3e numéro', `select profile_phone_add('655000082', '')`);
  await works('4e numéro', `select profile_phone_add('655000083', '')`);
  await fails('5e numéro supplémentaire refusé (limite 4)', `select profile_phone_add('655000084', '')`, /4 numéros supplémentaires au maximum/);
  await fails('écriture directe refusée', `insert into profile_phones (user_id, phone) values ('${A}', '+237655000099')`, /permission denied/);
  await fails('le drapeau « vérifié » ne se pose pas à la main', `update profile_phones set verified = true where user_id = '${A}'`, /permission denied/);
  await fails('fonction de vérification : réservée au service', `select profile_phone_verify_apply('${A}', '+237699112233')`, /permission denied/);
  // --- isolation
  await as(B);
  check('isolation : B ne voit aucun numéro de A', (await n(`select count(*) c from profile_phones`)) === 0);
  const lb = (await q(`select profile_phones_list() j`))[0].j;
  check('isolation : la liste de B ne contient que B', lb.primary.phone === '+237677000082' && lb.extras.length === 0, JSON.stringify(lb));
  const idA = (await (async () => { await as(A); return (await q(`select id from profile_phones where phone = '+237699112233'`))[0].id; })());
  await as(B);
  await fails('B ne peut pas retirer le numéro de A', `select profile_phone_remove('${idA}')`, /Numéro introuvable/);
  await as(null, 'anon');
  await fails('anonyme refusé : liste', `select profile_phones_list()`, /permission denied/);
  await fails('anonyme refusé : ajout', `select profile_phone_add('655000001', '')`, /permission denied/);
  await as(A);
  await works('A retire un de ses numéros', `select profile_phone_remove('${idA}')`);
  await works('A peut le rajouter', `select profile_phone_add('699112233', 'Pro')`);

  // --- 2. un numéro vérifié = un seul compte
  await as(null, 'service_role');
  await works('service : vérification du numéro supplémentaire de A', `select profile_phone_verify_apply('${A}', '+237699112233')`);
  await as(B);
  await fails('B ne peut plus déclarer un numéro déjà vérifié chez A', `select profile_phone_add('699112233', 'x')`, /déjà utilisé/);
  await as(W);
  await works('W peut déclarer un numéro non vérifié d\'un autre (aucun pouvoir)', `select profile_phone_add('655000084', '')`);
  await as(X);
  await works('X déclare le même numéro non vérifié', `select profile_phone_add('655000084', '')`);
  await as(null, 'service_role');
  await works('service : vérification pour W', `select profile_phone_verify_apply('${W}', '+237655000084')`);
  await fails('service : la même vérification pour X est refusée', `select profile_phone_verify_apply('${X}', '+237655000084')`, /déjà utilisé/);
  await db.exec('reset role');
  await fails('déclencheur : verified posé directement sur un doublon', `update profile_phones set verified = true where user_id = '${X}'`, /déjà utilisé/);
  await fails('profiles_phone_verified_guard : numéro principal vérifié refusé s\'il est vérifié en numéro supplémentaire ailleurs',
    `update profiles set phone = '699112233', phone_verified = true where id = '${B}'`, /déjà utilisé/);
  check('A garde son numéro vérifié', await n(`select count(*) c from profile_phones where user_id = '${A}' and phone = '+237699112233' and verified`) === 1);

  // --- 3. rappel de profil incomplet
  await as(C);
  const r1 = (await q(`select profile_completion_reminder() j`))[0].j;
  check('rappel : liste ce qui manque (téléphone, ville, photo, présentation)', r1.notified === true && r1.missing.includes('numéro de téléphone') && r1.missing.includes('ville') && r1.missing.includes('photo de profil') && r1.missing.includes('présentation'), JSON.stringify(r1));
  const r2 = (await q(`select profile_completion_reminder() j`))[0].j;
  check('rappel : une seule notification par jour', r2.notified === false && (await n(`select count(*) c from notifications where user_id = '${C}' and kind = 'profile_reminder'`)) === 1, JSON.stringify(r2));
  await db.exec('reset role');
  await db.exec(`update profiles set phone = '677000083', phone_verified = true, city = 'Douala', avatar_url = 'https://x/y.png', bio = 'Bonjour' where id = '${C}'`);
  await db.exec(`delete from notifications where user_id = '${C}'`);
  await as(C);
  const r3 = (await q(`select profile_completion_reminder() j`))[0].j;
  check('rappel : profil complet, aucune notification', r3.missing.length === 0 && r3.notified === false && (await n(`select count(*) c from notifications where user_id = '${C}'`)) === 0, JSON.stringify(r3));
  await as(ADM);
  const r4 = (await q(`select profile_completion_reminder() j`))[0].j;
  check('rappel : compte d\'équipe ignoré', r4.missing.length === 0 && r4.notified === false);
  await as(B);
  await q(`select profile_completion_reminder()`);
  check('isolation : le rappel de B ne touche que B', (await n(`select count(*) c from notifications where kind = 'profile_reminder' and user_id <> '${B}'`)) === 0);
  await as(null, 'anon');
  await fails('rappel : anonyme refusé', `select profile_completion_reminder()`, /permission denied/);

  // --- 4. WhatsApp par défaut (numéro vérifié) ; réglages explicites respectés
  await db.exec('reset role');
  const ins = (uid, kind) => db.exec(`insert into notifications (user_id, kind, title, body, data) values ('${uid}', '${kind}', 'Titre', 'Corps', '{}')`);
  const wa = async (uid, kind) => n(`select count(*) c from notification_outbox where user_id = '${uid}' and channel = 'whatsapp' and kind = '${kind}'`);
  await ins(C, 'order'); // C : numéro vérifié, aucun réglage
  check('WhatsApp par défaut : commande importante, numéro vérifié', (await wa(C, 'order')) === 1);
  await ins(C, 'message');
  check('WhatsApp : un simple message n\'est pas envoyé par défaut', (await wa(C, 'message')) === 0);
  await ins(B, 'order'); // B : numéro non vérifié
  check('WhatsApp : numéro non vérifié, rien n\'est mis en file', (await wa(B, 'order')) === 0);
  await db.exec(`insert into notification_preferences (user_id, channel, kind, enabled) values ('${C}', 'whatsapp', '*', false)`);
  await ins(C, 'payment');
  check('WhatsApp : désactivé par la personne, rien n\'est mis en file', (await wa(C, 'payment')) === 0);
  await db.exec(`delete from notification_preferences where user_id = '${C}'`);
  await db.exec(`insert into notification_preferences (user_id, channel, kind, enabled) values ('${C}', 'whatsapp', 'claim', false)`);
  await ins(C, 'claim');
  await ins(C, 'dispute');
  check('WhatsApp : réglage explicite par type respecté', (await wa(C, 'claim')) === 0 && (await wa(C, 'dispute')) === 1);
  check('SMS et e-mail restent sur consentement explicite', (await n(`select count(*) c from notification_outbox where user_id = '${C}' and channel = 'sms'`)) === 0);
  // --- 5. suppression de compte : les numéros supplémentaires partent avec l'anonymisation
  await db.exec('reset role');
  await db.exec(`insert into profile_phones (user_id, phone) values ('${X}', '+237655000555')`);
  const xBefore = await n(`select count(*) c from profile_phones where user_id = '${X}'`);
  check('avant anonymisation : X a des numéros supplémentaires', xBefore >= 1);
  await db.exec(`update profiles set name = 'Xavier 2' where id = '${X}'`);
  check('un simple changement de nom ne retire aucun numéro', (await n(`select count(*) c from profile_phones where user_id = '${X}'`)) === xBefore);
  await db.exec(`update profiles set name = 'Compte supprimé', phone = null where id = '${X}'`);
  check('anonymisation : numéros supplémentaires effacés', (await n(`select count(*) c from profile_phones where user_id = '${X}'`)) === 0);
  check('anonymisation : les numéros des autres comptes restent', (await n(`select count(*) c from profile_phones where user_id = '${A}'`)) >= 1);
  const wBefore = await n(`select count(*) c from profile_phones where user_id = '${W}'`);
  check('avant _anonymize_account : W a des numéros supplémentaires', wBefore >= 1);
  await db.exec(`select _anonymize_account('${W}')`);
  check('_anonymize_account (suppression réelle) efface aussi les numéros supplémentaires', (await n(`select count(*) c from profile_phones where user_id = '${W}'`)) === 0);
  console.log(`h14b_compte: ${ok} OK, ${ko} KO`);
}
