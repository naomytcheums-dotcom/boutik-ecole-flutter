// Lance les scénarios PGlite existants (marketplace_pglite/*.mjs) sur la base Docker jetable, sans rien installer.
// Préalable : bash supabase/tests/docker_essai/replay.sh   puis   node supabase/tests/docker_essai/scenarios.mjs [fichier.mjs ...]
import fs from 'node:fs';
import path from 'node:path';
import { spawn, execFileSync } from 'node:child_process';
import { fileURLToPath, pathToFileURL } from 'node:url';

const ici = path.dirname(fileURLToPath(import.meta.url));
const dir = path.join(ici, '..', 'marketplace_pglite');
const C = process.env.ESSAI_NOM || 'boutik-essai-sql';
// bibliothèques et jeux de données sans scénario, et le test de concurrence (il exige le module « pg », non installé)
const HORS = new Set(['replay.mjs', 'h12_stock_concurrence.mjs']);
const noms = process.argv.slice(2).length
  ? process.argv.slice(2)
  : fs.readdirSync(dir).filter((f) => f.endsWith('.mjs') && !HORS.has(f) && /export (async )?function run\b/.test(fs.readFileSync(path.join(dir, f), 'utf8'))).sort();
process.chdir(dir);
const litteral = (v) => {
  if (v === null || v === undefined) return 'null';
  if (typeof v === 'number' || typeof v === 'boolean') return String(v);
  const t = Array.isArray(v) ? `{${v.map((x) => (x === null ? 'NULL' : `"${String(x).replace(/["\\]/g, '\\$&')}"`)).join(',')}}` : typeof v === 'object' ? JSON.stringify(v) : String(v);
  return `'${t.replace(/'/g, "''")}'`;
};
const lier = (sql, params) => (params?.length ? sql.replace(/\$(\d+)\b/g, (m, i) => (i <= params.length ? litteral(params[i - 1]) : m)) : sql);

function ouvrir(base) {
  const p = spawn('docker', ['exec', '-i', C, 'sh', '-c', `psql -U postgres -d ${base} -q -X -A -t -v VERBOSITY=verbose 2>&1`]);
  let tampon = '', attente = null, n = 0;
  p.stdout.setEncoding('utf8');
  p.stdin.on('error', () => {});
  p.stdout.on('data', (d) => {
    tampon += d;
    if (!attente) return;
    const i = tampon.indexOf(attente.marque);
    if (i < 0) return;
    const sortie = tampon.slice(0, i);
    tampon = tampon.slice(i + attente.marque.length + 1);
    const r = attente; attente = null;
    r.ok(sortie);
  });
  let file = Promise.resolve();
  const envoyer = (sql) => {
    const suite = file.then(() => new Promise((ok) => {
      const marque = `__FIN_${++n}__`;
      attente = { marque, ok };
      p.stdin.write(`${sql}\n;\n\\echo ${marque}\n`);
    }));
    file = suite;
    return suite.then((s) => {
      const e = s.match(/^(?:psql:[^\n]*?)?ERROR:\s+(?:([0-9A-Z]{5}):\s+)?(.*)$/m);
      if (e) {
        const err = new Error(e[2]);
        err.code = e[1];
        const champ = (nom) => (s.match(new RegExp(`^${nom}:\\s+(.*)$`, 'm')) || [])[1];
        err.detail = champ('DETAIL'); err.hint = champ('HINT'); err.where = champ('CONTEXT');
        throw err;
      }
      return s;
    });
  };
  return {
    exec: async (sql) => { await envoyer(sql); },
    arreter: () => p.kill(),
    query: async (sql, params) => {
      const q = lier(sql, params).trim().replace(/;\s*$/, '');
      // une écriture sans « returning » (ou une commande) ne peut pas être emballée : elle s'exécute telle quelle
      if (!/^(--[^\n]*\n\s*)*(select|with)\b/i.test(q) && !/\breturning\b/i.test(q)) { await envoyer(q); return { rows: [] }; }
      const s = await envoyer(`with _t as (\n${q}\n) select '__JSON__' || coalesce(json_agg(_t), '[]'::json)::text from _t`);
      const i = s.indexOf('__JSON__');
      return { rows: i < 0 ? [] : JSON.parse(s.slice(i + 8)) };
    },
    fermer: () => p.stdin.end(),
  };
}

const psql = (sql) => execFileSync('docker', ['exec', C, 'psql', '-U', 'postgres', '-d', 'template1', '-q', '-X', '-c', sql], { stdio: ['ignore', 'pipe', 'pipe'] });
let total = 0, rates = 0;
for (const [k, nom] of noms.entries()) {
  const base = `s${process.pid}_${k}`;
  psql(`create database ${base} template postgres`);
  const db = ouvrir(base);
  const lignes = [];
  const vrai = console.log;
  console.log = (...a) => lignes.push(a.join(' '));
  let casse = '';
  try {
    const m = await import(pathToFileURL(path.join(dir, path.basename(nom))).href);
    await Promise.race([m.run(db), new Promise((_, ko) => setTimeout(() => ko(new Error('délai dépassé')), Number(process.env.ESSAI_DELAI || 900) * 1000).unref())]);
  } catch (e) {
    casse = `${String(e.message).slice(0, 250)} ${String(e.where || '').slice(0, 150)}`;
  }
  console.log = vrai;
  const ok = lignes.filter((l) => /^OK\b/.test(l)).length;
  const ko = lignes.filter((l) => /^(ECHEC|FAIL|KO)\b/.test(l));
  total += ok; rates += ko.length + (casse ? 1 : 0);
  console.log(`${path.basename(nom)} : ${ok} OK, ${ko.length} échec(s)${casse ? ' ; ARRÊT : ' + casse : ''}`);
  for (const l of ko.slice(0, 5)) console.log('    ' + l.slice(0, 220));
  if (casse.startsWith('délai')) db.arreter(); else db.fermer();
  psql(`drop database ${base} with (force)`);
}
console.log(`BILAN : ${total} vérifications réussies, ${rates} problème(s) sur ${noms.length} scénario(s)`);
process.exit(0);
