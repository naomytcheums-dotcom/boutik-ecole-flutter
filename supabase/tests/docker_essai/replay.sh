#!/usr/bin/env bash
# Base jetable dans Docker : substituts auth/storage, schema.sql puis toutes les migrations. Ne touche à aucun service en ligne.
# Usage : bash supabase/tests/docker_essai/replay.sh [fichier_de_test.sql ...]
set -u
cd "$(dirname "$0")/../.."
C=${ESSAI_NOM:-boutik-essai-sql}
docker rm -f "$C" >/dev/null 2>&1
docker run -d --name "$C" -e POSTGRES_PASSWORD=essai postgres:16-alpine >/dev/null || exit 1
for _ in $(seq 1 60); do docker exec "$C" psql -h 127.0.0.1 -U postgres -c 'select 1' >/dev/null 2>&1 && break; sleep 1; done
run() { docker exec -i -e PGOPTIONS='-c client_min_messages=warning' "$C" psql -U postgres -q -X -v ON_ERROR_STOP=1 "$@" 2>&1; }
run < tests/docker_essai/stub.sql >/dev/null || { echo "substituts en échec"; exit 1; }
ok=0; ko=0
# ESSAI_AVANT=202612100 : s'arrête avant les migrations dont le nom commence à partir de cette valeur
for f in schema.sql $(ls migrations/*.sql | sort); do
  [ -n "${ESSAI_AVANT:-}" ] && [[ "$f" == migrations/* ]] && [[ "${f#migrations/}" > "$ESSAI_AVANT" ]] && continue
  if out=$(run < "$f"); then ok=$((ok+1)); else ko=$((ko+1)); echo "ECHEC $f : $(echo "$out" | grep -m3 -E 'ERROR|LINE')"; fi
done
echo "fichiers appliqués : $ok, en échec : $ko"
# chaque test tourne dans une copie : la base « postgres » reste vierge (elle sert de modèle à scenarios.mjs)
i=0
for t in "$@"; do
  i=$((i+1)); echo "=== $t"
  docker exec "$C" psql -U postgres -d template1 -q -c "create database essai_$i template postgres" >/dev/null
  run -d "essai_$i" < "${t#supabase/}" | grep -E 'ERROR|OK|ECHEC|BILAN|NOTICE|LINE|CONTEXT'
done
