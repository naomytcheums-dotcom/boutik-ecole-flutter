// Tests de la fonction « storage-purge » (aucun réseau).
//   node --experimental-transform-types --import ./supabase/functions/_contract/register.mjs --test supabase/functions/storage-purge/purge.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';

const W = globalThis.__CONTRACT__;
const ENV = { SUPABASE_URL: 'https://projet-factice.local', SUPABASE_ANON_KEY: 'anon', SUPABASE_SERVICE_ROLE_KEY: 'service', STORAGE_PURGE_KEY: 'p'.repeat(32) };
let n = 0;
async function load({ items = [], remove, role = 'admin' } = {}) {
  W.env = { ...ENV }; W.handler = null; W.tokens = new Map(); W.rpcCalls.length = W.dbCalls.length = W.fetchCalls.length = 0;
  W.storageCalls = [];
  W.storageRemove = remove ?? (() => ({ data: [], error: null }));
  W.tableResult = () => ({ data: { role, suspended: false }, error: null });
  W.rpcResult = (fn) => (fn === '_session_status_of' ? { data: 'ok', error: null } : { data: fn === 'storage_purge_pending' ? items : 1, error: null });
  await import(new URL(`./index.ts?c=${++n}`, import.meta.url).href);
  return W.handler;
}
const call = async (h, headers = {}) => { const r = await h(new Request('https://x.local/f', { method: 'POST', headers, body: '{}' })); return { status: r.status, json: await r.json() }; };
const results = () => W.rpcCalls.filter((c) => c.fn === 'storage_purge_result');
const uid = '00000000-0000-0000-0000-0000000000c2';
const jwt = `${Buffer.from('{"alg":"HS256"}').toString('base64url')}.${Buffer.from(JSON.stringify({ sub: uid, session_id: '00000000-0000-0000-0000-0000000000d2', role: 'authenticated' })).toString('base64url')}.s`;
const items = [{ id: 1, bucket: 'avatars', path: 'u/a.png' }, { id: 2, bucket: 'diplomas-private', path: 'u/d/x.pdf' }];

test('accès : anonyme, mauvaise clé et non-administrateur refusés, rien n’est effacé', async () => {
  let h = await load({ items });
  assert.equal((await call(h)).status, 401);
  assert.equal((await call(h, { 'x-purge-key': 'mauvaise' })).status, 401);
  h = await load({ items, role: 'student' }); W.tokens.set(jwt, uid);
  assert.equal((await call(h, { authorization: `Bearer ${jwt}` })).status, 403);
  assert.equal(W.storageCalls.length, 0);
});

test('effacement par l’API de stockage, par compartiment, puis consigné', async () => {
  const h = await load({ items });
  const r = await call(h, { 'x-purge-key': ENV.STORAGE_PURGE_KEY });
  assert.deepEqual([r.status, r.json.removed, r.json.failed], [200, 2, 0]);
  assert.deepEqual(W.storageCalls, [{ bucket: 'avatars', paths: ['u/a.png'] }, { bucket: 'diplomas-private', paths: ['u/d/x.pdf'] }]);
  assert.deepEqual(results().map((c) => [c.args.p_ids, c.args.p_error]), [[[1], null], [[2], null]]);
});

test('échec du stockage : consigné, jamais annoncé comme effacé', async () => {
  const h = await load({ items, remove: (bucket) => (bucket === 'avatars' ? { data: null, error: { message: 'panne' } } : { data: [], error: null }) });
  const r = await call(h, { 'x-purge-key': ENV.STORAGE_PURGE_KEY });
  assert.deepEqual([r.json.removed, r.json.failed], [1, 1]);
  assert.equal(results()[0].args.p_error, 'panne');
});
