#!/usr/bin/env bash
# FB-INV-014 (DATA spec B3 line 6, E2 task 6; ARC FB-R5-ARC-OPS-209-07): website booking requests received in Desk,
# COUNT PER VIETNAM DAY ONLY. Run by hand as the deploy user (any stack), and by bin/landing-events-weekly.sh:
#   website-requests-daily.sh --property DLT --from 2026-12-07 --to 2026-12-13
# - parameters checked here (regex, real days, to ≥ from, at most 62 days); the SQL
#   (infra/server/website-requests-daily.sql) checks them again with "exactly one property with this code" and stops
#   (division by zero, exit 3) otherwise;
# - the session runs as the role ottimo_readonly (NOLOGIN, BYPASSRLS, SELECT only – PGOPTIONS "-c role=…") with
#   default_transaction_read_only, `psql -X`, and first answers the guard row of ops-check.sh psql_ro and a SELECT
#   privilege row; anything else → nothing printed but the reason;
# - output: STDOUT only, exactly one `YYYY-MM-DD|<n>` row per day of the range (0 included). One row of another shape
#   → the whole output withheld. No name, code, contact or text of a request is ever selected (count(*) only).
# Exit: 0 ok · 1 DB/guard/shape failure · 2 bad parameters · 3 refused by the SQL guard (unknown property).
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
sql_file="$here/../website-requests-daily.sql"
# The production stack = /opt/ottimo-prod (or .ottimo-home says so): a test harness (PN_TEST_DC) is refused there.
real_prod=0
if [ "$(cat "$OTTIMO_HOME/.ottimo-home" 2>/dev/null)" = "production" ] || [ "$(basename "$OTTIMO_HOME")" = "ottimo-prod" ]; then real_prod=1; fi
if [ -n "${PN_TEST_DC:-}" ] && [ "$real_prod" -eq 1 ]; then echo "refused: PN_TEST_DC is not allowed on production" >&2; exit 2; fi
dc() { "${PN_TEST_DC:-$here/dc}" "$@"; }
usage() { echo "usage: $0 --property <CODE> --from YYYY-MM-DD --to YYYY-MM-DD" >&2; exit 2; }

property="" from="" to=""
while [ $# -gt 0 ]; do
  case "$1" in
    --property) property="${2:-}"; shift 2 || usage ;;
    --from) from="${2:-}"; shift 2 || usage ;;
    --to) to="${2:-}"; shift 2 || usage ;;
    *) usage ;;
  esac
done
day_re='^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$'
[[ "$property" =~ ^[A-Z0-9]{2,8}$ ]] || { echo "--property must be ^[A-Z0-9]{2,8}\$ (e.g. DLT)" >&2; usage; }
[[ "$from" =~ $day_re ]] && [[ "$to" =~ $day_re ]] || { echo "--from / --to must be YYYY-MM-DD" >&2; usage; }
command -v jq >/dev/null || { echo "jq is not installed" >&2; exit 1; }
n_days=$(jq -nr --arg a "$from" --arg b "$to" '
  def t: strptime("%Y-%m-%d") | mktime;
  if ($a | t | strftime("%Y-%m-%d")) != $a or ($b | t | strftime("%Y-%m-%d")) != $b then -1
  else (($b | t) - ($a | t)) / 86400 + 1 end' 2>/dev/null || echo -1)
[ "$n_days" -ge 1 ] && [ "$n_days" -le 62 ] || { echo "--from / --to must be real days, to ≥ from, at most 62 days" >&2; exit 2; }
[ -r "$sql_file" ] || { echo "$sql_file missing (copy the whole infra bundle)" >&2; exit 1; }

# The guard row of ops-check.sh psql_ro – one text, same meaning – and the privileges this count needs.
RO_GUARD_SQL="SELECT CASE WHEN current_user = 'ottimo_readonly' AND current_setting('transaction_read_only') = 'on'
  AND (SELECT rolbypassrls AND NOT rolsuper FROM pg_roles WHERE rolname = current_user) THEN 'ro-ok' ELSE 'ro-bad' END;"
PRIV_SQL="SELECT CASE WHEN has_table_privilege('public.website_booking_request', 'SELECT')
  AND has_table_privilege('public.property', 'SELECT') THEN 'priv-ok' ELSE 'priv-bad' END;"
# shellcheck disable=SC2016 # $1…$3 and $POSTGRES_* expand inside the container's shell
PSQL_RO='PGOPTIONS="-c default_transaction_read_only=on -c role=ottimo_readonly" psql -X -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tA -F "|" -v property="$1" -v from_day="$2" -v to_day="$3" -f -'

rc=0
out=$({ printf '%s\n%s\n' "$RO_GUARD_SQL" "$PRIV_SQL"; cat "$sql_file"; } \
  | dc exec -T postgres sh -c "$PSQL_RO" sh "$property" "$from" "$to" 2>&1) || rc=$?
if [ "$rc" -ne 0 ]; then
  if grep -q 'division by zero' <<<"$out"; then echo "refused by the SQL guard: no single property '$property', or days invalid – nothing read" >&2; exit 3; fi
  echo "FAIL: query error (exit $rc) – READ ONLY, nothing written, nothing printed" >&2; exit 1
fi
[ "$(head -n 2 <<<"$out")" = "$(printf 'ro-ok\npriv-ok')" ] \
  || { echo "FAIL: guard: the session is not ottimo_readonly READ ONLY with SELECT on website_booking_request – output withheld" >&2; exit 1; }
rows=$(tail -n +3 <<<"$out" | sed '/^$/d')
n=0
while IFS= read -r line; do
  [[ "$line" =~ ^20[0-9]{2}-[0-9]{2}-[0-9]{2}\|(0|[1-9][0-9]{0,6})$ ]] || { echo "FAIL: a row is not 'YYYY-MM-DD|<n>' – whole output withheld" >&2; exit 1; }
  n=$((n + 1))
done <<<"$rows"
[ "$n" -eq "$n_days" ] || { echo "FAIL: $n row(s) for $n_days day(s) – output withheld" >&2; exit 1; }
printf '%s\n' "$rows"
