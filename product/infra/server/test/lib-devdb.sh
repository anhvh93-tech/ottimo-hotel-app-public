#!/usr/bin/env bash
# Throw-away dev database for the infra/server tests that need the REAL schema (guest-demographics.test.sh): the
# postgres image of docker-compose.prod.yml, the roles of infra/postgres/init (ottimo_readonly included), then every
# migration of services/api/src/db/migrations in journal order, as ottimo_owner (what src/db/migrate.ts does after
# SET ROLE). Random passwords for this run only, never stored. Source it, then:
#   devdb_start <container name>      → container running, schema migrated (exit 1 on failure)
#   devdb_psql <container name> …     → superuser psql inside it (stdin = SQL)
#   devdb_stop <container name>
DEVDB_IMAGE=postgres:17-alpine@sha256:b0f9560a2de083e2cc7382e75f808c7381a32852a7ec49117deedb300e552b24
devdb_here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
devdb_product="$devdb_here/../../.."
devdb_psql() { local c="$1"; shift; docker exec -i "$c" psql -X -q -v ON_ERROR_STOP=1 -U ottimo -d ottimo "$@"; }
devdb_stop() { docker rm -f "$1" >/dev/null 2>&1 || true; }
devdb_start() {
  local c="$1" i tag pw1 pw2 devdb_err
  devdb_err=$(mktemp)
  pw1="t-$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"; pw2="t-$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"
  docker run -d --name "$c" -e POSTGRES_USER=ottimo -e POSTGRES_DB=ottimo -e POSTGRES_PASSWORD="$pw1" \
    -e OTTIMO_MIGRATOR_DB_PASSWORD="$pw1" -e OTTIMO_APP_DB_PASSWORD="$pw2" -e OTTIMO_DATABASES=ottimo \
    -v "$devdb_product/infra/postgres/init:/docker-entrypoint-initdb.d:ro" "$DEVDB_IMAGE" >/dev/null || return 1
  for i in $(seq 1 60); do
    # the entrypoint restarts the server after init: ready = the roles exist and a query answers
    if docker exec "$c" psql -X -tA -U ottimo -d ottimo -c "SELECT 1 FROM pg_roles WHERE rolname = 'ottimo_readonly'" 2>/dev/null | grep -qx 1 \
      && docker logs "$c" 2>&1 | grep -q 'PostgreSQL init process complete'; then break; fi
    sleep 1
  done
  sleep 1
  for tag in $(jq -r '.entries[].tag' "$devdb_product/services/api/src/db/migrations/meta/_journal.json"); do
    { echo 'SET ROLE ottimo_owner;'; cat "$devdb_product/services/api/src/db/migrations/$tag.sql"; } \
      | devdb_psql "$c" >/dev/null 2>"$devdb_err" || { echo "devdb: migration $tag failed: $(head -c 300 "$devdb_err")" >&2; return 1; }
  done
  rm -f "$devdb_err"
}
