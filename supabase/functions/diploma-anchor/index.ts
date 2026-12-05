// Edge Function « diploma-anchor » : inscrit dans la blockchain Bitcoin, via les calendriers publics OpenTimestamps (gratuits, sans compte ni clé), la RACINE de
// l'arbre de Merkle des empreintes salées des diplômes validés. Aucune donnée personnelle ne quitte le serveur.
//   POST {} : 1) regroupe les nouvelles preuves ; 2) envoie les racines non envoyées ; 3) cherche l'attestation Bitcoin des lots envoyés et la vérifie contre le bloc.
// Accès : administrateur connecté, ou tâche planifiée avec l'en-tête « x-anchor-key » égal au secret DIPLOMA_ANCHOR_KEY (facultatif).
// DIPLOMA_ANCHOR_ENABLED=false coupe tout envoi (503 « not_configured »). Rien n'est « confirmé » sans bloc retrouvé et racine concordante.
import { adminClient, callerOf, cors, jsonResponse } from "../_shared/core.ts";
import { attestations, hex, unhex } from "./ots.ts";

const CALENDARS = ["https://a.pool.opentimestamps.org", "https://b.pool.opentimestamps.org", "https://a.pool.eternitywall.com"];
// Les adresses données par un calendrier ne sont suivies que vers ces domaines (pas de requête vers une adresse choisie par un tiers).
const ALLOWED = [".opentimestamps.org", ".eternitywall.com", ".catallaxy.com"];
const EXPLORER = "https://blockstream.info/api";

type Receipt = { calendar: string; ots: string; upgrade?: string; upgrade_msg?: string };
type Batch = { id: string; root: string; status: string; receipts: Receipt[] };

const allowedUri = (uri: string) => {
  try {
    const u = new URL(uri);
    return u.protocol === "https:" && ALLOWED.some((d) => u.hostname.endsWith(d)) && !u.username && !u.port;
  } catch {
    return false;
  }
};

async function get(url: string, init: RequestInit = {}): Promise<Response> {
  return await fetch(url, { ...init, redirect: "error", signal: AbortSignal.timeout(12000) });
}

async function submit(root: string): Promise<Receipt[]> {
  const out: Receipt[] = [];
  for (const calendar of CALENDARS) {
    try {
      const res = await get(`${calendar}/digest`, { method: "POST", headers: { Accept: "application/vnd.opentimestamps.v1", "Content-Type": "application/x-www-form-urlencoded" }, body: unhex(root) as BodyInit });
      if (!res.ok) continue;
      const bytes = new Uint8Array(await res.arrayBuffer());
      const found = await attestations(bytes, unhex(root)); // une réponse illisible n'est pas un reçu
      if (found.length) out.push({ calendar, ots: hex(bytes) });
    } catch { /* calendrier indisponible : les autres suffisent */ }
  }
  return out;
}

async function bitcoinBlock(height: number): Promise<{ hash: string; merkle: string; time: number }> {
  const h = await get(`${EXPLORER}/block-height/${height}`);
  if (!h.ok) throw new Error("bloc introuvable");
  const hash = (await h.text()).trim();
  if (!/^[0-9a-f]{64}$/.test(hash)) throw new Error("réponse inattendue");
  const b = await get(`${EXPLORER}/block/${hash}`);
  if (!b.ok) throw new Error("bloc illisible");
  const j = await b.json();
  return { hash, merkle: String(j.merkle_root), time: Number(j.timestamp) };
}

/** Cherche l'attestation Bitcoin d'un lot envoyé. Renvoie null tant qu'elle n'existe pas ; lève une erreur si un bloc annoncé ne concorde pas. */
async function confirm(batch: Batch): Promise<{ height: number; hash: string; time: string; receipts: Receipt[] } | null> {
  for (let i = 0; i < batch.receipts.length; i++) {
    const rec = batch.receipts[i];
    let pend;
    try { pend = (await attestations(unhex(rec.ots), unhex(batch.root))).filter((a) => a.kind === "pending"); } catch { continue; }
    for (const p of pend) {
      if (p.kind !== "pending" || !allowedUri(p.uri)) continue;
      let bytes: Uint8Array;
      try {
        const res = await get(`${p.uri.replace(/\/$/, "")}/timestamp/${hex(p.msg)}`, { headers: { Accept: "application/vnd.opentimestamps.v1" } });
        if (!res.ok) continue; // pas encore dans un bloc
        bytes = new Uint8Array(await res.arrayBuffer());
      } catch { continue; }
      for (const a of await attestations(bytes, p.msg)) {
        if (a.kind !== "bitcoin") continue;
        const block = await bitcoinBlock(a.height);
        if (hex(Uint8Array.from(a.msg).reverse()) !== block.merkle) throw new Error("la racine annoncée ne figure pas dans le bloc");
        const receipts = batch.receipts.slice();
        receipts[i] = { ...rec, upgrade: hex(bytes), upgrade_msg: hex(p.msg) };
        return { height: a.height, hash: block.hash, time: new Date(block.time * 1000).toISOString(), receipts };
      }
    }
  }
  return null;
}

function sameSecret(a: string, b: string) {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(req) });
  if (req.method !== "POST") return jsonResponse(req, { error: "method" }, 405);
  const cronKey = Deno.env.get("DIPLOMA_ANCHOR_KEY") ?? "";
  const byCron = cronKey.length >= 24 && sameSecret(req.headers.get("x-anchor-key") ?? "", cronKey);
  if (!byCron) {
    const uid = await callerOf(req);
    if (!uid) return jsonResponse(req, { error: "unauthorized", message: "Connexion requise." }, 401);
    const { data: me } = await adminClient().from("profiles").select("role,suspended").eq("id", uid).maybeSingle();
    if (!me || me.suspended || me.role !== "admin") return jsonResponse(req, { error: "forbidden", message: "Réservé à l'administrateur." }, 403);
  }
  if ((Deno.env.get("DIPLOMA_ANCHOR_ENABLED") ?? "true") === "false") return jsonResponse(req, { error: "not_configured", message: "L'ancrage public est désactivé sur ce serveur." }, 503);

  const admin = adminClient();
  const prepared = await admin.rpc("diploma_anchor_prepare");
  if (prepared.error) return jsonResponse(req, { error: "db", message: "Préparation du lot impossible." }, 500);
  const pending = await admin.rpc("diploma_anchor_pending");
  if (pending.error) return jsonResponse(req, { error: "db", message: "Lecture des lots impossible." }, 500);

  const summary = { prepared: prepared.data ? 1 : 0, submitted: 0, confirmed: 0, waiting: 0, failed: 0 };
  for (const batch of (pending.data ?? []) as Batch[]) {
    try {
      if (batch.status === "pending_submit") {
        const receipts = await submit(batch.root);
        if (!receipts.length) throw new Error("aucun calendrier n'a répondu");
        const r = await admin.rpc("diploma_anchor_submitted", { p_batch: batch.id, p_receipts: receipts });
        if (r.error) throw new Error("reçu non enregistré");
        summary.submitted++;
      } else {
        const found = await confirm(batch);
        if (!found) { summary.waiting++; continue; }
        const r = await admin.rpc("diploma_anchor_confirmed", { p_batch: batch.id, p_height: found.height, p_block_hash: found.hash, p_time: found.time, p_receipts: found.receipts });
        if (r.error) throw new Error("confirmation non enregistrée");
        summary.confirmed++;
      }
    } catch (e) {
      summary.failed++;
      await admin.rpc("diploma_anchor_failed", { p_batch: batch.id, p_error: e instanceof Error ? e.message : "erreur" });
    }
  }
  return jsonResponse(req, summary);
});
