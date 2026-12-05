import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
// La migration d'élargissement des catégories est additive et rejouable.
export async function run(db) {
  const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..', 'migrations');
  const sql = fs.readFileSync(path.join(dir, '20261205020000_marche_categories_elargies.sql'), 'utf8');
  const n = async () => (await db.query('select count(*)::int n, count(distinct lower(label))::int d from marketplace_categories')).rows[0];
  const avant = await n();
  await db.exec(sql);
  const apres = await n();
  console.log('catégories', avant.n, 'libellés distincts', avant.d, 'après nouveau rejeu', apres.n);
  if (avant.n !== 27 || avant.d !== avant.n || apres.n !== avant.n) throw new Error('KO');
  console.log('OK');
}
