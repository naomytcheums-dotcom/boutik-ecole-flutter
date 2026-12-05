-- F-037 · Ancrage public des preuves de diplômes.
-- Les empreintes (déjà salées, donc non devinables) sont regroupées en un arbre de Merkle ; SEULE LA RACINE (32 octets) sort du serveur, envoyée par la fonction Edge
-- « diploma-anchor » à des calendriers OpenTimestamps qui l'inscrivent dans la blockchain Bitcoin (gratuit, sans compte ni clé). Aucun nom, numéro, date ni document.
-- Un lot n'est « confirmé » que lorsque la fonction a retrouvé l'attestation dans un bloc Bitcoin ; aucun administrateur ne peut le marquer à la main.
-- L'ancrage prouve qu'une empreinte existait à une date et n'a pas changé ; il ne prouve pas l'authenticité du diplôme (c'est le contrôle de l'étape précédente).
-- Révocation : l'état fait foi sur le serveur (une inscription publique ne s'efface pas).
-- Retour arrière : drop function diploma_anchor_* ; alter table diploma_proofs drop column batch_id, drop column merkle_path ; drop table diploma_anchor_batches ;
--   recréer _diploma_anchor_json depuis 20261205010000.

create table if not exists diploma_anchor_batches (
  id uuid primary key default gen_random_uuid(),
  merkle_root text not null unique check (merkle_root ~ '^[0-9a-f]{64}$'),
  leaf_count integer not null check (leaf_count > 0),
  method text not null default 'opentimestamps' check (method = 'opentimestamps'),
  status text not null default 'pending_submit' check (status in ('pending_submit', 'submitted', 'confirmed')),
  receipts jsonb not null default '[]',
  bitcoin_height integer,
  bitcoin_block_hash text,
  bitcoin_time timestamptz,
  last_error text,
  attempts integer not null default 0,
  created_at timestamptz not null default now(),
  submitted_at timestamptz,
  confirmed_at timestamptz
);
alter table diploma_anchor_batches enable row level security;
revoke all on diploma_anchor_batches from public, anon, authenticated;

alter table diploma_proofs add column if not exists batch_id uuid references diploma_anchor_batches(id);
alter table diploma_proofs add column if not exists merkle_path jsonb;
create index if not exists diploma_proofs_batch_idx on diploma_proofs (batch_id);

-- Nœud interne : SHA-256(0x01 || gauche || droite). Le préfixe empêche de faire passer un nœud interne pour une feuille.
create or replace function _diploma_node(p_left text, p_right text) returns text
language sql immutable set search_path = public, extensions as $$
  select encode(digest('\x01'::bytea || decode(p_left, 'hex') || decode(p_right, 'hex'), 'sha256'), 'hex')
$$;

-- Recalcule la racine à partir d'une feuille et de son chemin [{"side":"L"|"R","hash":…}].
create or replace function _diploma_root_from_path(p_leaf text, p_path jsonb) returns text
language plpgsql immutable set search_path = public as $$
declare v text := p_leaf; s jsonb;
begin
  for s in select * from jsonb_array_elements(coalesce(p_path, '[]'::jsonb)) loop
    v := case when s ->> 'side' = 'L' then _diploma_node(s ->> 'hash', v) else _diploma_node(v, s ->> 'hash') end;
  end loop;
  return v;
end $$;

create or replace function diploma_anchor_prepare() returns jsonb
language plpgsql security definer set search_path = public as $$
declare ids uuid[]; level text[]; nxt text[]; paths jsonb[]; members integer[][]; n integer; i integer; j integer; k integer; v_batch uuid; v_root text;
  groups jsonb; next_groups jsonb; g jsonb; h jsonb;
