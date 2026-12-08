// Un besoin n'est mis en ligne qu'avec une image ou une vidéo (migration 20261209090000).
export async function run(db) {
  let ok = 0, ko = 0;
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };
  const O = '00000000-0000-0000-0000-000000009901';
  const root = () => db.exec("reset role; select set_config('request.jwt.claim.sub', '', false)");
  const as = async () => { await root(); await db.exec(`select set_config('request.jwt.claim.sub', '${O}', false); set role authenticated`); };
  await root();
  await db.exec(`insert into auth.users(id,email) values ('${O}','o99@t.cm'); insert into profiles(id,name,role,email) values ('${O}','Orga Essai','company','o99@t.cm');
    insert into company_profiles (owner_id, company_name, status, sector, city) values ('${O}', 'Orga Essai', 'approved', 'BTP', 'Douala')`);
  const need = (id, pub, kind = 'besoin') => `select save_mission(${id ? `'${id}'` : 'null'}, 'Pont léger', 'Un besoin decrit avec plus de vingt caracteres', 50000, 100000, '2099-01-31', ${pub}, '${kind}') id`;
  const re = /image ou une vidéo/;
  await as();
  await fails('publication directe sans média refusée', need(null, true), re);
  const id = (await q(need(null, false)))[0].id;
  check('brouillon sans média accepté', !!id);
  await fails('publier le brouillon sans média refusé', need(id, true), re);
  const media = async (kind) => { await root(); const r = await q(`insert into need_media (mission_id, added_by, kind, path) values ('${id}', '${O}', '${kind}', '${O}/${kind}-essai') returning id`); await as(); return r[0].id; };
  await media('document');
  await fails('un document seul ne suffit pas', need(id, true), re);
  const img = await media('image');
  await q(need(id, true));
  await root();
  check('avec une image, le besoin est publié', (await q(`select status from missions where id = '${id}'`))[0].status === 'published');
  await db.exec(`update need_media set removed_at = now() where id = '${img}'`);
  await as();
  await q(need(id, true));
  check('un besoin déjà publié reste modifiable', true);
  await root();
  await db.exec(`update missions set status = 'cancelled' where id = '${id}'`); // le forfait gratuit n'autorise qu'un besoin actif
  await as();
  const m = (await q(need(null, true, 'mission')))[0].id;
  check('une mission sur mesure n\'est pas concernée', !!m);
  console.log(`BILAN ${ok} OK, ${ko} ECHEC`);
}
