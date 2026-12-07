#!/usr/bin/env bash
# FB-INV-014 daily counting of the anonymous /e/1/… signals of ottimo.vn (DATA spec rounds/round-05/fb-inv-014/
# DATA-spec.md B1, B2; SEC SEC-on-web-analytics.md cards 02, 05, 06, S1; SEC-on-fb-inv-014-spec.md 5 rows 6, 7, 10).
# PRODUCTION STACK ONLY, and only while LANDING_EVENTS=on there – systemd timer ottimo-landing-events@ottimo-prod.timer
# (00:15 Vietnam time), as the deploy user. By hand (rerun or a missed day; same day again = same result):
#   landing-events-daily.sh [--date YYYY-MM-DD]        default: yesterday, Vietnam time
# Steps:
#  1. reads every events file of the landing container's volume (/data/events: events.log + rolled events-*.log[.gz])
#     through `docker compose exec` – the files are 0600 of the container user and never leave the container except
#     as this stream; an unfinished last line of the live file is skipped;
#  2. landing-events/aggregate.jq: keeps only clean lines of the Vietnam day (UTC hour + 7 h), allowed keys only,
#     POST, 204, uri = the allowlist regex (landing-events/regex.jq on track-allowlist.json), event × pos in the
#     allowlist; counts invalid_pair and bad_line (a forbidden key such as an IP = the Caddy filter is broken);
#  3. state/landing-events/landing-daily.csv (exactly 7 columns date,event,pos,lang,src,dev,count, header, no zero
#     row): the rows of that day are REPLACED (rerun-safe), the file is written to a temporary file and moved;
#  4. reads the CSV back: the day's total must equal the valid lines counted – only then the day is "done"
#     (state/landing-events/landing-daily-done.txt);
#  5. state/landing-events/landing-daily-flags.csv (date,flag,value,baseline – numbers only), the day's rows replaced:
#       spike           day total > 20 × median of the 7 previous days' totals (all 7 must be done days)
#       baseline_short  fewer than 7 done days among the 7 previous days (value = how many) – no spike decided
#       dominant        one 5-segment combination of a non-pv event > 50 % of the day's non-pv signals, and ≥ 30 of them
#       invalid_pair    > 0;  bad_line  > 0
#  6. removes every ROLLED file whose lines all belong to done days (never events.log, never a file with an
#     unreadable line – those go at roll_keep_for 168h, the ceiling of 7 days).
# Output: counts and file names only – never a log line. bad_line > 0 → alert (logger -t ottimo-alert) and exit 1
# after the CSV is written, so the unit shows failed. The CSV files are numbers only (no personal data): kept without
# limit, saved encrypted by backup.sh. Raw logs are never in a backup.
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
le="$here/../landing-events"
out_dir="$OTTIMO_HOME/state/landing-events"
log() { echo "[landing-events $(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"; logger -t ottimo-landing-events -- "$*" 2>/dev/null || true; }
alert() { log "ALERT: $*"; logger -t ottimo-alert -- "landing-events: $*" 2>/dev/null || true; }
die() { log "FAIL: $*"; exit 1; }
envval() { sed -n "s/^$1=//p" "$OTTIMO_HOME/.env" 2>/dev/null | tail -n 1 | tr -d '\r' | sed -e 's/^"//' -e 's/"$//'; }

# The production stack = /opt/ottimo-prod (or .ottimo-home says so). A test harness (LE_TEST_DC: another compose
# wrapper) is refused there.
real_prod=0
if [ "$(cat "$OTTIMO_HOME/.ottimo-home" 2>/dev/null)" = "production" ] || [ "$(basename "$OTTIMO_HOME")" = "ottimo-prod" ]; then real_prod=1; fi
if [ -n "${LE_TEST_DC:-}${LE_TEST_DIR:-}" ] && [ "$real_prod" -eq 1 ]; then echo "refused: LE_TEST_* variables are not allowed on production" >&2; exit 2; fi
dc() { "${LE_TEST_DC:-$here/dc}" "$@"; }
events_dir="${LE_TEST_DIR:-/data/events}"

