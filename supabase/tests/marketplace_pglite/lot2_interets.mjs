// Lot 2 : centres d’intérêt, diffusion ciblée et besoins signalés (migration 20261209010000).
export async function run(db) {
  let ok = 0, ko = 0;
  const id = (n) => `00000000-0000-0000-0000-0000000077${String(n).padStart(2, '0')}`;
  const [auteur, abonne, interesse, autre, boite] = [id(1), id(2), id(3), id(4), id(5)];
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (n, c, x = '') => { c ? ok++ : ko++; console.log(c ? 'OK' : 'ECHEC', n, c ? '' : x); };
  const as = async (u) => { await db.exec('reset role'); await db.exec(`select set_config('request.jwt.claim.sub', '${u}', false)`); };
  const refuse = async (n, sql, re) => { try { await q(sql); check(n, false, 'accepté'); } catch (e) { check(n, re.test(e.message), e.message); } };
  const notifs = async (u, kind) => { await db.exec('reset role'); return (await q(`select count(*)::int n from notifications where user_id='${u}' and kind='${kind}'`))[0].n; };
  await db.exec('reset role; set session_replication_role = replica');
  for (const [i, nm, role] of [[auteur, 'Awa Auteur', 'student'], [abonne, 'Bela Abonne', 'student'], [interesse, 'Ciel Interesse', 'student'], [autre, 'Dina Autre', 'student'], [boite, 'Boite', 'company']]) {
    await db.exec(`insert into auth.users(id,email) values ('${i}','l${i.slice(-2)}@t.cm'); insert into profiles(id,name,role,email) values ('${i}','${nm}','${role}','l${i.slice(-2)}@t.cm')`);
  }
  await db.exec(`insert into engagements(user_id,kind,ref,status) values ('${abonne}','follow','${auteur}','active')`);
  await db.exec('set session_replication_role = origin');

  await as(interesse);
  let r = (await q(`select interests_set('{"fields":["Génie civil"," génie civil "],"skills":["AutoCAD"],"notify_matches":true}') r`))[0].r;
  check('intérêts enregistrés sans doublon', r.fields.length === 1 && r.skills[0] === 'AutoCAD' && r.notify_matches === true, JSON.stringify(r));
  await refuse('plus de 12 choix refusé', `select interests_set(jsonb_build_object('skills', (select jsonb_agg('s' || g) from generate_series(1,13) g)))`, /12 choix/);
  await refuse('liste attendue', `select interests_set('{"skills":"x"}')`, /Liste attendue/);

  await db.exec('reset role');
  await as(auteur);
  await db.exec('begin');
  const post = (await q(`insert into posts(author_id,kind,body,status,published_at) values ('${auteur}','text','Maquette de pont','published',now()) returning id`))[0].id;
  await db.exec(`insert into post_audience(post_id,fields,kinds) values ('${post}','{"génie civil"}','{student}')`);
  await db.exec('commit');
  check('abonné prévenu', await notifs(abonne, 'new_post') === 1);
  await db.exec('reset role');
  check('personne correspondante prévenue (elle l’a demandé)', await notifs(interesse, 'post_match') === 1);
  check('les autres ne reçoivent rien', await notifs(autre, 'post_match') + await notifs(autre, 'new_post') === 0);

  await db.exec(`insert into posts(author_id,kind,body,status,published_at) values ('${auteur}','text','Deuxième','published',now())`);
  check('pas deux alertes du même auteur en 12 h', await notifs(abonne, 'new_post') === 1);

  const ids = async (u) => { await as(u); return (await q(`select id from circle_feed_page(20, null, null, 'foryou')`)).map((x) => x.id); };
  check('fil « Pour vous » : la publication ciblée seulement', JSON.stringify(await ids(interesse)) === JSON.stringify([post]));
  check('fil « Pour vous » : vide sans correspondance', (await ids(autre)).length === 0);
  check('fil « Pour vous » : pas mes propres publications', (await ids(auteur)).length === 0);
  await as(autre);
  check('le fil général montre toujours tout', (await q(`select id from circle_feed_page(20)`)).length === 2);
  check('le fil « Abonnements » reste réservé aux suivis', (await q(`select id from circle_feed_page(20, null, null, 'following')`)).length === 0);
  await as(abonne);
  check('abonnements : les deux publications', (await q(`select id from circle_feed_page(20, null, null, 'following')`)).length === 2);

  await as(auteur);
  await q(`select post_audience_set('${post}', '{"kinds":["company"]}')`);
  check('ciblage par type de public : étudiant exclu', (await ids(interesse)).length === 0);
  check('ciblage par type de public : organisation incluse', (await ids(boite)).includes(post));
  await as(autre);
  await refuse('seul l’auteur cible sa publication', `select post_audience_set('${post}', '{}')`, /introuvable/);
  check('seul l’auteur lit le ciblage', (await q(`select post_audience_get('${post}') r`))[0].r === null);
  await as(auteur);
  await refuse('public inconnu refusé', `select post_audience_set('${post}', '{"kinds":["admin"]}')`, /Public inconnu/);
  await db.exec('reset role; set role authenticated');
  await refuse('table des intérêts illisible en direct', `select * from member_interests`, /permission denied/);
  await db.exec('reset role');
  // ciblage posé après la mise en ligne (cas réel de l'application) : la personne visée est prévenue
  await db.exec(`reset role; delete from notifications`);
  await as(auteur);
  const tard = (await q(`insert into posts(author_id,kind,body,status,published_at) values ('${auteur}','text','Ciblée après coup','published',now()) returning id`))[0].id;
  check('pas d’alerte ciblée avant le ciblage', await notifs(interesse, 'post_match') === 0);
  await as(auteur);
  await q(`select post_audience_set('${tard}', '{"skills":["autocad"]}')`);
  check('alerte ciblée après le ciblage', await notifs(interesse, 'post_match') === 1);
  // diffusion par secteur d'office pour une entreprise, et besoins signalés
  await db.exec(`reset role; delete from notifications; insert into company_profiles (owner_id, company_name, status, sector, city, phone, contact_name) values ('${boite}', 'Boite', 'approved', 'BTP', 'Douala', '699', 'M')`);
  await as(interesse); await q(`select interests_set('{"sectors":["BTP"],"notify_matches":true}')`);
  await as(boite);
  const pub = (await q(`insert into posts(author_id,kind,body,status,published_at) values ('${boite}','text','Notre chantier','published',now()) returning id`))[0].id;
  check('entreprise sans ciblage : son secteur est prévenu', await notifs(interesse, 'post_match') === 1);
  check('et le voit dans « Pour vous »', (await ids(interesse)).includes(pub));
  check('hors secteur : rien', await notifs(autre, 'post_match') === 0 && !(await ids(autre)).includes(pub));
  await db.exec(`reset role; delete from notifications`);
  const besoin = (await q(`insert into missions(client_id, number, title, description, status, kind, total) values ('${boite}', 'B-1', 'Plan de passerelle', 'Dessiner une passerelle.', 'published', 'service', 0) returning id`).catch(async (e) => { console.log('insertion besoin', e.message); return [{}]; }))[0].id;
  check('besoin publié : étudiant du secteur prévenu', await notifs(interesse, 'need_match') === 1);
  check('hors secteur : pas d’alerte', await notifs(autre, 'need_match') === 0);
  await db.exec(`reset role; update missions set filiere = 'Génie civil' where id = '${besoin}'`);
  check('une seule alerte par besoin', await notifs(interesse, 'need_match') === 1);
  await as(interesse);
  const liste = (await q(`select open_needs() r`))[0].r;
  check('besoin marqué « dans votre domaine »', liste.find((x) => x.id === besoin)?.match === true, JSON.stringify(liste));
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}

