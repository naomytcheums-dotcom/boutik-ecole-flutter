// Tests de la fonction « diploma-anchor » avec de faux calendriers et un faux explorateur (aucun réseau).
//   node --experimental-transform-types --import ./supabase/functions/_contract/register.mjs --test supabase/functions/diploma-anchor/anchor.test.mjs
import test from 'node:test';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { attestations, detachedFile, hex, unhex } from './ots.ts';

const W = globalThis.__CONTRACT__;
const sha = (b) => createHash('sha256').update(b).digest();
const varuint = (n) => { const o = []; do { let c = n % 128; n = Math.floor(n / 128); if (n) c |= 0x80; o.push(c); } while (n); return Buffer.from(o); };
const varbytes = (b) => Buffer.concat([varuint(b.length), b]);
const att = (tag, payload) => Buffer.concat([Buffer.from([0x00]), Buffer.from(tag, 'hex'), varbytes(payload)]);
const pending = (uri) => att('83dfe30d2ef90c8e', varbytes(Buffer.from(uri)));
const bitcoin = (height) => att('0588960d73d71901', varuint(height));

const ROOT = hex(sha(Buffer.from('racine de test')));
const NONCE = Buffer.from('0011223344556677', 'hex');
const CAL = 'https://alice.btc.calendar.opentimestamps.org';
// Reçu : append(nonce) puis sha256, attente chez le calendrier.
const receipt = Buffer.concat([Buffer.from([0xf0]), varbytes(NONCE), Buffer.from([0x08]), pending(CAL)]);
const committed = sha(Buffer.concat([unhex(ROOT), NONCE]));
const SIB = sha(Buffer.from('voisin'));
const upgrade = Buffer.concat([Buffer.from([0xf1]), varbytes(SIB), Buffer.from([0x08]), bitcoin(850000)]);
const merkle = sha(Buffer.concat([SIB, committed]));
const explorerRoot = Buffer.from(merkle).reverse().toString('hex');
const BLOCK = 'a'.repeat(64);

test('format : attestation en attente puis Bitcoin, avec le bon message à chaque étape', async () => {
  const a = await attestations(new Uint8Array(receipt), unhex(ROOT));
  assert.equal(a.length, 1);
  assert.equal(a[0].kind, 'pending');
  assert.equal(a[0].uri, CAL);
  assert.equal(hex(a[0].msg), committed.toString('hex'));
  const b = await attestations(new Uint8Array(upgrade), a[0].msg);
  assert.equal(b[0].kind, 'bitcoin');
  assert.equal(b[0].height, 850000);
  assert.equal(hex(b[0].msg), merkle.toString('hex'));
});

test('format : branches multiples, preuve tronquée, opération inconnue et octets en trop refusés', async () => {
  const two = Buffer.concat([Buffer.from([0xff]), receipt, Buffer.from([0x08]), bitcoin(1)]);
  assert.equal((await attestations(new Uint8Array(two), unhex(ROOT))).length, 2);
  await assert.rejects(attestations(new Uint8Array(receipt.subarray(0, 12)), unhex(ROOT)), /tronquée/);
  await assert.rejects(attestations(new Uint8Array([0x67, 0x00]), unhex(ROOT)), /non prise en charge/);
  await assert.rejects(attestations(new Uint8Array(Buffer.concat([receipt, Buffer.from([1])])), unhex(ROOT)), /en trop/);
  const f = detachedFile(ROOT, new Uint8Array(receipt));
  assert.equal(Buffer.from(f.subarray(1, 15)).toString(), 'OpenTimestamps');
  assert.equal(f.length, 31 + 2 + 32 + receipt.length);
});

const ENV = { SUPABASE_URL: 'https://projet-factice.local', SUPABASE_ANON_KEY: 'anon', SUPABASE_SERVICE_ROLE_KEY: 'service', DIPLOMA_ANCHOR_KEY: 'k'.repeat(32) };
let n = 0;
async function load(env, { batches = [], fetchImpl, role = 'admin' } = {}) {
  W.env = { ...env }; W.handler = null; W.tokens = new Map(); W.rpcCalls.length = W.dbCalls.length = W.fetchCalls.length = 0;
  W.tableResult = () => ({ data: { role, suspended: false }, error: null });
  W.rpcResult = (fn) => {
    if (fn === '_session_status_of') return { data: 'ok', error: null };
    if (fn === 'diploma_anchor_pending') return { data: batches, error: null };
    return { data: fn === 'diploma_anchor_prepare' ? null : true, error: null };
  };
  W.fetchImpl = fetchImpl ?? null;
  await import(new URL(`./index.ts?c=${++n}`, import.meta.url).href);
  return W.handler;
}
const call = async (h, headers = {}) => { const r = await h(new Request('https://x.local/f', { method: 'POST', headers, body: '{}' })); return { status: r.status, json: await r.json() }; };
const rpc = (name) => W.rpcCalls.filter((c) => c.fn === name);
const uid = '00000000-0000-0000-0000-0000000000c1';
const jwt = `${Buffer.from('{"alg":"HS256"}').toString('base64url')}.${Buffer.from(JSON.stringify({ sub: uid, session_id: '00000000-0000-0000-0000-0000000000d1', role: 'authenticated' })).toString('base64url')}.s`;