day=""
while [ $# -gt 0 ]; do
  case "$1" in
    --date) day="${2:-}"; shift 2 || true ;;
    *) echo "usage: $0 [--date YYYY-MM-DD]" >&2; exit 2 ;;
  esac
done
# SEC FB-R3-SEC-DATA-07: counting runs on production only, and only while the switch is on.
[ "$(envval APP_ENV)" = "production" ] || { echo "refused: landing events are counted on the production stack only (APP_ENV=production)" >&2; exit 2; }
[ "$(envval LANDING_EVENTS)" = "on" ] || { log "LANDING_EVENTS is not on – nothing to count"; exit 0; }
command -v jq >/dev/null || die "jq is not installed"

dateadd() { jq -nr --arg d "$1" --argjson n "$2" '$d | strptime("%Y-%m-%d") | mktime + $n * 86400 | strftime("%Y-%m-%d")'; }
if [ -z "$day" ]; then day=$(jq -nr 'now + 25200 - 86400 | strftime("%Y-%m-%d")'); fi
[[ "$day" =~ ^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$ ]] && [ "$(dateadd "$day" 0)" = "$day" ] \
  || { echo "--date must be a real day YYYY-MM-DD" >&2; exit 2; }
today_vn=$(jq -nr 'now + 25200 | strftime("%Y-%m-%d")')
[[ "$day" < "$today_vn" ]] || { echo "refused: $day is not over yet in Vietnam (today $today_vn)" >&2; exit 2; }

allow="$le/track-allowlist.json"
[ -r "$allow" ] && [ -r "$le/regex.jq" ] && [ -r "$le/aggregate.jq" ] || die "landing-events/ files missing (copy the whole infra bundle)"
re=$(jq -r -f "$le/regex.jq" "$allow") || die "track-allowlist.json unreadable"

umask 077
mkdir -p "$out_dir"
if command -v flock >/dev/null; then exec 9>"$out_dir/.lock"; flock -n 9 || die "another run is going on"; fi
tmp=$(mktemp -d "$out_dir/.tmp.XXXXXX"); trap 'rm -rf "$tmp"' EXIT

# 1. stream of every events file, each behind "#FILE <name>"; an unfinished last line of the live file is skipped.
# shellcheck disable=SC2016 # expands inside the container's shell
stream='cd "$1" 2>/dev/null || exit 0
for f in events.log events-*.log events-*.log.gz; do
  [ -f "$f" ] || continue
  echo "#FILE $f"
  case "$f" in
    *.gz) gzip -dc "$f" | awk 1 || exit 7 ;;
    *) if [ -s "$f" ] && [ "$(tail -c 1 "$f" | wc -l)" -eq 0 ]; then sed "\$d" "$f"; else cat "$f"; fi ;;
  esac
done'
dc --profile landing exec -T landing sh -c "$stream" sh "$events_dir" > "$tmp/stream" || die "cannot read the events files of the landing container"

# 2. count
jq -R -n --arg day "$day" --arg re "$re" --slurpfile al "$allow" -f "$le/aggregate.jq" < "$tmp/stream" > "$tmp/agg.json" \
  || die "aggregation failed"
valid=$(jq -r '.valid' "$tmp/agg.json"); invalid=$(jq -r '.invalid_pair' "$tmp/agg.json"); badl=$(jq -r '.bad_line' "$tmp/agg.json")

