#!/usr/bin/env bash
# FB-INV-014 part 2 – guest demographics by month, AGGREGATE COUNTS ONLY (DATA spec rounds/round-05/fb-inv-014/
# DATA-spec.md D2; SEC SEC-on-fb-inv-014-spec.md card R5-02, 5 rows 16–17). Run as the deploy user, ONLY after INV
# allowed this run in chat ("đọc số tổng nhân khẩu học tháng X–Y"):
#   guest-demographics.sh --property DLT --from 2026-01 --to 2026-06 [--basis in_house|arrival]
# - parameters checked here first (regex, to ≥ from, at most 24 months, one basis – default in_house); the SQL
#   (infra/server/guest-demographics-monthly.sql, DATA) checks them again together with "exactly one property with
#   this code" and stops (division by zero, exit 3) otherwise;
# - every session runs as the role ottimo_readonly (NOLOGIN, BYPASSRLS, SELECT only – PGOPTIONS "-c role=…") with
#   default_transaction_read_only, `psql -X` (no .psqlrc), and first answers the guard row of ops-check.sh psql_ro
#   (role = ottimo_readonly, read only, BYPASSRLS, not superuser); a first session also checks SELECT on the five
#   tables read. Anything else → nothing printed but the reason;
# - on production the SHA-256 of the SQL and of this wrapper must equal the pins SEC wrote in
#   infra/server/guest-demographics.sha256 (decision-log) – no pin file yet = refused on production;
# - output: STDOUT ONLY. No temporary file, no tee, no journald/logger line, nothing under state/, no e-mail. Every
#   row must be `YYYY-MM|<basis asked>|<dimension>|<value>|<n or <3>` with known dimensions and plain values; one
#   row outside that shape (or of the other basis) → the whole output is withheld. Show it to INV only; the repo
#   records only "ran, date, months, basis, EXIT" (SEC R5-02).
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
sql_file="$here/../guest-demographics-monthly.sql"
pins="$here/../guest-demographics.sha256"
envval() { sed -n "s/^$1=//p" "$OTTIMO_HOME/.env" 2>/dev/null | tail -n 1 | tr -d '\r' | sed -e 's/^"//' -e 's/"$//'; }
is_prod=0
if [ "$(envval APP_ENV)" = "production" ] || [ "$(cat "$OTTIMO_HOME/.ottimo-home" 2>/dev/null)" = "production" ] \
  || [ "$(basename "$OTTIMO_HOME")" = "ottimo-prod" ]; then is_prod=1; fi
if [ -n "${PN_TEST_DC:-}" ] && [ "$is_prod" -eq 1 ]; then echo "refused: PN_TEST_DC is not allowed on production" >&2; exit 2; fi
dc() { "${PN_TEST_DC:-$here/dc}" "$@"; }
usage() { echo "usage: $0 --property <CODE> --from YYYY-MM --to YYYY-MM [--basis in_house|arrival]" >&2; exit 2; }

property="" from="" to="" basis="in_house"
while [ $# -gt 0 ]; do
  case "$1" in
    --property) property="${2:-}"; shift 2 || usage ;;
    --from) from="${2:-}"; shift 2 || usage ;;
    --to) to="${2:-}"; shift 2 || usage ;;
    --basis) basis="${2:-}"; shift 2 || usage ;;
    *) usage ;;
  esac
