// Scénario PGlite H14b · lot ORGA : cycle de vie des besoins (expiration, archive, retrait), objectif en nombre de personnes, médias d'un besoin (table + stockage),
// dossier de mission lu par une fonction, indicateurs réels d'une organisation. Cas autorisés ET refusés, isolation entre organisations, anonyme refusé, rejeu des migrations.
//   cd supabase/tests/marketplace_pglite && node replay.mjs all ./h14b_orga_besoins.mjs   (compter les lignes ECHEC / ERREUR : le code de sortie est toujours 0)
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

let ok = 0, ko = 0;
const here = path.dirname(fileURLToPath(import.meta.url));
export async function run(db) {
  await db.exec('drop trigger if exists trg_need_media_required on missions'); // cette suite vérifie d'autres règles : le média obligatoire est testé dans besoin_media.mjs
  const rawExec = db.exec.bind(db);
  db.exec = (s) => (s === 'reset role' ? rawExec("reset role; select set_config('request.jwt.claim.sub', '', false)") : rawExec(s));
  const U = (n) => `00000000-0000-0000-0000-0000000014${String(n).padStart(2, '0')}`;
  let cur = [null, null];
  const as = async (uid, role = 'authenticated') => { cur = [uid, role]; await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${uid ?? ''}', false)`); if (role) await db.exec(`set role ${role}`); };
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };
  const asRoot = async (sql) => { await db.exec('reset role'); const r = await q(sql); if (cur[0] || cur[1]) await as(cur[0], cur[1]); return r; };
  const notifs = async (uid, title) => (await asRoot(`select count(*)::int n from notifications where user_id = '${uid}' and title = '${title.replace(/'/g, "''")}'`))[0].n;
  const J = (x) => JSON.stringify(x);

  // ------------------------------------------------------------------ comptes
  // O propriétaire (organisation approuvée) ; AD administrateur d'équipe ; FI finance ; VW lecteur ; O2 autre organisation + A2 son administrateur ; O3 organisation non approuvée
  // S1 à S4 talents éligibles ; S5 étudiant sans téléphone vérifié ; D département ; ADM administrateur
  await db.exec('reset role');
  const roles = { 1: ['company', 'Orange Cameroun'], 2: ['student', 'Alice Talent'], 3: ['student', 'Bob Talent'], 4: ['student', 'Carl Talent'], 5: ['student', 'Dina Talent'], 6: ['student', 'Eli Libre'],
    7: ['company', 'Xena Corp'], 8: ['client', 'Admin Equipe'], 9: ['client', 'Finance Equipe'], 10: ['client', 'Lecteur Equipe'], 11: ['client', 'Admin Xena'], 12: ['admin', 'Super Admin'], 13: ['company', 'Brouillon SA'] };
  for (const [n, [r, nm]] of Object.entries(roles)) {
    await db.exec(`insert into auth.users(id,email) values ('${U(n)}','u${n}@t.cm'); insert into profiles(id,name,role,email) values ('${U(n)}','${nm}','${r}','u${n}@t.cm')`);
  }
  const O = U(1), S1 = U(2), S2 = U(3), S3 = U(4), S4 = U(5), S5 = U(6), O2 = U(7), AD = U(8), FI = U(9), VW = U(10), A2 = U(11), ADM = U(12), O3 = U(13);
  await db.exec(`update profiles set phone = '69014' || right(id::text, 4), phone_verified = true, certification = 'approved' where id in ('${S1}', '${S2}', '${S3}', '${S4}')`);
  await db.exec(`update profiles set is_test = true where id in ('${O}', '${O2}')`);
  await db.exec(`insert into company_profiles (owner_id, company_name, status, sector, city) values ('${O}', 'Orange Cameroun', 'approved', 'Telecoms', 'Douala'), ('${O2}', 'Xena Corp', 'approved', 'Conseil', 'Yaounde'), ('${O3}', 'Brouillon SA', 'draft', 'Divers', 'Douala')`);
  await db.exec(`insert into company_members (owner_id, user_id, role, status, joined_at) values
    ('${O}', '${AD}', 'admin', 'active', now()), ('${O}', '${FI}', 'finance', 'active', now()), ('${O}', '${VW}', 'viewer', 'active', now()), ('${O2}', '${A2}', 'admin', 'active', now())`);
  await db.exec(`grant select, insert, update, delete on storage.objects to anon, authenticated; grant select, insert, update, delete on storage.buckets to anon, authenticated; grant usage on schema public to service_role`);

  const need = (t, o = {}) => `select save_mission(null, '${t}', 'Un besoin decrit avec plus de vingt caracteres', ${o.min ?? 50000}, ${o.max ?? 100000}, '${o.deadline ?? '2099-01-31'}', ${o.publish ?? true}, 'besoin') id`;
  const mk = async (uid, t, o) => { await as(uid); return (await q(need(t, o)))[0].id; };
  const st = async (id) => (await asRoot(`select status, archive_reason, archived_at is not null as archived, target_count from missions where id = '${id}'`))[0];
  const propose = async (uid, m, amount = 50000) => { await as(uid); return (await q(`select propose_on_mission('${m}', ${amount}, 7, 'Je peux le faire') id`))[0].id; };

  // ================================================================== A. ÉCHÉANCE : EXPIRATION, ARCHIVE CONSULTABLE, REPUBLICATION
  const a1 = await mk(O, 'Besoin a echeance');
  const pa1 = await propose(S1, a1);
  await as(S1);
  check('A1 talent : le besoin futur est dans la liste des besoins ouverts', (await q(`select open_needs() r`))[0].r.some((x) => x.id === a1));
  await asRoot(`update missions set deadline = '2020-01-01' where id = '${a1}'`);
  check('A1 le trigger existant renseigne deadline_date', (await asRoot(`select deadline_date::text d from missions where id = '${a1}'`))[0].d === '2020-01-01');
  await as(S1);
  check('A2 talent : un besoin dont l echeance est passee n est plus propose (meme avant l archivage)', !(await q(`select open_needs() r`))[0].r.some((x) => x.id === a1));
  await as(S2);
  await fails('A2 talent : proposer apres l echeance est refuse', `select propose_on_mission('${a1}', 40000, 5, 'tard')`, /arrivé à échéance/);
  check('A2 le besoin est encore « published » tant que rien ne l archive', (await st(a1)).status === 'published');
  await as(VW);
  const ov = (await q(`select needs_overview('${O}') r`))[0].r;
  const n1 = ov.needs.find((x) => x.id === a1);
  check('A3 la lecture de « Mes besoins » archive les besoins echus : statut expired, motif deadline, date d archivage', n1 && n1.status === 'expired' && n1.archive_reason === 'deadline' && n1.archived_at, J(n1));
  check('A3 le lecteur lit sans pouvoir decider', ov.my_role === 'viewer' && ov.can_decide === false);
  check('A3 aucune donnee supprimee : la proposition en attente est conservee', (await asRoot(`select status from mission_proposals where id = '${pa1}'`))[0].status === 'submitted');
  check('A3 le proprietaire est prevenu une fois', await notifs(O, 'Besoin terminé') === 1);
  check('A3 le talent qui avait propose est prevenu une fois', await notifs(S1, 'Besoin terminé') === 1);
  await as(VW);
  await q(`select needs_overview('${O}')`);
  check('A3 relecture : pas de seconde notification', await notifs(O, 'Besoin terminé') === 1 && await notifs(S1, 'Besoin terminé') === 1);
  await as(A2);
  await fails('A4 une autre organisation ne lit pas « Mes besoins » de l organisation', `select needs_overview('${O}')`, /Accès refusé/);
  check('A4 une autre organisation voit ses propres besoins (aucun)', (await q(`select needs_overview() r`))[0].r.needs.length === 0);
  await as(S1);
  await fails('A4 un talent n a aucune vue organisation', `select needs_overview('${O}')`, /Accès refusé/);
  await as(null, 'anon');
  await fails('A4 anonyme : needs_overview refuse', `select needs_overview()`, /permission denied/);
  await as(O);
  await fails('A4 une tache planifiee n est pas appelable par un utilisateur', `select needs_expire_due()`, /permission denied/);
  await as(null, 'service_role');
  check('A4 la tache planifiee (service) fonctionne et n archive rien de plus', (await q(`select needs_expire_due() n`))[0].n === 0);
  await as(VW);
  await fails('A5 un lecteur ne republie pas', `select need_reopen('${a1}', '2099-02-01')`, /Réservé au propriétaire/);
  await as(FI);
  await fails('A5 la finance ne republie pas', `select need_reopen('${a1}', '2099-02-01')`, /Réservé au propriétaire/);
  await as(A2);
  await fails('A5 une autre organisation ne republie pas', `select need_reopen('${a1}', '2099-02-01')`, /Besoin introuvable/);
  await as(AD);
  await fails('A5 republier sans date a venir est refuse', `select need_reopen('${a1}', '2020-05-05')`, /nouvelle échéance à venir/);
  await fails('A5 republier sans date est refuse', `select need_reopen('${a1}')`, /nouvelle échéance à venir/);
  check('A5 un administrateur d equipe republie avec une nouvelle date', (await q(`select need_reopen('${a1}', '2099-02-01') r`))[0].r.status === 'published');
  const sa1 = await st(a1);
  check('A5 republie : statut published, plus archive', sa1.status === 'published' && !sa1.archived && sa1.archive_reason === null, J(sa1));
  check('A5 la proposition en attente est toujours la', (await asRoot(`select status from mission_proposals where id = '${pa1}'`))[0].status === 'submitted');
  await as(AD);
  check('A5 republier un besoin deja ouvert ne change rien', (await q(`select need_reopen('${a1}') r`))[0].r.status === 'published');

  // ================================================================== B. RETRAIT / SUPPRESSION LOGIQUE
  const bd = await mk(O, 'Brouillon a supprimer', { publish: false });
  await as(VW);
  await fails('B1 un lecteur ne retire pas', `select need_archive('${bd}')`, /Réservé au propriétaire/);
  await as(A2);
  await fails('B1 une autre organisation ne retire pas', `select need_archive('${bd}')`, /Besoin introuvable/);
  await as(S1);
  await fails('B1 un talent ne retire pas', `select need_archive('${bd}')`, /Besoin introuvable|Réservé/);
  await as(null, 'anon');
  await fails('B1 anonyme : refuse', `select need_archive('${bd}')`, /permission denied/);
  await as(O);
  const r1 = (await q(`select need_archive('${bd}') r`))[0].r;
  check('B2 suppression d un brouillon : archive « deleted », ligne conservee', r1.status === 'cancelled' && r1.archive_reason === 'deleted' && (await st(bd)).archived);
  check('B2 idempotent : meme reponse au second appel', (await q(`select need_archive('${bd}') r`))[0].r.status === 'cancelled');
  check('B2 le besoin archive reste consultable dans « Mes besoins »', (await q(`select needs_overview() r`))[0].r.needs.some((x) => x.id === bd && x.status === 'cancelled'));
  check('B2 republier un brouillon supprime le remet en brouillon', (await q(`select need_reopen('${bd}') r`))[0].r.status === 'draft' && (await st(bd)).status === 'draft');
  const bp = await mk(O, 'Besoin sans proposition');
  check('B3 publie sans proposition : retrait immediat sans confirmation', (await q(`select need_archive('${bp}') r`))[0].r.archive_reason === 'withdrawn');
  const bq = await mk(O, 'Besoin avec propositions');
  const pq1 = await propose(S1, bq), pq2 = await propose(S2, bq);
  await as(O);
  await fails('B4 des propositions en attente : confirmation exigee', `select need_archive('${bq}')`, /Confirmation requise : 2 proposition/);
  check('B4 rien n a change sans confirmation', (await st(bq)).status === 'published');
  const rq = (await q(`select need_archive('${bq}', 'withdraw', true) r`))[0].r;
  check('B4 retrait confirme : 2 propositions declinees et auteurs prevenus', rq.declined === 2 && await notifs(S1, 'Besoin retiré') === 1 && await notifs(S2, 'Besoin retiré') === 1, J(rq));
  check('B4 aucune proposition supprimee (conservees, declinees)', (await asRoot(`select count(*)::int n from mission_proposals where mission_id = '${bq}' and status = 'declined'`))[0].n === 2);
  await as(S1);
  check('B4 le besoin retire n est plus propose aux talents', !(await q(`select open_needs() r`))[0].r.some((x) => x.id === bq));
  await fails('B4 on ne propose plus sur un besoin retire', `select propose_on_mission('${bq}', 40000, 5, 'tard')`, /ne reçoit plus/);
  // besoin attribué (objectif 1) : circuit d'origine
  const bs = await mk(O, 'Besoin attribue');
  const pbs = await propose(S3, bs, 90000);
  await as(O);
  check('B5 objectif 1 : l acceptation garde le circuit d origine (mission attribuee, 3 jalons, un accord)', (await q(`select decide_proposal('${pbs}', true) r`))[0].r === 'accepted'
    && (await asRoot(`select (select status from missions where id = '${bs}') s, (select count(*)::int from mission_milestones where mission_id = '${bs}') j, (select count(*)::int from mission_agreements where mission_id = '${bs}') a`)).every((x) => x.s === 'assigned' && x.j === 3 && x.a === 1));
  await as(O);
  await fails('B5 un besoin attribue ne se retire pas ici', `select need_archive('${bs}', 'withdraw', true)`, /déjà attribué/);
  await fails('B5 ... ni ne se cloture ici', `select need_archive('${bs}', 'close', true)`, /déjà attribué/);
  await as(S3);
  check('B5 la mission attribuee est dans « Mes missions » du prestataire', (await q(`select my_missions() r`))[0].r.some((x) => x.id === bs));
  await as(O);
  check('B5 mission_cancel d origine inchange : besoin attribue refuse', await (async () => { try { await q(`select mission_cancel('${bs}')`); return false; } catch (e) { return /déjà attribué/.test(e.message); } })());

  // ================================================================== C. OBJECTIF : N PERSONNES, COMPTEUR REEL
  const g = await mk(O, 'Besoin de trois personnes');
  await as(VW);
  await fails('C1 un lecteur ne change pas l objectif', `select need_set_details('${g}', 'Génie Informatique', null, 3)`, /Réservé au propriétaire/);
  await as(A2);
  await fails('C1 une autre organisation ne change pas l objectif', `select need_set_details('${g}', null, null, 3)`, /Besoin introuvable/);
  await as(S1);
  await fails('C1 un talent ne change pas l objectif', `select need_set_details('${g}', null, null, 3)`, /Besoin introuvable|Réservé/);
  await as(null, 'anon');
  await fails('C1 anonyme refuse', `select need_set_details('${g}', null, null, 3)`, /permission denied/);
  await as(O);
  await fails('C2 objectif 0 refuse', `select need_set_details('${g}', null, null, 0)`, /compris entre 1 et 10 000/);
  await fails('C2 objectif 10001 refuse', `select need_set_details('${g}', null, null, 10001)`, /compris entre 1 et 10 000/);
  const d1 = (await q(`select need_set_details('${g}', 'Application mobile', 'Génie Informatique', 3) r`))[0].r;
  check('C2 detail enregistre : categorie, filiere, objectif', d1.category === 'Application mobile' && d1.filiere === 'Génie Informatique' && d1.target_count === 3 && d1.reached === 0, J(d1));
  check('C2 passer null laisse la valeur', (await q(`select need_set_details('${g}', null, null, null) r`))[0].r.target_count === 3);
  check('C2 chaine vide efface la categorie', (await q(`select need_set_details('${g}', '', null, null) r`))[0].r.category === null);
  await q(`select need_set_details('${g}', 'Application mobile', null, null)`);
  const pg = [];
  for (const [i, s] of [S1, S2, S3, S4].entries()) pg.push(await propose(s, g, 60000 + i));
  await as(S1);
  const od = (await q(`select open_needs() r`))[0].r.find((x) => x.id === g);
  check('C3 liste des talents : objectif et compteur reels (0 sur 3), categorie et filiere', od && od.target_count === 3 && od.reached === 0 && od.category === 'Application mobile' && od.filiere === 'Génie Informatique', J(od));
  await as(AD);
  check('C3 un administrateur d equipe retient la premiere personne : le besoin reste ouvert', (await q(`select decide_proposal('${pg[0]}', true) r`))[0].r === 'accepted' && (await st(g)).status === 'published');
  check('C3 collectif : aucun jalon ni accord cree', (await asRoot(`select (select count(*)::int from mission_milestones where mission_id = '${g}') j, (select count(*)::int from mission_agreements where mission_id = '${g}') a`)).every((x) => x.j === 0 && x.a === 0));
  check('C3 la personne retenue est prevenue (1 sur 3)', await notifs(S1, 'Proposition acceptée') === 1);
  await as(O);
  const ov2 = (await q(`select needs_overview() r`))[0].r.needs.find((x) => x.id === g);
  check('C3 « Mes besoins » : 1 atteint sur 3, 3 en attente', ov2.reached === 1 && ov2.target_count === 3 && ov2.pending === 3, J([ov2.reached, ov2.target_count, ov2.pending]));
  await fails('C3 l objectif ne passe pas sous les personnes deja retenues', `select need_set_details('${g}', null, null, 1)`, /dépasser le nombre de personnes déjà retenues/);
  check('C3 un objectif plus grand est possible', (await q(`select need_set_details('${g}', null, null, 4) r`))[0].r.target_count === 4);
  await q(`select need_set_details('${g}', null, null, 3)`);
  await as(S2);
  await fails('C3 un talent ne decide pas', `select decide_proposal('${pg[1]}', true)`, /Proposition introuvable/);
  await as(A2);
  await fails('C3 une autre organisation ne decide pas', `select decide_proposal('${pg[1]}', true)`, /Proposition introuvable/);
  await as(O);
  await q(`select decide_proposal('${pg[1]}', true)`);
  check('C4 deuxieme personne : 2 sur 3, besoin toujours ouvert', (await q(`select needs_overview() r`))[0].r.needs.find((x) => x.id === g).reached === 2 && (await st(g)).status === 'published');
  check('C4 refuser une proposition ne compte pas', (await q(`select decide_proposal('${pg[3]}', false, 'Profil different') r`))[0].r === 'declined');
  await q(`select decide_proposal('${pg[2]}', true)`);
  const sg = await st(g);
  check('C5 objectif atteint : besoin termine, archive, motif goal_reached', sg.status === 'completed' && sg.archive_reason === 'goal_reached' && sg.archived, J(sg));
  check('C5 le proprietaire est prevenu de l objectif atteint', await notifs(O, 'Objectif atteint') === 1);
  await as(O);
  await fails('C5 une personne de plus : refuse', `select decide_proposal('${pg[3]}', true)`, /déjà traitée|déjà attribué/);
  await as(S1);
  check('C5 un besoin collectif termine n est pas une mission en cours du prestataire', !(await q(`select my_missions() r`))[0].r.some((x) => x.id === g));
  check('C5 il n est plus dans la liste des besoins ouverts', !(await q(`select open_needs() r`))[0].r.some((x) => x.id === g));
  await as(O);
  check('C5 il reste consultable dans « Mes besoins » (completed, 3 sur 3)', (await q(`select needs_overview() r`))[0].r.needs.some((x) => x.id === g && x.status === 'completed' && x.reached === 3));
  await fails('C5 un besoin termine par objectif ne se republie pas', `select need_reopen('${g}', '2099-03-01')`, /ne peut pas être republié/);
  await fails('C5 ... ni ne se modifie', `select need_set_details('${g}', null, null, 5)`, /n'est plus modifiable|n''est plus modifiable/);
  // clôture anticipée
  const gc = await mk(O, 'Besoin collectif cloture avant objectif');
  await as(O);
  await q(`select need_set_details('${gc}', null, null, 10)`);
  const pc1 = await propose(S1, gc), pc2 = await propose(S2, gc);
  await as(O);
  await q(`select decide_proposal('${pc1}', true)`);
  await fails('C6 retirer un besoin avec une personne retenue est refuse', `select need_archive('${gc}', 'withdraw', true)`, /Des personnes sont déjà retenues \(1\)/);
  await fails('C6 cloturer avec une proposition en attente demande confirmation', `select need_archive('${gc}', 'close')`, /Confirmation requise : 1 proposition/);
  const rc = (await q(`select need_archive('${gc}', 'close', true) r`))[0].r;
  check('C6 cloture anticipee : completed / closed_by_owner, proposition en attente declinee', rc.status === 'completed' && rc.archive_reason === 'closed_by_owner' && rc.declined === 1 && (await notifs(S2, 'Besoin clôturé')) === 1, J(rc));
  check('C6 la personne retenue reste acceptee (aucune donnee perdue)', (await asRoot(`select status from mission_proposals where id = '${pc1}'`))[0].status === 'accepted');
  await fails('C6 cloturer un besoin sans personne retenue est refuse', `select need_archive('${(await mk(O, 'Sans retenu'))}', 'close', true)`, /dont des personnes sont déjà retenues/);

  // ================================================================== D. MEDIAS D'UN BESOIN
  const dm = await mk(O, 'Besoin avec medias');
  const dr = await mk(O, 'Brouillon avec media', { publish: false });
  const obj = (name, uid = O) => asRoot(`insert into storage.objects (bucket_id, name, metadata) values ('need-media', '${uid}/${name}', '{}'::jsonb)`);
  await obj('maquette.png'); await obj('demo.mp4'); await obj('slides.pdf'); await obj('cahier.docx'); await obj('virus.exe'); await obj('brouillon.png'); await obj('trop.png');
  const add = (m, kind, file, mime, size, uid = O, cap = '') => `select need_media_add('${m}', '${kind}', '${uid}/${file}', '${file}', '${mime}', ${size}, '${cap}') id`;
  await as(VW);
  await fails('D1 un lecteur ne joint rien', add(dm, 'image', 'maquette.png', 'image/png', 1000), /Réservé au propriétaire/);
  await as(A2);
  await fails('D1 une autre organisation ne joint rien', add(dm, 'image', 'maquette.png', 'image/png', 1000), /Besoin introuvable/);
  await as(S1);
  await fails('D1 un talent ne joint rien', add(dm, 'image', 'maquette.png', 'image/png', 1000), /Besoin introuvable|Réservé/);
  await as(null, 'anon');
  await fails('D1 anonyme refuse', add(dm, 'image', 'maquette.png', 'image/png', 1000), /permission denied/);
  await as(O);
  await fails('D2 type de media inconnu', add(dm, 'audio', 'maquette.png', 'image/png', 1000), /Type de média inconnu/);
  await fails('D2 fichier non depose', add(dm, 'image', 'absent.png', 'image/png', 1000), /Fichier non déposé/);
  await fails('D2 fichier hors de son dossier', `select need_media_add('${dm}', 'image', '${S1}/maquette.png', 'maquette.png', 'image/png', 1000, '')`, /Chemin de fichier invalide/);
  await fails('D2 executable refuse', add(dm, 'document', 'virus.exe', 'application/zip', 1000), /Type de fichier refusé/);
  await fails('D2 format qui ne convient pas au type (video declaree, image envoyee)', add(dm, 'video', 'maquette.png', 'image/png', 1000), /ne convient pas/);
  await fails('D2 image trop lourde (6 Mo)', add(dm, 'image', 'trop.png', 'image/png', 6291456), /trop lourd ou vide \(5 Mo/);
  await fails('D2 fichier vide', add(dm, 'image', 'trop.png', 'image/png', 0), /trop lourd ou vide/);
  await fails('D2 lien http refuse', `select need_media_add('${dm}', 'link', 'http://github.com/x/y', '', '', 0, '')`, /commençant par https/);
  await fails('D2 lien javascript refuse', `select need_media_add('${dm}', 'link', 'javascript:alert(1)', '', '', 0, '')`, /commençant par https/);
  const mi = (await q(add(dm, 'image', 'maquette.png', 'image/png', 1000, O, 'Maquette ecran 1')))[0].id;
  const mv = (await q(add(dm, 'video', 'demo.mp4', 'video/mp4', 20000000)))[0].id;
  const ms = (await q(add(dm, 'slides', 'slides.pdf', 'application/pdf', 3000000)))[0].id;
  const md = (await q(add(dm, 'document', 'cahier.docx', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document', 100000)))[0].id;
  const ml = (await q(`select need_media_add('${dm}', 'link', 'https://github.com/orange/depot', 'Depot de code', '', 0, 'Depot de code') id`))[0].id;
  check('D3 cinq medias de types differents enregistres (image, video, slides, document, lien)', (await asRoot(`select count(*)::int n from need_media where mission_id = '${dm}'`))[0].n === 5);
  await fails('D3 le meme fichier ne se joint pas deux fois', add(dm, 'image', 'maquette.png', 'image/png', 1000), /duplicate|unique|need_media_path/);
  await obj('v2.mp4'); await obj('v3.mp4'); await q(add(dm, 'video', 'v2.mp4', 'video/mp4', 1000));
  await fails('D3 limite par type : une 3e video est refusee (2 au plus)', add(dm, 'video', 'v3.mp4', 'video/mp4', 1000), /Limite atteinte pour ce type de média \(2 au plus\)/);
  await as(AD);
  await obj('ad.png', AD);
  await as(AD);
  check('D3 un administrateur d equipe joint aussi un media (dans son propre dossier)', (await q(add(dm, 'image', 'ad.png', 'image/png', 2000, AD)))[0].id !== undefined);
  // lecture par RLS
  await as(S1);
  check('D4 un talent voit les medias d un besoin publie (table)', (await q(`select count(*)::int n from need_media where mission_id = '${dm}'`))[0].n === 7);
  check('D4 la liste des besoins ouverts expose les medias, la categorie et l objectif', (await q(`select open_needs() r`))[0].r.find((x) => x.id === dm).media.length === 7);
  check('D4 un talent lit le fichier du compartiment (politique de stockage)', (await q(`select count(*)::int n from storage.objects where bucket_id = 'need-media' and name = '${O}/maquette.png'`))[0].n === 1);
  await as(S5);
  check('D4 un etudiant non eligible voit aussi les besoins publies (role)', (await q(`select count(*)::int n from need_media where mission_id = '${dm}'`))[0].n === 7);
  await as(A2);
  check('D4 une autre organisation ne voit aucun media (table)', (await q(`select count(*)::int n from need_media where mission_id = '${dm}'`))[0].n === 0);
  check('D4 ... ni le fichier (stockage)', (await q(`select count(*)::int n from storage.objects where bucket_id = 'need-media' and name = '${O}/maquette.png'`))[0].n === 0);
  await as(null, 'anon');
  await fails('D4 anonyme : table need_media refusee', `select count(*) from need_media`, /permission denied/);
  check('D4 anonyme : aucun fichier du compartiment', (await q(`select count(*)::int n from storage.objects where bucket_id = 'need-media'`))[0].n === 0);
  await as(VW);
  check('D4 un lecteur de l organisation voit les medias', (await q(`select count(*)::int n from need_media where mission_id = '${dm}'`))[0].n === 7);
  // brouillon : invisible des talents
  await as(O);
  await q(add(dr, 'image', 'brouillon.png', 'image/png', 1000));
  await as(S1);
  check('D5 media d un brouillon : invisible d un talent (table)', (await q(`select count(*)::int n from need_media where mission_id = '${dr}'`))[0].n === 0);
  check('D5 ... et son fichier non lisible (stockage)', (await q(`select count(*)::int n from storage.objects where bucket_id = 'need-media' and name = '${O}/brouillon.png'`))[0].n === 0);
  await as(O);
  check('D5 le proprietaire lit son brouillon', (await q(`select count(*)::int n from need_media where mission_id = '${dr}'`))[0].n === 1);
  // dépôt dans le stockage
  await as(S1);
  await fails('D6 stockage : depot refuse dans le dossier d un autre', `insert into storage.objects (bucket_id, name, metadata) values ('need-media', '${O}/intrus.png', '{}'::jsonb)`, /row-level|violates/);
  check('D6 stockage : depot accepte dans son dossier', (await q(`insert into storage.objects (bucket_id, name, metadata) values ('need-media', '${S1}/mien.png', '{}'::jsonb) returning name`)).length === 1);
  await as(null, 'anon');
  await fails('D6 stockage : anonyme ne depose pas', `insert into storage.objects (bucket_id, name, metadata) values ('need-media', '${O}/anon.png', '{}'::jsonb)`, /row-level|permission denied|violates/);
  check('D6 le compartiment est prive et limite aux types prevus', await (async () => { const b = (await asRoot(`select public, file_size_limit, allowed_mime_types from storage.buckets where id = 'need-media'`))[0]; return b.public === false && b.file_size_limit === 52428800 && b.allowed_mime_types.includes('video/mp4') && !b.allowed_mime_types.includes('application/x-msdownload'); })());
  // retrait
  await as(VW);
  await fails('D7 un lecteur ne retire pas un media', `select need_media_remove('${mi}')`, /Réservé au propriétaire/);
  await as(A2);
  await fails('D7 une autre organisation ne retire pas un media', `select need_media_remove('${mi}')`, /Média introuvable/);
  await as(O);
  check('D7 retrait logique d un media', (await q(`select need_media_remove('${mi}') r`))[0].r === 'removed' && (await asRoot(`select removed_at is not null r from need_media where id = '${mi}'`))[0].r);
  check('D7 idempotent', (await q(`select need_media_remove('${mi}') r`))[0].r === 'removed');
  await as(S1);
  check('D7 le media retire n est plus visible d un talent (table et stockage)', (await q(`select count(*)::int n from need_media where id = '${mi}'`))[0].n === 0 && (await q(`select count(*)::int n from storage.objects where name = '${O}/maquette.png'`))[0].n === 0);
  check('D7 la ligne existe toujours (aucune suppression)', (await asRoot(`select count(*)::int n from need_media where id = '${mi}'`))[0].n === 1);
  // besoin attribué : plus de modification des médias
  await as(O);
  await fails('D8 besoin attribue : on ne joint plus de media', add(bs, 'image', 'maquette.png', 'image/png', 1000), /n'est plus modifiable|n''est plus modifiable/);
  const m12 = await mk(O, 'Besoin douze medias');
  for (let i = 0; i < 8; i++) { await obj(`i${i}.png`); await as(O); await q(add(m12, 'image', `i${i}.png`, 'image/png', 100)); }
  for (let i = 0; i < 2; i++) { await obj(`w${i}.mp4`); await as(O); await q(add(m12, 'video', `w${i}.mp4`, 'video/mp4', 100)); }
  for (let i = 0; i < 2; i++) { await obj(`s${i}.pdf`); await as(O); await q(add(m12, 'slides', `s${i}.pdf`, 'application/pdf', 100)); }
  await obj('d0.pdf'); await obj('i8.png'); await as(O);
  await fails('D8 limite de douze medias par besoin (verifiee avant la limite par type)', add(m12, 'document', 'd0.pdf', 'application/pdf', 100), /Douze médias au plus/);
  await fails('D8 limite par type : une 9e image est refusee', add(m12, 'image', 'i8.png', 'image/png', 100), /Douze médias|Limite atteinte pour ce type de média \(8 au plus\)/);

  // ================================================================== E. DOSSIER DE MISSION (une seule lecture) ET INDICATEURS
  await as(S3);
  await q(`select send_mission_message('${bs}', 'Bonjour, je demarre', null)`);
  await as(O);
  await q(`select send_mission_message('${bs}', 'Parfait, merci', null)`);
  await asRoot(`insert into storage.objects (bucket_id, name, metadata) values ('project-files', '${S3}/brief.pdf', '{}'::jsonb)`);
  await as(S3);
  const fid = (await q(`select register_file('mission', '${bs}', '${S3}/brief.pdf', 'brief.pdf', 'application/pdf', 5000) id`))[0].id;
  await q(`select send_mission_message('${bs}', 'Fichier ajouté au dossier', '${fid}')`);
  const dos = (await q(`select mission_dossier('${bs}') r`))[0].r;
  check('E1 etudiant retenu : en-tete, role prestataire, interlocuteur = organisation', dos.mission.role === 'provider' && dos.mission.counterpart === 'Orange Cameroun' && dos.mission.status === 'assigned', J(dos.mission));
  check('E1 trois messages dans l ordre, le mien marque, fichier joint decrit', dos.messages.length === 3 && dos.messages[0].mine === true && dos.messages[1].mine === false && dos.messages[2].file && dos.messages[2].file.name === 'brief.pdf', J(dos.messages));
  check('E1 il peut ecrire, la liste des fichiers du dossier est remplie', dos.can_write === true && dos.files.length === 1);
  check('E1 la liste de mes dossiers contient la mission, avec le nombre de messages', (await q(`select my_dossiers() r`))[0].r.some((x) => x.id === bs && x.role === 'provider' && x.messages === 3));
  await as(O);
  const dosO = (await q(`select mission_dossier('${bs}') r`))[0].r;
  check('E2 client : role client, interlocuteur = le prestataire retenu', dosO.mission.role === 'client' && dosO.mission.counterpart === 'Carl T.', J(dosO.mission));
  await as(VW);
  const dosV = (await q(`select mission_dossier('${bs}') r`))[0].r;
  check('E2 lecteur de l equipe : lit le dossier, n ecrit pas', dosV.mission.role === 'team' && dosV.can_write === false && dosV.messages.length === 3);
  check('E2 le lecteur voit le dossier dans sa liste', (await q(`select my_dossiers() r`))[0].r.some((x) => x.id === bs && x.role === 'team'));
  await as(AD);
  check('E2 un administrateur d equipe peut ecrire', (await q(`select mission_dossier('${bs}') r`))[0].r.can_write === true);
  await as(A2);
  await fails('E3 une autre organisation : dossier introuvable', `select mission_dossier('${bs}')`, /Dossier introuvable/);
  check('E3 ... et aucun dossier dans sa liste', (await q(`select my_dossiers() r`))[0].r.length === 0);
  await as(S2);
  await fails('E3 un autre talent : dossier introuvable', `select mission_dossier('${bs}')`, /Dossier introuvable/);
  check('E3 ... et aucun dossier dans sa liste', (await q(`select my_dossiers() r`))[0].r.length === 0);
  await as(null, 'anon');
  await fails('E3 anonyme : lecture refusee', `select mission_dossier('${bs}')`, /permission denied/);
  await fails('E3 anonyme : liste refusee', `select my_dossiers()`, /permission denied/);
  await as(ADM);
  check('E4 l administration lit le dossier (role staff, sans droit d ecrire)', (await q(`select mission_dossier('${bs}') r`))[0].r.mission.role === 'staff');
  await as(O);
  await fails('E5 dossier inexistant', `select mission_dossier('00000000-0000-0000-0000-00000000dead')`, /Dossier introuvable/);
  // indicateurs
  await asRoot(`insert into opportunities (poster_id, org_name, kind, title, status) values
    ('${O}', 'Orange Cameroun', 'stage', 'Stage reseau', 'published'), ('${O}', 'Orange Cameroun', 'stage', 'Stage data', 'closed'), ('${O}', 'Orange Cameroun', 'emploi', 'Ingenieur', 'published'),
    ('${O}', 'Orange Cameroun', 'stage', 'Stage en attente', 'pending')`);
  const opp = async (title) => (await asRoot(`select id from opportunities where title = '${title}'`))[0].id;
  const oSt = await opp('Stage reseau'), oSt2 = await opp('Stage data'), oEm = await opp('Ingenieur');
  await asRoot(`insert into opportunity_applications (opportunity_id, applicant_id, status) values ('${oSt}', '${S1}', 'hired'), ('${oSt2}', '${S2}', 'hired'), ('${oSt2}', '${S4}', 'rejected'), ('${oEm}', '${S4}', 'hired')`);
  await as(O);
  const ind = (await q(`select company_indicators() r`))[0].r;
  check('F1 indicateurs reels du proprietaire : stages 2 publies/clos dont 2 pourvus, 1 emploi pourvu, 3 recrutes', ind.stages_posted === 2 && ind.stages_filled === 2 && ind.jobs_posted === 1 && ind.jobs_filled === 1 && ind.hired_total === 3, J(ind));
  check('F1 missions confiees : 1 attribuee (bs), aucune terminee', ind.missions_given === 1 && ind.missions_done === 0 && ind.collaborations >= 4, J(ind));
  check('F1 collaborations : personnes distinctes (prestataire de mission, recrutes, retenus des besoins collectifs)', ind.collaborations === 4, J(ind.collaborations));
  await as(VW);
  check('F2 un membre de l equipe lit les memes chiffres', (await q(`select company_indicators('${O}') r`))[0].r.hired_total === 3);
  await as(A2);
  check('F2 une autre organisation lit les chiffres PUBLICS d une fiche approuvee', (await q(`select company_indicators('${O}') r`))[0].r.hired_total === 3);
  await as(null, 'anon');
  check('F2 un visiteur lit les chiffres agreges d une fiche approuvee', (await q(`select company_indicators('${O}') r`))[0].r.stages_filled === 2);
  check('F2 ... sans aucune identite dans la reponse', !/author|applicant|provider|name/i.test(J((await q(`select company_indicators('${O}') r`))[0].r)));
  check('F2 organisation non approuvee : rien pour un visiteur (null, jamais un faux zero)', (await q(`select company_indicators('${O3}') r`))[0].r === null);
  await as(O3);
  check('F2 organisation non approuvee : son proprietaire lit ses chiffres (etat vide honnete = zeros reels)', (await q(`select company_indicators() r`))[0].r.hired_total === 0);
  await as(A2);
  check('F2 organisation non approuvee : une autre organisation ne lit rien', (await q(`select company_indicators('${O3}') r`))[0].r === null);
  await as(O);

  // ================================================================== G. REJEU DES MIGRATIONS (sans effet de bord)
  await db.exec('reset role');
  const before = await q(`select (select count(*)::int from missions) m, (select count(*)::int from need_media) n, (select count(*)::int from pg_policies where tablename in ('need_media') or (tablename = 'objects' and policyname like 'médias de besoin%')) p`);
  for (const f of fs.readdirSync(path.join(here, '..', '..', 'migrations')).filter((x) => x.startsWith('20261204040')).sort()) {
    try { await db.exec(fs.readFileSync(path.join(here, '..', '..', 'migrations', f), 'utf8')); check(`G1 rejeu sans erreur : ${f}`, true); } catch (e) { check(`G1 rejeu sans erreur : ${f}`, false, e.message); }
  }
  const after = await q(`select (select count(*)::int from missions) m, (select count(*)::int from need_media) n, (select count(*)::int from pg_policies where tablename in ('need_media') or (tablename = 'objects' and policyname like 'médias de besoin%')) p`);
  check('G1 le rejeu ne modifie ni les besoins, ni les medias, ni les politiques', J(before) === J(after), J([before, after]));
  check('G1 contrainte de statut elargie (expired, completed) et valeurs d origine conservees', (await q(`select pg_get_constraintdef(oid) d from pg_constraint where conname = 'missions_status_chk'`))[0].d.match(/expired/) !== null);
  await fails('G2 un statut inconnu reste refuse', `update missions set status = 'zombie' where id = '${a1}'`, /missions_status_chk/);

  console.log(`\nRÉSULTAT h14b_orga_besoins : ${ok} OK, ${ko} ECHEC`);
}

