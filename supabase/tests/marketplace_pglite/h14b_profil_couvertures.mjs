// H14b PROFIL : couvertures lisibles sans compte (visiteur) selon la visibilité du profil ; « mes couvertures » exige toujours une connexion.
let ok = 0, ko = 0;
export async function run(db) {
  const A = '00000000-0000-0000-0000-0000000000a1', B = '00000000-0000-0000-0000-0000000000b1', C = '00000000-0000-0000-0000-0000000000c1';
  const as = async (uid, role = 'authenticated') => { await db.exec(`reset role; select set_config('request.jwt.claim.sub', '${uid ?? ''}', false); set role ${role}`); };
  const q = async (sql) => (await db.query(sql)).rows;
  const check = (name, cond, extra = '') => { if (cond) { ok++; console.log('OK', name); } else { ko++; console.log('ECHEC', name, extra); } };
  const fails = async (name, sql, re) => { try { await q(sql); check(name, false, 'aurait du echouer'); } catch (e) { check(name, re.test(e.message), e.message); } };
  await db.exec('reset role');
  for (const [id, nm] of [[A, 'Alice'], [B, 'Bob'], [C, 'Carole']]) await db.exec(`insert into auth.users(id,email) values ('${id}','${nm}@t.cm'); insert into profiles(id,name,role,email) values ('${id}','${nm}','student','${nm}@t.cm')`);
  await as(A);
  await q(`select profile_cover_set(0, '${A}/a.jpg', 'image')`);
  await q(`select profile_cover_set(1, '${A}/b.mp4', 'video')`);
  await q(`select profile_cover_set(2, '${A}/c.jpg', 'image')`);
  await db.exec('reset role');
  await db.exec(`update profiles set profile_visibility = 'members' where id = '${C}'`);
  await as(C);
  await q(`select profile_cover_set(0, '${C}/a.jpg', 'image')`);

  await as(null, 'anon');
  check('visiteur : les 3 couvertures d un profil public', (await q(`select profile_covers_get('${A}') r`))[0].r.length === 3);
  check('visiteur : chemin et type renvoyes', (await q(`select profile_covers_get('${A}') r`))[0].r.some(x => x.slot === 1 && x.kind === 'video' && x.path === `${A}/b.mp4`));
  check('visiteur : rien pour un profil reserve aux membres', (await q(`select profile_covers_get('${C}') r`))[0].r.length === 0);
  await fails('visiteur : « mes couvertures » exige une connexion', `select profile_covers_get()`, /Connexion requise/);

  await as(B);
  check('connecte : couvertures d un profil public', (await q(`select profile_covers_get('${A}') r`))[0].r.length === 3);
  check('connecte : profil membres visible', (await q(`select profile_covers_get('${C}') r`))[0].r.length === 1);
  check('connecte : les siennes (vides) sans erreur', (await q(`select profile_covers_get() r`))[0].r.length === 0);

  await as(A);
  check('titulaire : ses 3 couvertures', (await q(`select profile_covers_get() r`))[0].r.length === 3);
  await db.exec('reset role');
  await db.exec(`set session_replication_role = replica; update profiles set suspended = true where id = '${A}'; set session_replication_role = origin`);
  await as(null, 'anon');
  check('visiteur : profil suspendu sans couvertures', (await q(`select profile_covers_get('${A}') r`))[0].r.length === 0);
  await db.exec('reset role');
  console.log(`\n${ok}/${ok + ko}`);
}