done
month_re='^20[0-9]{2}-(0[1-9]|1[0-2])$'
[[ "$property" =~ ^[A-Z0-9]{2,8}$ ]] || { echo "--property must be ^[A-Z0-9]{2,8}\$ (e.g. DLT)" >&2; usage; }
[[ "$from" =~ $month_re ]] && [[ "$to" =~ $month_re ]] || { echo "--from / --to must be YYYY-MM" >&2; usage; }
[[ "$basis" =~ ^(in_house|arrival)$ ]] || { echo "--basis must be in_house or arrival (one basis per run)" >&2; usage; }
n_months=$(( (10#${to:0:4} * 12 + 10#${to:5:2}) - (10#${from:0:4} * 12 + 10#${from:5:2}) + 1 ))
[ "$n_months" -ge 1 ] && [ "$n_months" -le 24 ] || { echo "--to must be ≥ --from, at most 24 months in all" >&2; exit 2; }
[ -r "$sql_file" ] || { echo "$sql_file missing (copy the whole infra bundle)" >&2; exit 1; }

# SHA pins (SEC R5-02): mandatory on production; checked whenever present.
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
if [ -r "$pins" ]; then
  for f in guest-demographics-monthly.sql bin/guest-demographics.sh; do
    want=$(awk -v f="$f" '$2 == f || $2 == "*" f { print $1 }' "$pins")
    got=$(sha "$here/../$f")
    [[ "$want" =~ ^[0-9a-f]{64}$ ]] && [ "$want" = "$got" ] || { echo "refused: $f does not match the SHA-256 pinned by SEC ($pins)" >&2; exit 2; }
  done
elif [ "$is_prod" -eq 1 ]; then
  echo "refused: no SEC pin file ($pins) – SEC pins the SHA-256 of the SQL and this wrapper before the first production run" >&2; exit 2
fi

# The guard row of ops-check.sh psql_ro – one text, same meaning.
RO_GUARD_SQL="SELECT CASE WHEN current_user = 'ottimo_readonly' AND current_setting('transaction_read_only') = 'on'
  AND (SELECT rolbypassrls AND NOT rolsuper FROM pg_roles WHERE rolname = current_user) THEN 'ro-ok' ELSE 'ro-bad' END;"
PRIV_SQL="SELECT CASE WHEN has_table_privilege('public.guest', 'SELECT') AND has_table_privilege('public.reservation', 'SELECT')
  AND has_table_privilege('public.reservation_guest', 'SELECT') AND has_table_privilege('public.channel', 'SELECT')
  AND has_table_privilege('public.property', 'SELECT') THEN 'priv-ok' ELSE 'priv-bad' END;"
# shellcheck disable=SC2016 # $1…$4 and $POSTGRES_* expand inside the container's shell
PSQL_RO='PGOPTIONS="-c default_transaction_read_only=on -c role=ottimo_readonly" psql -X -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tA -F "|" -v property="$1" -v from_month="$2" -v to_month="$3" -v basis="$4" -f -'

# 1. guard + privileges (nothing of the report is read yet)
pre=$(printf '%s\n%s\n' "$RO_GUARD_SQL" "$PRIV_SQL" | dc exec -T postgres sh -c "$PSQL_RO" sh "$property" "$from" "$to" "$basis" 2>&1) \
  || { echo "FAIL: guard session failed (role ottimo_readonly missing? postgres down?) – nothing read" >&2; exit 1; }
[ "$pre" = "$(printf 'ro-ok\npriv-ok')" ] || { echo "FAIL: guard: the session is not ottimo_readonly READ ONLY with SELECT on the report tables – nothing read" >&2; exit 1; }

# 2. the report, behind the guard row again
rc=0
out=$({ printf '%s\n' "$RO_GUARD_SQL"; cat "$sql_file"; } | dc exec -T postgres sh -c "$PSQL_RO" sh "$property" "$from" "$to" "$basis" 2>&1) || rc=$?
if [ "$rc" -ne 0 ]; then
  if grep -q 'division by zero' <<<"$out"; then echo "refused by the SQL guard: no single property '$property', or parameters invalid – nothing read" >&2; exit 3; fi
  echo "FAIL: query error (exit $rc) – READ ONLY, nothing written, nothing printed" >&2; exit 1
fi
[ "$(head -n 1 <<<"$out")" = ro-ok ] || { echo "FAIL: guard row missing – output withheld" >&2; exit 1; }
rows=$(tail -n +2 <<<"$out")
row_re="^[0-9]{4}-(0[1-9]|1[0-2])\|$basis\|(total|nationality_group|age_band|stay_type|channel_group|channel|website_source)\|[A-Za-z0-9_:<+.-]{1,48}\|([1-9][0-9]{0,6}|0|<3)$"
n=0
while IFS= read -r line; do
  [ -n "$line" ] || continue
  [[ "$line" =~ $row_re ]] || { echo "FAIL: a row is not 'month|$basis|dimension|value|guests' with plain values – whole output withheld" >&2; exit 1; }
  n=$((n + 1))
done <<<"$rows"
echo "OTTIMO guest demographics – property $property – $from..$to – basis $basis – aggregate counts, small groups merged (k = 3) – $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "month|basis|dimension|value|guests"
[ "$n" -eq 0 ] || printf '%s\n' "$rows" | sed '/^$/d'
echo "rows: $n"
