// LinkedIn et YouTube acceptés pour une boutique ; clés inconnues et liens non https toujours refusés.
export async function run(db) {
  const r = (await db.query(`select _shop_social_ok('linkedin', 'https://www.linkedin.com/company/x') a, _shop_social_ok('youtube', 'https://youtube.com/@x') b,
    _shop_social_ok('website', 'https://exemple.cm') c, _shop_social_ok('autre', 'https://exemple.cm') d, _shop_social_ok('linkedin', 'http://linkedin.com') e, _shop_social_ok('whatsapp', '+237690000000') f`)).rows[0];
  const ok = r.a && r.b && r.c && !r.d && !r.e && r.f;
  console.log(ok ? 'OK réseaux de boutique' : 'ECHEC ' + JSON.stringify(r));
  if (!ok) throw new Error('KO');
}