test('accès : anonyme refusé, non-administrateur refusé, désactivation honnête, aucun appel réseau', async () => {
  let h = await load(ENV);
  assert.equal((await call(h)).status, 401);
  assert.equal((await call(h, { 'x-anchor-key': 'mauvaise' })).status, 401);
  h = await load(ENV, { role: 'student' }); W.tokens.set(jwt, uid);
  assert.equal((await call(h, { authorization: `Bearer ${jwt}` })).status, 403);
  assert.equal(W.fetchCalls.length, 0);
  h = await load({ ...ENV, DIPLOMA_ANCHOR_ENABLED: 'false' });
  const r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.equal(r.status, 503);
  assert.equal(r.json.error, 'not_configured');
  assert.equal(rpc('diploma_anchor_prepare').length, 0);
});

test('envoi : seule la racine part ; le reçu est enregistré ; calendriers muets = échec consigné', async () => {
  const sent = [];
  let h = await load(ENV, { batches: [{ id: 'b1', root: ROOT, status: 'pending_submit', receipts: [] }], fetchImpl: async (url, init) => { sent.push({ url, body: Buffer.from(init.body).toString('hex') }); return new Response(receipt); } });
  let r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.deepEqual([r.status, r.json.submitted, r.json.failed], [200, 1, 0]);
  assert.ok(sent.length >= 1 && sent.every((s) => s.body === ROOT && s.url.endsWith('/digest')));
  assert.equal(rpc('diploma_anchor_submitted')[0].args.p_receipts[0].ots, receipt.toString('hex'));
  h = await load(ENV, { batches: [{ id: 'b1', root: ROOT, status: 'pending_submit', receipts: [] }], fetchImpl: async () => new Response('non', { status: 500 }) });
  r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.deepEqual([r.json.submitted, r.json.failed], [0, 1]);
  assert.equal(rpc('diploma_anchor_submitted').length, 0);
});

const chain = (root) => async (url) => {
  if (url === `${CAL}/timestamp/${committed.toString('hex')}`) return new Response(upgrade);
  if (url.endsWith('/block-height/850000')) return new Response(BLOCK);
  if (url.endsWith(`/block/${BLOCK}`)) return Response.json({ merkle_root: root, timestamp: 1750000000 });
  return new Response('', { status: 404 });
};
const submitted = [{ id: 'b2', root: ROOT, status: 'submitted', receipts: [{ calendar: CAL, ots: receipt.toString('hex') }] }];

test('confirmation : seulement si la racine figure dans le bloc ; sinon en attente ou échec', async () => {
  let h = await load(ENV, { batches: submitted, fetchImpl: chain(explorerRoot) });
  let r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.deepEqual([r.json.confirmed, r.json.failed], [1, 0]);
  assert.equal(rpc('diploma_anchor_confirmed')[0].args.p_height, 850000);
  h = await load(ENV, { batches: submitted, fetchImpl: chain('f'.repeat(64)) });
  r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.deepEqual([r.json.confirmed, r.json.failed], [0, 1]);
  assert.equal(rpc('diploma_anchor_confirmed').length, 0);
  h = await load(ENV, { batches: submitted, fetchImpl: async () => new Response('', { status: 404 }) });
  r = await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.deepEqual([r.json.waiting, r.json.confirmed], [1, 0]);
});

test('une adresse de calendrier hors liste n’est jamais appelée', async () => {
  const bad = Buffer.concat([Buffer.from([0x08]), pending('https://pirate.example.test')]);
  const h = await load(ENV, { batches: [{ id: 'b3', root: ROOT, status: 'submitted', receipts: [{ calendar: CAL, ots: bad.toString('hex') }] }], fetchImpl: async () => new Response('', { status: 404 }) });
  await call(h, { 'x-anchor-key': ENV.DIPLOMA_ANCHOR_KEY });
  assert.equal(W.fetchCalls.length, 0);
});