# 3. CSV, rows of the day replaced
csv="$out_dir/landing-daily.csv" flags="$out_dir/landing-daily-flags.csv" done_f="$out_dir/landing-daily-done.txt"
H='date,event,pos,lang,src,dev,count' HF='date,flag,value,baseline'
keep_other_days() { # file header → rows of other days (the header must be exactly ours, or nothing is overwritten)
  [ -s "$1" ] || return 0
  [ "$(head -n 1 "$1")" = "$2" ] || die "$1: unexpected header – not overwritten"
  tail -n +2 "$1" | awk -F, -v d="$day" '$1 != d'
}
{ keep_other_days "$csv" "$H"
  jq -r --arg d "$day" '.counts | to_entries[] | "\($d),\(.key),\(.value)"' "$tmp/agg.json"
} | LC_ALL=C sort > "$tmp/rows"
{ echo "$H"; cat "$tmp/rows"; } > "$tmp/csv"
awk -F, 'NR > 1 && (NF != 7 || $7 !~ /^[1-9][0-9]*$/) { bad = 1 } END { exit bad }' "$tmp/csv" || die "CSV would not have 7 columns"
mv "$tmp/csv" "$csv"

# 4. read back: the day is done only when the CSV holds exactly what was counted
back=$(awk -F, -v d="$day" 'NR > 1 && $1 == d { s += $7 } END { print s + 0 }' "$csv")
[ "$back" = "$valid" ] || die "read-back of $day: CSV total $back, counted $valid – day NOT marked done, no file removed"
{ cat "$done_f" 2>/dev/null || true; echo "$day"; } | LC_ALL=C sort -u > "$tmp/done"; mv "$tmp/done" "$done_f"

# 5. flags
total_of() { awk -F, -v d="$1" 'NR > 1 && $1 == d { s += $7 } END { print s + 0 }' "$csv"; }
prev_totals=() have=0
for i in 1 2 3 4 5 6 7; do
  d=$(dateadd "$day" "-$i")
  if grep -qx "$d" "$done_f"; then have=$((have + 1)); prev_totals+=("$(total_of "$d")"); fi
done
{
  if [ "$have" -lt 7 ]; then echo "$day,baseline_short,$have,7"
  else
    median=$(printf '%s\n' "${prev_totals[@]}" | sort -n | sed -n 4p)
    [ "$valid" -le $((20 * median)) ] || echo "$day,spike,$valid,$median"
  fi
  jq -r --arg d "$day" '[.counts | to_entries[] | select(.key | startswith("pv,") | not) | .value] as $v
    | ($v | add // 0) as $n | ($v | max // 0) as $m
    | if $n >= 30 and $m * 2 > $n then "\($d),dominant,\($m),\($n)" else empty end' "$tmp/agg.json"
  [ "$invalid" -eq 0 ] || echo "$day,invalid_pair,$invalid,"
  [ "$badl" -eq 0 ] || echo "$day,bad_line,$badl,"
} > "$tmp/newflags"
{ keep_other_days "$flags" "$HF"; cat "$tmp/newflags"; } | LC_ALL=C sort > "$tmp/frows"
{ echo "$HF"; cat "$tmp/frows"; } > "$tmp/flags"; mv "$tmp/flags" "$flags"

# 6. rolled files whose every line belongs to a done day
removed=0
while IFS= read -r f; do
  [[ "$f" =~ ^events-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}\.[0-9]{3}\.log(\.gz)?$ ]] || continue
  dc --profile landing exec -T landing rm -f -- "$events_dir/$f" || die "cannot remove rolled file $f"
  removed=$((removed + 1))
done < <(jq -r --rawfile donelist "$done_f" '($donelist | split("\n") | map(select(. != ""))) as $ok
  | .files | to_entries[] | select(.key != "events.log")
  | select((.value | keys) as $k | ($k | length) > 0 and all($k[]; . as $x | $ok | index([$x]) != null)) | .key' "$tmp/agg.json")

log "$day: $valid signals in $(grep -c "^$day," "$csv" || true) rows; invalid_pair $invalid; bad_line $badl; flags: $(cut -d, -f2 "$tmp/newflags" | tr '\n' ' '); rolled files removed: $removed"
if [ "$badl" -gt 0 ]; then alert "$day: $badl events line(s) not clean (a forbidden key, another status/method/uri, or no readable time) – check the Caddy events filter"; exit 1; fi
exit 0
