#!/usr/bin/env bash
# FB-INV-014 weekly summary of ottimo.vn visits (DATA spec rounds/round-05/fb-inv-014/DATA-spec.md B3, E2 task 5,
# AC7; ARC FB-R5-ARC-OPS-209-07; SEC S2, R5-05). PRODUCTION STACK ONLY – systemd timer
# ottimo-landing-events-weekly@ottimo-prod.timer (Monday 08:00 Vietnam time), as the deploy user.
#   landing-events-weekly.sh --property DLT                       last Monday–Sunday (Vietnam), e-mailed
#   landing-events-weekly.sh --property DLT --week 2026-12-07     that week (a Monday) again, e-mailed
#   landing-events-weekly.sh --property DLT [--week …] --print    the text on stdout, nothing sent (ORC pastes it)
# Reads state/landing-events/landing-daily.csv, landing-daily-flags.csv, landing-daily-done.txt (written by
# landing-events-daily.sh), the 204 smoke POST times of state/landing-events.log, and the Desk count of website
# booking requests per Vietnam day (bin/website-requests-daily.sh: ottimo_readonly, READ ONLY, count(*) only).
# The 9 lines of B3 are computed by landing-events/weekly.jq (rules there: flagged days left out and named, smoke
# POSTs taken off pv/home/en/direct/d, comparison of daily averages, no division by zero).
# E-mail: text/plain (the B3 text) + text/html (OTTIMO brand: Ink on Ivory, Lora title, Be Vietnam Pro body, one
# Light Oak rule) to the shared OTTIMO mailbox = EMAIL_FROM of the stack, through the worker's SMTP relay path
# (landing-events/weekly-mail.mjs in a one-off worker container, like mail-test.mjs). No address in argv, stdin of
# this script, output or log. Nothing is written: the text lives in memory and in the sent e-mail only.
# Output: counts, days and group names only – never a raw log line, a rolled file name or an address (checked before
# printing or sending: no "events-<digit>", no "@").
# Failures → logger -t ottimo-alert + exit 1 (unit failed):
#   - CSV / flags / done file missing or not in the daily script's format → nothing sent;
#   - Desk count failed → the summary is STILL sent (line 6 "không đọc được", noted in line 9), then exit 1: the
#     web numbers reach INV on Monday and the DB problem is alerted separately;
#   - e-mail failed.
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
le="$here/../landing-events"
st="$OTTIMO_HOME/state/landing-events"
log() { echo "[landing-events-weekly $(date -u +%Y-%m-%dT%H:%M:%SZ)] $*" >&2; logger -t ottimo-landing-events -- "weekly: $*" 2>/dev/null || true; }
alert() { log "ALERT: $*"; logger -t ottimo-alert -- "landing-events-weekly: $*" 2>/dev/null || true; }
fail() { alert "$*"; exit 1; }
envval() { sed -n "s/^$1=//p" "$OTTIMO_HOME/.env" 2>/dev/null | tail -n 1 | tr -d '\r' | sed -e 's/^"//' -e 's/"$//'; }

real_prod=0
if [ "$(cat "$OTTIMO_HOME/.ottimo-home" 2>/dev/null)" = "production" ] || [ "$(basename "$OTTIMO_HOME")" = "ottimo-prod" ]; then real_prod=1; fi
if [ -n "${LE_TEST_DC:-}${PN_TEST_DC:-}${LE_TEST_TODAY:-}" ] && [ "$real_prod" -eq 1 ]; then echo "refused: test variables are not allowed on production" >&2; exit 2; fi
dc() { "${LE_TEST_DC:-$here/dc}" "$@"; }
usage() { echo "usage: $0 --property <CODE> [--week YYYY-MM-DD (a Monday)] [--print]" >&2; exit 2; }

property="" week="" print=0
while [ $# -gt 0 ]; do
  case "$1" in
    --property) property="${2:-}"; shift 2 || usage ;;
    --week) week="${2:-}"; shift 2 || usage ;;
    --print) print=1; shift ;;
    *) usage ;;
  esac
done
[[ "$property" =~ ^[A-Z0-9]{2,8}$ ]] || { echo "--property must be ^[A-Z0-9]{2,8}\$ (e.g. DLT)" >&2; usage; }
# SEC FB-R3-SEC-DATA-07: the counts exist on production only.
[ "$(envval APP_ENV)" = "production" ] || { echo "refused: the weekly summary runs on the production stack only (APP_ENV=production)" >&2; exit 2; }
command -v jq >/dev/null || fail "jq is not installed"
[ -r "$le/weekly.jq" ] && [ -r "$le/weekly-mail.mjs" ] && [ -x "$here/website-requests-daily.sh" ] \
  || fail "weekly files missing (copy the whole infra bundle)"

dateadd() { jq -nr --arg d "$1" --argjson n "$2" '$d | strptime("%Y-%m-%d") | mktime + $n * 86400 | strftime("%Y-%m-%d")'; }
weekday() { jq -nr --arg d "$1" '$d | strptime("%Y-%m-%d") | mktime | gmtime | .[6]'; }   # 0 = Sunday
today_vn=${LE_TEST_TODAY:-$(jq -nr 'now + 25200 | strftime("%Y-%m-%d")')}   # LE_TEST_TODAY: tests only
if [ -n "$week" ]; then
  [[ "$week" =~ ^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$ ]] && [ "$(dateadd "$week" 0)" = "$week" ] \
    || { echo "--week must be a real day YYYY-MM-DD" >&2; exit 2; }
  [ "$(weekday "$week")" = 1 ] || { echo "--week must be a Monday" >&2; exit 2; }
  ws="$week"
