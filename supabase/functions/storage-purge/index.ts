// Edge Function « storage-purge » : efface, par l'API de stockage, les fichiers personnels des comptes supprimés (file storage_purge_queue).
//   POST {} : traite jusqu'à 500 fichiers ; un échec est consigné et repris à l'appel suivant.
// Accès : administrateur connecté, ou tâche planifiée avec l'en-tête « x-purge-key » égal au secret STORAGE_PURGE_KEY (facultatif).
// Seuls les chemins inscrits par la base dans la file sont effacés : l'appelant ne choisit aucun fichier.
import { adminClient, callerOf, cors, jsonResponse } from "../_shared/core.ts";

type Item = { id: number; bucket: string; path: string };

function sameSecret(a: string, b: string) {
  if (a.length !== b.length) return false;
  let d = 0;
  for (let i = 0; i < a.length; i++) d |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return d === 0;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors(req) });
  if (req.method !== "POST") return jsonResponse(req, { error: "method" }, 405);
  const cronKey = Deno.env.get("STORAGE_PURGE_KEY") ?? "";
  const byCron = cronKey.length >= 24 && sameSecret(req.headers.get("x-purge-key") ?? "", cronKey);
  if (!byCron) {
    const uid = await callerOf(req);
    if (!uid) return jsonResponse(req, { error: "unauthorized", message: "Connexion requise." }, 401);
    const { data: me } = await adminClient().from("profiles").select("role,suspended").eq("id", uid).maybeSingle();
    if (!me || me.suspended || me.role !== "admin") return jsonResponse(req, { error: "forbidden", message: "Réservé à l'administrateur." }, 403);
  }
  const admin = adminClient();
  const pending = await admin.rpc("storage_purge_pending", { p_limit: 500 });
  if (pending.error) return jsonResponse(req, { error: "db", message: "Lecture de la file impossible." }, 500);

  const byBucket = new Map<string, Item[]>();
  for (const it of (pending.data ?? []) as Item[]) byBucket.set(it.bucket, [...(byBucket.get(it.bucket) ?? []), it]);
  const summary = { removed: 0, failed: 0 };
  for (const [bucket, items] of byBucket) {
    for (let i = 0; i < items.length; i += 100) {
      const lot = items.slice(i, i + 100);
      let error: string | null = null;
      try {
        const r = await admin.storage.from(bucket).remove(lot.map((x) => x.path));
        if (r.error) error = r.error.message;
      } catch (e) {
        error = e instanceof Error ? e.message : "erreur";
      }
      const saved = await admin.rpc("storage_purge_result", { p_ids: lot.map((x) => x.id), p_error: error });
      if (error || saved.error) summary.failed += lot.length;
      else summary.removed += lot.length;
    }
  }
  return jsonResponse(req, summary);
});