begin
  perform pg_advisory_xact_lock(hashtext('diploma_anchor_prepare'));
  select array_agg(id order by created_at, id), array_agg(content_hash order by created_at, id) into ids, level
    from (select id, content_hash, created_at from diploma_proofs where batch_id is null and invalidated_at is null order by created_at, id limit 1024) s;
  if ids is null then return null; end if;
  n := array_length(ids, 1);
  paths := array_fill('[]'::jsonb, array[n]);
  select jsonb_agg(jsonb_build_array(x - 1) order by x) into groups from generate_series(1, n) x;
  while array_length(level, 1) > 1 loop
    nxt := '{}'; next_groups := '[]'::jsonb; i := 1;
    while i <= array_length(level, 1) loop
      if i = array_length(level, 1) then
        nxt := nxt || level[i]; next_groups := next_groups || jsonb_build_array(groups -> (i - 1));
      else
        for g in select * from jsonb_array_elements(groups -> (i - 1)) loop
          k := (g #>> '{}')::integer + 1; paths[k] := paths[k] || jsonb_build_object('side', 'R', 'hash', level[i + 1]);
        end loop;
        for h in select * from jsonb_array_elements(groups -> i) loop
          k := (h #>> '{}')::integer + 1; paths[k] := paths[k] || jsonb_build_object('side', 'L', 'hash', level[i]);
        end loop;
        nxt := nxt || _diploma_node(level[i], level[i + 1]);
        next_groups := next_groups || jsonb_build_array((groups -> (i - 1)) || (groups -> i));
      end if;
      i := i + 2;
    end loop;
    level := nxt; groups := next_groups;
  end loop;
  v_root := level[1];
  insert into diploma_anchor_batches (merkle_root, leaf_count) values (v_root, n) returning id into v_batch;
  for j in 1..n loop
    update diploma_proofs set batch_id = v_batch, merkle_path = paths[j] where id = ids[j];
  end loop;
  return jsonb_build_object('id', v_batch, 'root', v_root, 'leaves', n);
end $$;

create or replace function diploma_anchor_pending() returns jsonb
language sql stable security definer set search_path = public as $$
  select coalesce(jsonb_agg(jsonb_build_object('id', id, 'root', merkle_root, 'status', status, 'receipts', receipts) order by created_at), '[]'::jsonb)
  from (select * from diploma_anchor_batches where status <> 'confirmed' order by created_at limit 50) b
$$;

create or replace function diploma_anchor_submitted(p_batch uuid, p_receipts jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if jsonb_typeof(p_receipts) <> 'array' or jsonb_array_length(p_receipts) = 0 then raise exception 'Reçu manquant'; end if;
  update diploma_anchor_batches set status = 'submitted', receipts = p_receipts, submitted_at = coalesce(submitted_at, now()), last_error = null, attempts = attempts + 1
    where id = p_batch and status <> 'confirmed';
  return found;
end $$;

create or replace function diploma_anchor_confirmed(p_batch uuid, p_height integer, p_block_hash text, p_time timestamptz, p_receipts jsonb) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  if coalesce(p_height, 0) <= 0 or coalesce(p_block_hash, '') !~ '^[0-9a-f]{64}$' or p_time is null then raise exception 'Bloc Bitcoin incomplet'; end if;
  update diploma_anchor_batches set status = 'confirmed', bitcoin_height = p_height, bitcoin_block_hash = p_block_hash, bitcoin_time = p_time,
    receipts = coalesce(p_receipts, receipts), confirmed_at = now(), last_error = null
    where id = p_batch and status = 'submitted';
  return found;
end $$;

create or replace function diploma_anchor_failed(p_batch uuid, p_error text) returns boolean
language plpgsql security definer set search_path = public as $$
begin
  update diploma_anchor_batches set last_error = left(coalesce(p_error, ''), 300), attempts = attempts + 1 where id = p_batch and status <> 'confirmed';
  return found;
end $$;

create or replace function diploma_anchor_status() returns jsonb
language plpgsql stable security definer set search_path = public as $$
begin
  perform _diploma_admin();
  return jsonb_build_object(
    'waiting', (select count(*) from diploma_proofs where batch_id is null and invalidated_at is null),
    'batches', coalesce((select jsonb_agg(jsonb_build_object('id', id, 'root', merkle_root, 'leaves', leaf_count, 'status', status, 'created_at', created_at,
        'submitted_at', submitted_at, 'bitcoin_height', bitcoin_height, 'bitcoin_time', bitcoin_time, 'last_error', last_error) order by created_at desc)
      from (select * from diploma_anchor_batches order by created_at desc limit 20) b), '[]'::jsonb));
end $$;

create or replace function _diploma_anchor_json(p_proof uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select case when b.id is null then jsonb_build_object('status', 'not_anchored')
    else jsonb_build_object('status', b.status, 'root', b.merkle_root, 'path', p.merkle_path,
      'path_ok', _diploma_root_from_path(p.content_hash, p.merkle_path) = b.merkle_root,
      'receipts', b.receipts, 'bitcoin_height', b.bitcoin_height, 'bitcoin_block_hash', b.bitcoin_block_hash, 'bitcoin_time', b.bitcoin_time) end
  from diploma_proofs p left join diploma_anchor_batches b on b.id = p.batch_id where p.id = p_proof
$$;

-- La preuve présentée à la personne titulaire et à l'administrateur indique aussi l'ancrage.
create or replace function _diploma_proof_json(p_dossier uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object('id', p.id, 'content_hash', p.content_hash, 'created_at', p.created_at, 'verified_at', p.verified_at,
    'invalidated_at', p.invalidated_at, 'integrity', _diploma_integrity(p.id), 'signature', _diploma_signature_status(p.id), 'anchor', _diploma_anchor_json(p.id))
  from diploma_proofs p where p.dossier_id = p_dossier order by p.created_at desc, p.invalidated_at desc nulls first limit 1
$$;

revoke all on function _diploma_node(text, text), _diploma_root_from_path(text, jsonb), _diploma_anchor_json(uuid), _diploma_proof_json(uuid) from public, anon, authenticated;
revoke all on function diploma_anchor_prepare(), diploma_anchor_pending(), diploma_anchor_submitted(uuid, jsonb), diploma_anchor_confirmed(uuid, integer, text, timestamptz, jsonb),
  diploma_anchor_failed(uuid, text) from public, anon, authenticated;
grant execute on function diploma_anchor_prepare(), diploma_anchor_pending(), diploma_anchor_submitted(uuid, jsonb), diploma_anchor_confirmed(uuid, integer, text, timestamptz, jsonb),
  diploma_anchor_failed(uuid, text) to service_role;
revoke all on function diploma_anchor_status() from public, anon;
grant execute on function diploma_anchor_status() to authenticated;
