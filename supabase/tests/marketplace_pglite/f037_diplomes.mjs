// Scénario PGlite F-037 : passeport de diplômes (dépôt, contrôle administrateur, preuve, partage par QR, révocation, contestation, ancrage Merkle).
// Cas autorisés ET refusés, isolation entre comptes, anonyme, politiques de stockage, détection d'altération, rejeu des migrations.
//   cd supabase/tests/marketplace_pglite && node replay.mjs all ./f037_diplomes.mjs   (compter les lignes ECHEC / ERREUR : le code de sortie est toujours 0)
import fs from 'fs';
import path from 'path';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'url';

let ok = 0, ko = 0;
const here = path.dirname(fileURLToPath(import.meta.url));
export async function run(db) {
  const rawExec = db.exec.bind(db);
  db.exec = (s) => (s === 'reset role' ? rawExec("reset role; select set_config('request.jwt.claim.sub', '', false)") : rawExec(s));
  const U = (n) => `00000000-0000-0000-0000-0000000037${String(n).padStart(2, '0')}`;
  let cur = [null, null];
  const as = async (uid, role = 'authenticated') => { cur = [uid, role]; await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${uid ?? ''}', false)`); if (role) await db.exec(`set role ${role}`); };
  const q = async (sql) => (await db.query(sql)).rows;
  const one = async (sql) => (await q(sql))[0].r;
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };
  const asRoot = async (sql) => { await db.exec('reset role'); const r = await q(sql); if (cur[0] || cur[1]) await as(cur[0], cur[1]); return r; };
  const J = (x) => JSON.stringify(x);
  const sha = (s) => createHash('sha256').update(s).digest('hex');

  await db.exec('reset role');
  const roles = { 1: ['student', 'Aline Ngo Bella'], 2: ['student', 'Boris Tchami'], 3: ['client', 'Carine Client'], 4: ['admin', 'Admin Un'], 5: ['company', 'Orga SA'], 6: ['student', 'Dora Suspendue'] };
  for (const [n, [r, nm]] of Object.entries(roles)) await db.exec(`insert into auth.users(id,email) values ('${U(n)}','f${n}@t.cm'); insert into profiles(id,name,role,email) values ('${U(n)}','${nm}','${r}','f${n}@t.cm')`);
  const S1 = U(1), S2 = U(2), CL = U(3), ADM = U(4), CO = U(5), SUS = U(6);
  await db.exec(`grant select, insert, update, delete on storage.objects to anon, authenticated; grant select, insert, update, delete on storage.buckets to anon, authenticated; grant usage on schema public to service_role`);

  const full = (o = {}) => J({ kind: 'diploma', title: 'Licence en informatique', field: 'Informatique', level: 'Licence 3', holder_name: 'Aline Ngo Bella', awarding_body: 'Université de Douala', award_date: '2024-07-15', diploma_number: 'UD-2024-0042', authenticating_body: 'MINESUP', authentication_reference: 'AUTH-778', authentication_date: '2024-09-01', ...o }).replace(/'/g, "''");
  const save = (id, o) => `select diploma_save(${id ? `'${id}'` : 'null'}, '${full(o)}'::jsonb) r`;
  const put = (uid, dos, name, mime = 'application/pdf', size = 1000) => `insert into storage.objects (bucket_id, name, metadata) values ('diplomas-private', '${uid}/${dos}/${name}', '{"mimetype":"${mime}","size":${size}}'::jsonb)`;
  const add = (dos, role, p, h, nm = 'piece.pdf') => `select diploma_document_add('${dos}', '${role}', '${p}', '${nm}', '${h}') r`;
  const mine = async (uid, id) => { await as(uid); return (await one(`select diploma_mine() r`)).find((x) => x.id === id); };
  const full2 = async (uid, tag, o = {}) => { // dossier complet envoyé
    await as(uid); const id = await one(save(null, o));
    await q(put(uid, id, 'dip.pdf')); await q(put(uid, id, 'auth.pdf'));
    await q(add(id, 'diploma', `${uid}/${id}/dip.pdf`, sha(tag + 'dip'))); await q(add(id, 'authentication', `${uid}/${id}/auth.pdf`, sha(tag + 'auth')));
    await q(`select diploma_submit('${id}')`); return id;
  };
  const hashes = async (id) => J(Object.fromEntries((await asRoot(`select id, sha256 from diploma_documents where dossier_id = '${id}' and removed_at is null`)).map((x) => [x.id, x.sha256])));
  const ALL = '{"readable":true,"identity":true,"references":true,"authentication":true}';
  const decide = (id, d, reason = '', note = '', checks = '{}', h = '{}') => `select diploma_decide('${id}', '${d}', '${reason}', '${note}', '${checks}'::jsonb, '${h}'::jsonb) r`;
  const verify = async (id, checks = ALL) => { const h = await hashes(id); await as(ADM); return await one(decide(id, 'verify', '', 'Référence confirmée au guichet', checks, h)); };

  // ---------------------------------------------------------------- A. accès et saisie
  await as(null, 'anon');
  await fails('A1 anonyme : diploma_mine refusé', `select diploma_mine()`, /permission denied/);
  await fails('A1 anonyme : dépôt refusé', save(null), /permission denied/);
  await fails('A1 anonyme : file de contrôle refusée', `select diploma_admin_queue()`, /permission denied/);
  await fails('A1 anonyme : table illisible', `select * from diploma_dossiers`, /permission denied/);
  await as(S1);
  await fails('A1 connecté : table illisible directement', `select * from diploma_dossiers`, /permission denied/);
  await fails('A1 connecté : sel des preuves illisible', `select salt from diploma_proofs`, /permission denied/);
  await fails('A2 intitulé trop court', save(null, { title: 'ab' }), /intitulé/);
  await fails('A2 type inconnu', save(null, { kind: 'permis' }), /Type de pièce inconnu/);
  await fails('A2 date future', save(null, { award_date: '2099-01-01', authentication_date: '' }), /futur/);
  await fails('A2 date illisible', save(null, { award_date: 'hier' }), /Date invalide/);
  await fails('A2 authentification avant obtention', save(null, { authentication_date: '2020-01-01' }), /précéder/);
  const d1 = await one(save(null, { holder_name: '', authenticating_body: '', authentication_status: 'authenticated' }));
  await fails('A3 envoi incomplet : liste de ce qui manque', `select diploma_submit('${d1}')`, /À compléter : nom inscrit.*preuve officielle/);
  check('A3 nouveau compte : aucun dossier fictif chez les autres', await (async () => { await as(S2); return (await one(`select diploma_mine() r`)).length === 0; })());
  await fails('A4 un autre compte ne modifie pas', save(d1), /Dossier introuvable/);
  await fails('A4 un autre compte n envoie pas', `select diploma_submit('${d1}')`, /Dossier introuvable/);
  await fails('A4 un autre compte ne supprime pas', `select diploma_delete_draft('${d1}')`, /Dossier introuvable/);
  await as(S1); await q(save(d1));

  // ---------------------------------------------------------------- B. fichiers privés
  await as(S2);
  await fails('B1 dépôt dans le dossier d un autre refusé', put(S1, d1, 'intrus.pdf'), /row-level|violates/);
  await as(null, 'anon');
  await fails('B1 dépôt anonyme refusé', put(S1, d1, 'anon.pdf'), /row-level|permission denied|violates/);
  await as(S1);
  await q(put(S1, d1, 'dip.pdf')); await q(put(S1, d1, 'auth.pdf')); await q(put(S1, d1, 'virus.exe', 'application/zip')); await q(put(S1, d1, 'gros.pdf', 'application/pdf', 20000000)); await q(put(S1, d1, 'brouillon.pdf'));
  await fails('B2 chemin hors dossier refusé', add(d1, 'diploma', `${S2}/${d1}/dip.pdf`, sha('x')), /Emplacement/);
  await fails('B2 fichier absent', add(d1, 'diploma', `${S1}/${d1}/absent.pdf`, sha('x')), /introuvable/);
  await fails('B2 format refusé', add(d1, 'diploma', `${S1}/${d1}/virus.exe`, sha('x')), /Formats acceptés/);
  await fails('B2 fichier trop lourd', add(d1, 'diploma', `${S1}/${d1}/gros.pdf`, sha('x')), /15 Mo/);
  await fails('B2 empreinte invalide', add(d1, 'diploma', `${S1}/${d1}/dip.pdf`, 'abc'), /Empreinte/);
  await q(add(d1, 'diploma', `${S1}/${d1}/dip.pdf`, sha('s1dip'))); await q(add(d1, 'authentication', `${S1}/${d1}/auth.pdf`, sha('s1auth')));
  await fails('B2 le même fichier une seule fois', add(d1, 'complement', `${S1}/${d1}/dip.pdf`, sha('s1dip')), /déjà enregistré/);
  const seen = async (uid, role = 'authenticated') => { await as(uid, role); return (await q(`select count(*)::int n from storage.objects where name = '${S1}/${d1}/dip.pdf'`))[0].n; };
  check('B3 titulaire lit son scan', await seen(S1) === 1);
  check('B3 autre étudiant ne le lit pas', await seen(S2) === 0);
  check('B3 organisation ne le lit pas', await seen(CO) === 0);
  check('B3 anonyme ne le lit pas', await seen(null, 'anon') === 0);
  check('B3 administrateur ne lit pas un brouillon', await seen(ADM) === 0);
  await as(S1);
  check('B4 un fichier rattaché ne se supprime pas', (await q(`delete from storage.objects where name = '${S1}/${d1}/dip.pdf' returning name`)).length === 0);
  check('B4 un envoi non rattaché se retire', (await q(`delete from storage.objects where name = '${S1}/${d1}/brouillon.pdf' returning name`)).length === 1);
  await q(`select diploma_submit('${d1}')`);
  check('B5 envoi : statut et administrateur prévenu', (await mine(S1, d1)).status === 'submitted' && (await asRoot(`select count(*)::int n from notifications where user_id = '${ADM}' and title = 'Diplôme à contrôler'`))[0].n === 1);
  await as(S1);
  await fails('B5 plus modifiable après envoi', save(d1), /plus modifiable/);
  await fails('B5 plus de dépôt après envoi', put(S1, d1, 'tard.pdf'), /row-level|violates/);
  await fails('B5 un dossier envoyé ne se supprime pas', `select diploma_delete_draft('${d1}')`, /plus modifiable|conservé/);
  check('B5 administrateur lit le scan d un dossier envoyé', await seen(ADM) === 1);

  // ---------------------------------------------------------------- C. contrôle
  for (const [who, uid] of [['titulaire', S1], ['autre étudiant', S2], ['client', CL], ['organisation', CO]]) {
    await as(uid);
    await fails(`C1 ${who} : pas de file de contrôle`, `select diploma_admin_queue()`, /administrateur/);
    await fails(`C1 ${who} : pas de décision`, decide(d1, 'verify'), /administrateur/);
  }
  await as(ADM);
  check('C2 file : le dossier y figure', (await one(`select diploma_admin_queue() r`)).some((x) => x.id === d1));
  const g = await one(`select diploma_admin_get('${d1}') r`);
  check('C2 détail : deux documents, chemins, aucun signal de copie', g.documents.length === 2 && g.duplicates.length === 0 && g.own_file === false, J(g.documents));
  check('C2 prise en charge', await one(decide(d1, 'start')) === 'in_review');
  await fails('C3 refus sans motif', decide(d1, 'reject'), /motif/);
  await fails('C3 validation sans les quatre contrôles', decide(d1, 'verify', '', 'Référence confirmée', '{"readable":true}'), /contrôles affichés/);
  await fails('C3 validation sans méthode consignée', decide(d1, 'verify', '', '', ALL), /Consignez/);
  await fails('C3 validation sans empreintes recalculées', decide(d1, 'verify', '', 'Référence confirmée', ALL), /Intégrité/);
  await fails('C3 décision inconnue', decide(d1, 'ok', 'motif long'), /Décision inconnue/);
  check('C4 complément demandé', await one(decide(d1, 'needs_info', 'Scan illisible au verso', 'note interne secrète')) === 'needs_info');
  let m = await mine(S1, d1);
  check('C4 le titulaire voit le motif mais pas la note interne', m.decision_reason === 'Scan illisible au verso' && !J(m).includes('interne secrète'), J(m.history));
  await q(put(S1, d1, 'verso.pdf')); await q(add(d1, 'complement', `${S1}/${d1}/verso.pdf`, sha('s1verso')));
  await q(`select diploma_submit('${d1}')`);
  await as(ADM);
  check('C5 mise en attente', await one(decide(d1, 'hold', 'Réponse de l organisme attendue')) === 'on_hold');
  check('C6 validation complète', await verify(d1) === 'verified');
  m = await mine(S1, d1);
  check('C6 titulaire : validé, référence 32 hex, preuve intacte, historique intact, partage coupé', m.status === 'verified' && /^[0-9a-f]{32}$/.test(m.public_ref) && m.proof.integrity === 'intact' && ['valid', 'unsigned'].includes(m.proof.signature) && m.history_intact === true && m.share_enabled === false, J(m.proof));
  console.log('INFO signature de la preuve :', m.proof.signature);
  check('C6 titulaire prévenu', (await asRoot(`select count(*)::int n from notifications where user_id = '${S1}' and title = 'Diplôme validé sur Boutik-École'`))[0].n === 1);
  // le badge « Diplôme vérifié » découle de la validation : rien n'est attribué à la main
  await as(S1);
  check('C8 validation : badge « Diplôme vérifié » attribué', !!(await one(`select profile_badges('${S1}') r`)).find((x) => x.code === 'diplome_verifie'));
  await as(ADM);
  const own = await full2(ADM, 'adm', { diploma_number: 'ADM-1' });
  await fails('C7 un administrateur ne contrôle pas son propre dossier', decide(own, 'start'), /propre dossier/);

  // ---------------------------------------------------------------- D. intégrité
  await db.exec('reset role'); cur = [null, null];
  await fails('D1 contenu validé figé', `update diploma_dossiers set title = 'Doctorat' where id = '${d1}'`, /ne se modifie pas/);
  await fails('D1 historique non modifiable', `update diploma_events set note = 'x' where dossier_id = '${d1}'`, /ne se modifie pas/);
  await fails('D1 historique non supprimable', `delete from diploma_events where dossier_id = '${d1}'`, /ne se modifie pas/);
  await db.exec(`alter table diploma_dossiers disable trigger diploma_frozen; update diploma_dossiers set title = 'Doctorat falsifié' where id = '${d1}'`);
  check('D2 une falsification en base est détectée', (await mine(S1, d1)).proof.integrity === 'altered');
  await db.exec('reset role');
  await db.exec(`update diploma_dossiers set title = 'Licence en informatique' where id = '${d1}'; alter table diploma_dossiers enable trigger diploma_frozen`);
  await db.exec(`update diploma_documents set sha256 = '${sha('remplacé')}' where dossier_id = '${d1}' and role = 'diploma'`);
  check('D3 un fichier substitué est détecté', (await mine(S1, d1)).proof.integrity === 'altered');
  await db.exec('reset role'); cur = [null, null];
  await db.exec(`update diploma_documents set sha256 = '${sha('s1dip')}' where dossier_id = '${d1}' and role = 'diploma'`);
  check('D3 contenu rétabli : intact', (await mine(S1, d1)).proof.integrity === 'intact');

  // ---------------------------------------------------------------- E. QR et vérification publique
  const ref = (await mine(S1, d1)).public_ref;
  const pub = async (r = ref) => { await as(null, 'anon'); return await one(`select diploma_public_verify('${r}') r`); };
  check('E1 sans partage : rien, même avec la référence', (await pub()).found === false);
  await as(S2);
  await fails('E2 un autre ne règle pas le partage', `select diploma_share_set('${d1}', true, array['name'])`, /introuvable/);
  await as(S1);
  await fails('E2 information inconnue refusée', `select diploma_share_set('${d1}', true, array['diploma_number'])`, /inconnue/);
  await q(`select diploma_share_set('${d1}', true, array['title'])`);
  let v = await pub();
  check('E3 public : seulement le titre choisi et des initiales', v.found && v.status === 'verified' && v.title === 'Licence en informatique' && v.holder_initials === 'A. N. B.' && !('holder_name' in v) && !('awarding_body' in v), J(v));
  check('E3 public : ni numéro, ni document, ni sel, ni compte', !/UD-2024-0042|AUTH-778|salt|\.pdf|3701|Aline/.test(J(v)), J(v));
  check('E3 public : preuve intacte, pas encore ancrée', v.proof.integrity === 'intact' && v.proof.anchor.status === 'not_anchored');
  const cf = async (h) => { await as(null, 'anon'); return await one(`select diploma_public_check_file('${ref}', '${h}') r`); };
  check('E4 fichier identique reconnu', (await cf(sha('s1dip'))).matches === true);
  check('E4 fichier modifié non reconnu', (await cf(sha('s1dip modifié'))).matches === false);
  await as(S1); await q(`select diploma_share_set('${d1}', false, array['title'])`);
  check('E5 partage coupé : plus rien', (await pub()).found === false);
  await as(S1); await q(`select diploma_share_set('${d1}', true, array['name','title','awarding_body','award_date','authentication'])`);
  v = await pub();
  check('E5 partage élargi', v.holder_name === 'Aline Ngo Bella' && v.awarding_body === 'Université de Douala' && v.authenticating_body === 'MINESUP');

  // ---------------------------------------------------------------- F. copies, révocation, contestation
  const d2 = await full2(S2, 's1', { holder_name: 'Boris Tchami' }); // mêmes fichiers et même numéro
  await as(ADM);
  check('F1 signaux de copie présentés', (await one(`select diploma_admin_get('${d2}') r`)).duplicates.length >= 1);
  const h2 = await hashes(d2); await as(ADM);
  await fails('F1 valider sans les examiner est refusé', decide(d2, 'verify', '', 'Référence confirmée', ALL, h2), /copie/);
  check('F2 refus motivé', await one(decide(d2, 'reject', 'Pièce appartenant à un autre compte')) === 'rejected');
  await fails('F2 un refusé ne se partage pas', `select diploma_share_set('${d2}', true, array['title'])`, /introuvable/);
  await as(S1);
  await fails('F3 le titulaire ne révoque pas', `select diploma_revoke('${d1}', 'motif long')`, /administrateur/);
  await as(ADM);
  await fails('F3 révocation sans motif', `select diploma_revoke('${d1}', '')`, /motif/);
  await q(`select diploma_revoke('${d1}', 'Authentification annulée par l organisme')`);
  v = await pub();
  check('F3 public : révoqué avec date', v.status === 'revoked' && !!v.revoked_at, J(v));
  await as(S1);
  check('F3 révocation : le badge disparaît', !(await one(`select profile_badges('${S1}') r`)).some((x) => x.code === 'diplome_verifie'));
  await as(ADM);
  await as(S1);
  await fails('F4 contestation trop courte', `select diploma_contest('${d1}', 'non')`, /20 caractères/);
  await q(`select diploma_contest('${d1}', 'L organisme a rétabli mon authentification hier.')`);
  await fails('F4 une seule contestation ouverte', `select diploma_contest('${d1}', 'L organisme a rétabli mon authentification hier.')`, /déjà en cours/);
  await fails('F4 le titulaire ne la tranche pas', `select diploma_contest_resolve('${d1}', true, 'oui oui')`, /administrateur/);
  await as(ADM);
  check('F4 contestation acceptée : réexamen', await one(`select diploma_contest_resolve('${d1}', true, 'Nous réexaminons') r`) === 'in_review');
  check('F4 pendant le réexamen, le public voit « en réexamen »', (await pub()).status === 'under_review');
  const h5 = await hashes(d1); await as(ADM);
  await fails('F5 la copie connue doit être réexaminée explicitement', decide(d1, 'verify', '', 'Référence confirmée', ALL, h5), /copie/);
  check('F5 nouvelle validation', await verify(d1, ALL.replace('}', ',"duplicates":true}')) === 'verified');
  await as(S1);
  check('F5 nouvelle validation : le badge revient', (await one(`select profile_badges('${S1}') r`)).some((x) => x.code === 'diplome_verifie'));
  m = await mine(S1, d1);
  check('F5 même référence, nouvelle preuve, ancienne conservée', m.public_ref === ref && m.proof.invalidated_at === null && (await asRoot(`select count(*)::int n from diploma_proofs where dossier_id = '${d1}'`))[0].n === 2);

  // ---------------------------------------------------------------- G. ancrage Merkle
  const d3 = await full2(S2, 's2b', { holder_name: 'Boris Tchami', diploma_number: 'B-2' });
  await db.exec(`reset role; select set_config('app.trust_signing_key', '${'k'.repeat(40)}', false)`);
  check('G0 deuxième diplôme validé', await verify(d3) === 'verified');
  check('G0 avec une clé de signature : preuve signée et vérifiable', (await mine(S2, d3)).proof.signature === 'valid');
  await as(S1);
  await fails('G1 un connecté ne prépare pas de lot', `select diploma_anchor_prepare()`, /permission denied/);
  await as(ADM);
  await fails('G1 même l administrateur ne confirme pas à la main', `select diploma_anchor_confirmed(gen_random_uuid(), 1, '${'a'.repeat(64)}', now(), '[]')`, /permission denied/);
  await fails('G1 statut d ancrage réservé', `select diploma_anchor_status() from (select set_config('request.jwt.claim.sub','${S1}',true)) x`, /administrateur/);
  await as(ADM);
  check('G2 preuves en attente (les invalidées sont exclues)', (await one(`select diploma_anchor_status() r`)).waiting === 2);
  await as(null, 'service_role');
  const batch = await one(`select diploma_anchor_prepare() r`);
  check('G3 lot de 2 feuilles', batch.leaves === 2, J(batch));
  check('G3 rien de plus à regrouper', await one(`select diploma_anchor_prepare() r`) === null);
  const leaves = await asRoot(`select content_hash h, merkle_path p from diploma_proofs where batch_id = '${batch.id}'`);
  const node = (l, r) => sha(Buffer.concat([Buffer.from([1]), Buffer.from(l, 'hex'), Buffer.from(r, 'hex')]));
  check('G3 chemins recalculés hors base = racine', leaves.every((x) => x.p.reduce((acc, s) => (s.side === 'L' ? node(s.hash, acc) : node(acc, s.hash)), x.h) === batch.root), J(leaves));
  await fails('G4 reçu vide refusé', `select diploma_anchor_submitted('${batch.id}', '[]')`, /Reçu manquant/);
  check('G4 non envoyé : pas confirmable', await one(`select diploma_anchor_confirmed('${batch.id}', 5, '${'a'.repeat(64)}', now(), null) r`) === false);
  await q(`select diploma_anchor_submitted('${batch.id}', '[{"calendar":"https://a.pool.opentimestamps.org","ots":"00"}]')`);
  v = await pub();
  check('G5 public : envoyé, chemin vérifié, pas encore confirmé', v.proof.anchor.status === 'submitted' && v.proof.anchor.path_ok === true && !v.proof.anchor.bitcoin_height, J(v.proof.anchor));
  await as(null, 'service_role');
  await fails('G5 bloc incomplet refusé', `select diploma_anchor_confirmed('${batch.id}', 0, 'x', now(), null)`, /incomplet/);
  check('G5 confirmation', await one(`select diploma_anchor_confirmed('${batch.id}', 850000, '${'b'.repeat(64)}', now(), null) r`) === true);
  v = await pub();
  check('G6 public : confirmé au bloc 850000', v.proof.anchor.status === 'confirmed' && v.proof.anchor.bitcoin_height === 850000);
  // arbres de 3 et 5 feuilles (nœud impair promu)
  await db.exec('reset role'); cur = [null, null];
  for (const n of [3, 5]) {
    for (let i = 0; i < n; i++) await db.exec(`insert into diploma_proofs (dossier_id, salt, content_hash, verified_at, invalidated_at) values ('${d3}', '${'c'.repeat(64)}', '${sha(`f${n}-${i}`)}', now(), now())`);
    await db.exec(`drop index if exists diploma_proofs_active_idx; update diploma_proofs set invalidated_at = null where batch_id is null and salt = '${'c'.repeat(64)}' and content_hash in (${[...Array(n).keys()].map((i) => `'${sha(`f${n}-${i}`)}'`)})`);
    const b = (await q(`select diploma_anchor_prepare() r`))[0].r;
    const ls = await q(`select content_hash h, merkle_path p, _diploma_root_from_path(content_hash, merkle_path) root from diploma_proofs where batch_id = '${b.id}'`);
    check(`G7 arbre de ${n} feuilles : chaque chemin redonne la racine`, b.leaves === n && ls.length === n && ls.every((x) => x.root === b.root && x.p.reduce((acc, s) => (s.side === 'L' ? node(s.hash, acc) : node(acc, s.hash)), x.h) === b.root), J(ls));
  }
  await db.exec(`delete from diploma_proofs where salt = '${'c'.repeat(64)}'; create unique index diploma_proofs_active_idx on diploma_proofs (dossier_id) where invalidated_at is null`);

  // ---------------------------------------------------------------- P. rubrique « Diplômes vérifiés » du passeport 360°
  const p360 = async (viewer) => { await as(viewer); return (await one(`select talent_passport_360('${S1}') r`))?.sections?.diplomes; };
  let mineP = await p360(S1);
  check('P1 titulaire : seul le diplôme validé figure, avec son lien puisque le partage QR est actif', mineP.shared && mineP.items.length === 1 && mineP.items[0].public_ref === ref, J(mineP));
  const other = await p360(S2);
  check('P2 privé par défaut : un autre compte ne voit rien', !other || other.shared === false, J(other));
  await as(S1); await q(`select talent_passport_share_set('diplomes', 'connectes')`);
  const seenBy = await p360(S2);
  check('P3 partagé aux comptes connectés : ni numéro, ni nom du document', seenBy.shared && seenBy.items.length === 1 && !/UD-2024-0042|AUTH-778|Ngo Bella/.test(J(seenBy.items)), J(seenBy));
  await as(S1); await q(`select diploma_share_set('${d1}', false, array['title'])`);
  check('P4 partage QR coupé : le diplôme reste listé, sans lien public', (await p360(S2)).items[0].public_ref === null);
  await as(S1); await q(`select diploma_share_set('${d1}', true, array['name','title','awarding_body','award_date','authentication'])`);
  await as(S1); await fails('P5 rubrique inconnue toujours refusée', `select talent_passport_share_set('numeros', 'connectes')`, /Rubrique inconnue/);

  // ---------------------------------------------------------------- H. suspension, limite de débit, suppression de compte
  const ds = await full2(SUS, 'sus', { diploma_number: 'S-9' });
  check('H1 validation du compte à suspendre', await verify(ds) === 'verified');
  await as(SUS); await q(`select diploma_share_set('${ds}', true, array['name'])`);
  const refS = (await mine(SUS, ds)).public_ref;
  await asRoot(`update profiles set suspended = true where id = '${SUS}'`);
  await as(SUS); await fails('H1 compte suspendu : aucun accès', `select diploma_mine()`, /indisponible/);
  check('H1 compte suspendu : vérification publique fermée', (await pub(refS)).found === false);
  await asRoot(`delete from certificate_checks`);
  await as(null, 'anon');
  for (let i = 0; i < 20; i++) await q(`select diploma_public_verify('${sha('devine' + i).slice(0, 32)}')`);
  check('H2 essais au hasard limités', (await pub()).limited === true);
  await asRoot(`delete from certificate_checks`);
  await db.exec('reset role'); cur = [null, null];
  // Même protection que Supabase : aucun effacement en SQL dans storage.objects. La suppression de compte doit quand même aboutir.
  await db.exec(`create or replace function _test_protect_delete() returns trigger language plpgsql as 'begin raise exception ''Direct deletion from storage tables is not allowed''; end';
    create trigger test_protect_delete before delete on storage.objects for each statement execute function _test_protect_delete()`);
  const files = (await q(`select count(*)::int n from storage.objects where bucket_id = 'diplomas-private' and name like '${S2}/%'`))[0].n;
  await db.exec(`update profiles set name = 'Compte supprimé' where id = '${S2}'`);
  check('H3 suppression de compte : dossiers, preuves et historique partent', (await q(`select (select count(*)::int from diploma_dossiers where owner_id = '${S2}') d, (select count(*)::int from diploma_proofs where dossier_id = '${d3}') p, (select count(*)::int from diploma_events where dossier_id = '${d3}') e`)).every((x) => !x.d && !x.p && !x.e));
  check('H4 ses fichiers privés sont inscrits dans la file de purge', files > 0 && (await q(`select count(*)::int n from storage_purge_queue where user_id = '${S2}' and bucket = 'diplomas-private' and done_at is null`))[0].n === files);
  check('H4 les fichiers des autres comptes ne sont pas inscrits', (await q(`select count(*)::int n from storage_purge_queue where user_id <> '${S2}'`))[0].n === 0);
  await as(S1);
  await fails('H5 file illisible par un compte', `select * from storage_purge_queue`, /permission denied/);
  await fails('H5 lecture de la file réservée au service', `select storage_purge_pending()`, /permission denied/);
  await fails('H5 compte rendu réservé au service', `select storage_purge_result(array[1]::bigint[])`, /permission denied/);
  await fails('H5 état réservé à l’équipe', `select storage_purge_status()`, /non autorisée/);
  await as(null, 'service_role');
  const todo = await one(`select storage_purge_pending() r`);
  await q(`select storage_purge_result(array[${todo[0].id}]::bigint[], 'panne')`);
  await q(`select storage_purge_result(array[${todo.slice(1).map((x) => x.id).join(',')}]::bigint[])`);
  const rest = await one(`select storage_purge_pending() r`);
  check('H6 un échec reste dans la file, le reste est soldé', todo.length === files && rest.length === 1 && rest[0].id === todo[0].id);
  await as(ADM);
  const st = await one(`select storage_purge_status() r`);
  check('H6 état visible par l’administrateur', st.pending === 1 && st.failed === 1 && st.done === files - 1, J(st));
  await db.exec('reset role'); cur = [null, null];
  await db.exec(`drop trigger test_protect_delete on storage.objects`);
  check('H3 les autres dossiers restent', (await q(`select count(*)::int n from diploma_dossiers where owner_id = '${S1}'`))[0].n === 1);

  // ---------------------------------------------------------------- J. dépôt sans authentification officielle
  await db.exec('reset role'); cur = [null, null];
  await as(S1);
  await fails('J1 statut d’authentification inconnu', save(null, { authentication_status: 'certifie' }), /Statut d.authentification inconnu/);
  const carte = await one(save(null, { kind: 'student_card', title: 'Carte étudiante 2026', level: '', academic_year: '', award_date: '', authenticating_body: '', authentication_reference: '', authentication_date: '', diploma_number: 'CE-77' }));
  await fails('J2 carte étudiante : niveau, année et document demandés, aucune authentification', `select diploma_submit('${carte}')`, /^(?!.*authentification).*niveau.*année académique.*document original/);
  await q(save(carte, { kind: 'student_card', title: 'Carte étudiante 2026', level: 'DUT', academic_year: '2025-2026', establishment: 'IUT de Douala', award_date: '', authenticating_body: '', authentication_reference: '', authentication_date: '', diploma_number: 'CE-77' }));
  await q(put(S1, carte, 'carte.jpg', 'image/jpeg')); await q(add(carte, 'diploma', `${S1}/${carte}/carte.jpg`, sha('carte'), 'carte.jpg'));
  check('J3 envoi accepté sans code ni preuve officielle', await one(`select diploma_submit('${carte}') r`) === 'submitted');
  await as(ADM);
  const ligne = (await one(`select diploma_admin_queue() r`)).find((x) => x.id === carte);
  check('J4 file : type, niveau, filière et statut d’authentification', ligne && ligne.kind === 'student_card' && ligne.level === 'DUT' && ligne.field === 'Informatique' && ligne.authentication_status === 'not_authenticated', J(ligne));
  check('J5 validation avec les trois contrôles utiles', await verify(carte, '{"readable":true,"identity":true,"references":true,"duplicates":true}') === 'verified');
  await as(S1); await q(`select diploma_share_set('${carte}', true, array['title','field'])`);
  const mc = await mine(S1, carte);
  await as(null, 'anon');
  const vc = await one(`select diploma_public_verify('${mc.public_ref}') r`);
  check('J6 page publique : non authentifié officiellement, dit tel quel', vc.status === 'verified' && vc.authentication_status === 'not_authenticated' && vc.level === 'DUT' && !('authenticating_body' in vc), J(vc));
  await db.exec('reset role'); cur = [null, null];

  // ---------------------------------------------------------------- I. rejeu
  const snap = () => q(`select (select count(*)::int from diploma_dossiers) d, (select count(*)::int from diploma_documents) f, (select count(*)::int from diploma_proofs) p, (select count(*)::int from diploma_events) e, (select count(*)::int from pg_policies where tablename = 'objects' and policyname like 'diplômes%') pol`);
  const before = await snap();
  for (const f of fs.readdirSync(path.join(here, '..', '..', 'migrations')).filter((x) => x.startsWith('202612050')).sort()) {
    try { await db.exec(fs.readFileSync(path.join(here, '..', '..', 'migrations', f), 'utf8')); check(`I1 rejeu sans erreur : ${f}`, true); } catch (e) { check(`I1 rejeu sans erreur : ${f}`, false, e.message); }
  }
  const after = await snap();
  check('I2 rejeu sans effet sur les données ni les politiques', J(before) === J(after) && after[0].pol === 3, J([before, after]));

  console.log(`\nRÉSULTAT f037_diplomes : ${ok} OK, ${ko} ECHEC`);
}