else
  dow=$(weekday "$today_vn"); back=$(( (dow + 6) % 7 + 7 ))   # Monday of last week
  ws=$(dateadd "$today_vn" "-$back")
fi
we=$(dateadd "$ws" 6)
[[ "$we" < "$today_vn" ]] || { echo "refused: the week $ws..$we is not over yet in Vietnam (today $today_vn)" >&2; exit 2; }

# 1. the daily files, exactly in the daily script's format (numbers and allowlisted names only)
csv="$st/landing-daily.csv" flags="$st/landing-daily-flags.csv" done_f="$st/landing-daily-done.txt"
for f in "$csv" "$flags" "$done_f"; do [ -r "$f" ] || fail "a daily file is missing under state/landing-events (has the daily timer run?)"; done
[ "$(head -n 1 "$csv")" = 'date,event,pos,lang,src,dev,count' ] \
  && awk -F, 'NR > 1 && (NF != 7 || $1 !~ /^20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ || $7 !~ /^[1-9][0-9]*$/ || $0 !~ /^[a-z0-9,_-]+$/) { bad = 1 } END { exit bad }' "$csv" \
  || fail "landing-daily.csv is not in the daily format – nothing sent"
[ "$(head -n 1 "$flags")" = 'date,flag,value,baseline' ] \
  && awk -F, 'NR > 1 && (NF != 4 || $1 !~ /^20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ || $2 !~ /^[a-z_]+$/ || $3 !~ /^[0-9]+$/ || $4 !~ /^[0-9]*$/) { bad = 1 } END { exit bad }' "$flags" \
  || fail "landing-daily-flags.csv is not in the daily format – nothing sent"
awk '$0 !~ /^20[0-9][0-9]-[0-9][0-9]-[0-9][0-9]$/ { bad = 1 } END { exit bad }' "$done_f" || fail "landing-daily-done.txt is not a list of days – nothing sent"

# 2. smoke POSTs that reached the events file (landing-events.sh on writes "<UTC> smoke POST /e/1/pv/home/en/direct/d code=204 …")
smoke=$(sed -nE 's#^(20[0-9]{2}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z) smoke POST /e/1/pv/home/en/direct/d code=204( .*)?$#\1#p' \
  "$OTTIMO_HOME/state/landing-events.log" 2>/dev/null || true)

# 3. Desk: website booking requests per Vietnam day of the week (count only)
desk="" db_fail=0
if rows=$("$here/website-requests-daily.sh" --property "$property" --from "$ws" --to "$we" 2>/dev/null); then
  desk=$(awk -F'|' '{ s += $2 } END { print s + 0 }' <<<"$rows")
else
  db_fail=$?   # 1 DB/guard/shape · 2 parameters · 3 no single property (website-requests-daily.sh)
fi

# 4. the summary (in memory only)
msg=$(jq -n --rawfile csv "$csv" --rawfile flags "$flags" --rawfile donelist "$done_f" --rawfile smoke <(printf '%s\n' "$smoke") \
  --arg ws "$ws" --arg desk "$desk" -f "$le/weekly.jq") || fail "summary could not be computed – nothing sent"
text=$(jq -r '.text' <<<"$msg")
[ "$(grep -c '' <<<"$text")" -ge 16 ] || fail "summary shorter than the B3 template – nothing sent"
if grep -qE 'events-[0-9]|@' <<<"$msg"; then fail "summary holds a file name or an address – withheld"; fi

if [ "$print" -eq 1 ]; then
  printf '%s\n' "$text"
else
  prog=$(cat "$le/weekly-mail.mjs")
  # ARC WK-04 (a): a hung docker never holds the unit (TimeoutStartSec is the outer cap); coreutils timeout is on the
  # server, absent on a bare macOS test machine. ARC WK-06: exit code + one safe stderr line kept for the alert.
  tmo=(); if command -v timeout >/dev/null; then tmo=(timeout 300); fi
  mrc=0
  raw=$(${tmo[@]+"${tmo[@]}"} "${LE_TEST_DC:-$here/dc}" run --rm --no-deps -T --entrypoint node worker --input-type=module -e "$prog" \
    <<<"$msg" 2>&1) || mrc=$?
  res=$(grep -E '^weekly-mail: (sent|failed \([A-Za-z0-9_ .-]*\))$' <<<"$raw" | tail -n 1 || true)
  # reason: the last other line, only if it is short plain text without an address; otherwise withheld
  why=$(grep -vE '^weekly-mail: ' <<<"$raw" | sed '/^[[:space:]]*$/d' | tail -n 1 | sed 's/^[[:space:]]*//' || true)
  [[ "$why" =~ ^[A-Za-z0-9\ ._:/\(\),=-]{1,160}$ ]] && [[ "$why" != *events-[0-9]* ]] || why="stderr withheld"
  [ "$mrc" -ne 124 ] || why="timed out after 300 s"
  case "$res" in
    "weekly-mail: sent") log "week $ws..$we: summary sent to the shared mailbox" ;;
    "weekly-mail: failed ("*) fail "week $ws..$we: e-mail ${res#weekly-mail: }, exit $mrc" ;;
    *) fail "week $ws..$we: no answer from the one-off worker (exit $mrc: $why) – run again with --print" ;;
  esac
fi
[ "$db_fail" -eq 0 ] || fail "week $ws..$we: Desk count of website requests failed (website-requests-daily.sh exit $db_fail: 1 DB/guard, 3 unknown property) – line 6 says 'không đọc được'"
exit 0
