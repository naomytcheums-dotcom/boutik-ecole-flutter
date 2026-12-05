// Lecture du format de preuve OpenTimestamps (sous-ensemble utile à Bitcoin) : opérations append, prepend, sha256, sha1 ; attestations « en attente » et « Bitcoin ».
// Aucune dépendance : Web Crypto uniquement. Toute opération inconnue est refusée (jamais ignorée).

export type Attestation =
  | { kind: "pending"; uri: string; msg: Uint8Array }
  | { kind: "bitcoin"; height: number; msg: Uint8Array }
  | { kind: "other"; msg: Uint8Array };

const PENDING = "83dfe30d2ef90c8e";
const BITCOIN = "0588960d73d71901";
const MAX_BYTES = 64 * 1024;
const MAX_DEPTH = 256;

export const hex = (b: Uint8Array) => Array.from(b, (x) => x.toString(16).padStart(2, "0")).join("");
export function unhex(s: string): Uint8Array {
  if (!/^([0-9a-f]{2})*$/i.test(s)) throw new Error("hexadécimal invalide");
  const out = new Uint8Array(s.length / 2);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(s.slice(2 * i, 2 * i + 2), 16);
  return out;
}
const concat = (a: Uint8Array, b: Uint8Array) => {
  const out = new Uint8Array(a.length + b.length);
  out.set(a); out.set(b, a.length);
  return out;
};
const digest = async (alg: "SHA-256" | "SHA-1", m: Uint8Array) => new Uint8Array(await crypto.subtle.digest(alg, m as BufferSource));

class Reader {
  pos = 0;
  constructor(readonly b: Uint8Array) {
    if (b.length > MAX_BYTES) throw new Error("preuve trop volumineuse");
  }
  byte(): number {
    if (this.pos >= this.b.length) throw new Error("preuve tronquée");
    return this.b[this.pos++];
  }
  bytes(n: number): Uint8Array {
    if (n < 0 || this.pos + n > this.b.length) throw new Error("preuve tronquée");
    return this.b.slice(this.pos, (this.pos += n));
  }
  varuint(): number {
    let v = 0, mul = 1;
    for (let i = 0; i < 8; i++) {
      const c = this.byte();
      v += (c & 0x7f) * mul;
      if (!(c & 0x80)) return v;
      mul *= 128;
    }
    throw new Error("entier trop long");
  }
  varbytes(): Uint8Array {
    return this.bytes(this.varuint());
  }
}

/** Parcourt l'horodatage appliqué à `msg` et renvoie toutes les attestations avec le message auquel chacune s'applique. */
export async function attestations(timestamp: Uint8Array, msg: Uint8Array): Promise<Attestation[]> {
  const r = new Reader(timestamp);
  const out: Attestation[] = [];
  const node = async (m: Uint8Array, depth: number): Promise<void> => {
    if (depth > MAX_DEPTH || out.length > 64) throw new Error("preuve trop profonde");
    const branch = async (tag: number) => {
      if (tag === 0x00) {
        const kind = hex(r.bytes(8));
        const payload = new Reader(r.varbytes());
        if (kind === PENDING) out.push({ kind: "pending", uri: new TextDecoder().decode(payload.varbytes()), msg: m });
        else if (kind === BITCOIN) out.push({ kind: "bitcoin", height: payload.varuint(), msg: m });
        else out.push({ kind: "other", msg: m });
        return;
      }
      let next: Uint8Array;
      if (tag === 0xf0) next = concat(m, r.varbytes());
      else if (tag === 0xf1) next = concat(r.varbytes(), m);
      else if (tag === 0x08) next = await digest("SHA-256", m);
      else if (tag === 0x02) next = await digest("SHA-1", m);
      else throw new Error(`opération non prise en charge : 0x${tag.toString(16)}`);
      if (next.length > 4096) throw new Error("message trop long");
      await node(next, depth + 1);
    };
    let tag = r.byte();
    while (tag === 0xff) {
      await branch(r.byte());
      tag = r.byte();
    }
    await branch(tag);
  };
  await node(msg, 0);
  if (r.pos !== timestamp.length) throw new Error("octets en trop après la preuve");
  return out;
}

/** Fichier .ots standard (vérifiable avec l'outil officiel « ots ») pour une racine SHA-256. */
export function detachedFile(rootHex: string, timestamp: Uint8Array): Uint8Array {
  const magic = unhex("004f70656e54696d657374616d7073000050726f6f6600bf89e2e884e89294");
  return concat(concat(magic, new Uint8Array([0x01, 0x08])), concat(unhex(rootHex), timestamp));
}
