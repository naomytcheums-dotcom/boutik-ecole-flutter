// Scénario PGlite : un compte qui vient d'être créé ne contient aucune donnée d'exemple (commandes, ventes, soldes, avis, messages…).
//   cd supabase/tests/marketplace_pglite && node replay.mjs all ./h14b_nouveaux_comptes.mjs
export async function run(db) {
  await db.exec('reset role');
  const q = async (sql) => (await db.query(sql)).rows;
  const roles = ['client', 'student', 'company', 'dept'];
  const ids = roles.map((_, i) => `00000000-0000-0000-0000-00000000a00${i + 1}`);
  for (const [i, r] of roles.entries()) {
    await db.exec(`insert into auth.users(id,email,raw_user_meta_data) values ('${ids[i]}','neuf${i}@t.cm','{"role":"${r}","name":"Compte neuf"}'::jsonb)`);
    // comme l'application (Backend._insertProfile) : le compte crée lui-même son profil, avec ses droits à lui
    await db.exec(`select set_config('request.jwt.claim.sub', '${ids[i]}', false); set role authenticated`);
    try { await db.exec(`insert into profiles(id,name,email,role) values ('${ids[i]}','Compte neuf','neuf${i}@t.cm','${r}')`); console.log('OK profil créé', r); }
    catch (e) { console.log('INFO profil refusé pour le rôle', r, ':', String(e.message).slice(0, 120)); }
    await db.exec(`reset role; select set_config('request.jwt.claim.sub', '', false)`);
  }
  const cols = await q(`select c.table_name t, c.column_name col from information_schema.columns c
    join information_schema.tables x on x.table_schema = c.table_schema and x.table_name = c.table_name and x.table_type = 'BASE TABLE'
    where c.table_schema = 'public' and c.udt_name = 'uuid' order by 1, 2`);
  const list = ids.map((x) => `'${x}'`).join(',');
  const found = {};
  for (const { t, col } of cols) {
    const n = (await q(`select count(*)::int n from public."${t}" where "${col}" in (${list})`))[0].n;
    if (n > 0) found[`${t}.${col}`] = n;
  }
  console.log('colonnes uuid contrôlées :', cols.length);
  console.log('lignes créées automatiquement :', JSON.stringify(found));
  // Seules les lignes techniques du compte lui-même sont admises à l'inscription ; toute autre ligne serait une donnée que l'utilisateur n'a pas créée.
  const admises = /^(profiles|user_settings|notification_preferences|notification_prefs|user_roles|wallets|account_preferences|audit_log|audit_logs|security_events)\./;
  const suspectes = Object.keys(found).filter((k) => !admises.test(k));
  console.log(suspectes.length ? `ECHEC données inattendues sur un compte neuf : ${suspectes.join(', ')}` : 'OK aucune donnée métier sur un compte neuf');
}
