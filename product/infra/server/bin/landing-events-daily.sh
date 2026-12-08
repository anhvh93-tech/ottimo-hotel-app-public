#!/usr/bin/env bash
# FB-INV-014 daily counting of the anonymous /e/1/… signals of ottimo.vn (DATA spec rounds/round-05/fb-inv-014/
# DATA-spec.md B1, B2; SEC SEC-on-web-analytics.md cards 02, 05, 06, S1; SEC-on-fb-inv-014-spec.md 5 rows 6, 7, 10;
# ARC-on-ops-pr-209.md 01, 02, 05, 06, 07; SEC-on-ops-pr-209.md OPS209-01/02/03).
# PRODUCTION STACK ONLY – systemd timer ottimo-landing-events@ottimo-prod.timer (00:15 Vietnam time), as the deploy
# user. The timer stays enabled while /data/events holds a file, LANDING_EVENTS on OR off: this script is what keeps
# the raw log within 7 days after an `off` (Caddy's roll_keep_for only acts while the events logger exists).
#   landing-events-daily.sh                         timer run: see "Days" below
#   landing-events-daily.sh --date YYYY-MM-DD [--force]   one day again by hand (a missed day, a check)
# Days: on → yesterday (Vietnam) unless already done, plus every earlier day found in the files that is not done;
#       off → only the days found in the files that are not done (an off day is never written as a 0-day);
#       --date → that day. A day already done is recounted only with --date, and then: no file holds it any more →
#       kept as it is ("raw lines gone"); fewer signals than the CSV holds → refused (a file of that day was already
#       removed), unless --force (ARC FB-R5-ARC-OPS-209-01).
# Steps:
#  1. reads every events file of the landing container's volume (/data/events: events.log + rolled events-*.log[.gz])
#     through `docker compose exec` – the files are 0600 of the container user and never leave the container except
#     as this stream; an unfinished last line of the live file is skipped;
#  2. landing-events/aggregate.jq per day: keeps only clean lines of the Vietnam day (UTC hour + 7 h), allowed keys
#     only, POST, 204, printable one-line uri = the allowlist regex (landing-events/regex.jq on track-allowlist.json),
#     event × pos in the allowlist; counts invalid_pair and bad_line (a forbidden key such as an IP = the Caddy filter
#     is broken); lines with no readable time belong to no day: alerted ONCE per file and count (ARC 209-06);
#  3. state/landing-events/landing-daily.csv (exactly 7 columns date,event,pos,lang,src,dev,count, header, no zero
#     row): the rows of that day are REPLACED, the file is written to a temporary file and moved;
#  4. reads the CSV back: the day's total must equal the valid lines counted – only then the day is "done"
#     (state/landing-events/landing-daily-done.txt);
#  5. state/landing-events/landing-daily-flags.csv (date,flag,value,baseline – numbers only), the day's rows replaced:
#       spike           day total > 20 × median of the 7 previous days' totals (all 7 must be done days)
#       baseline_short  fewer than 7 done days among the 7 previous days (value = how many) – no spike decided
#       dominant        one 5-segment combination of a non-pv event > 50 % of the day's non-pv signals, and ≥ 30 of them
#       dominant_pv     one pv combination > 5 × the median of ITS OWN count over the 7 previous days (absent = 0), and
#                       ≥ 50 (SEC S1, DATA B1 step 5) – one row per such combination, baseline = that median; needs 7
#                       done previous days like spike
#       invalid_pair    > 0;  bad_line  > 0;  bad_line_nots  new lines without a readable time (value), this run
#  6. removes every ROLLED file (name: ROLLED_RE – Caddy adds the roll reason, "-size" / "-time"; SEC OPS209-02) whose
#     lines all belong to done days; with LANDING_EVENTS off the live events.log too (its logger is closed). A file
#     with a line of no readable time is never removed here;
#  7. hard cap, on or off: every events* file not written for 7 days (mtime > 10080 min) is deleted (SEC OPS209-01).
# Output: counts only – never a log line, never a file name (rolled names carry a time to the millisecond – SEC
# OPS209-03). bad_line > 0, new lines without time, or a refused recount → alert (logger -t ottimo-alert) and exit 1
# after the CSV is written, so the unit shows failed. The CSV files are numbers only (no personal data): kept without
# limit, saved encrypted by backup.sh. Raw logs are never in a backup.
set -Eeuo pipefail

# Name of a file rolled by Caddy (v2.11.7 seen: events-2026-12-07T18-36-41.160-size.log.gz). infra/ci/check-caddy-
# landing.sh reads THIS line and matches it against files Caddy really rolled – keep it on one line, single quotes.
ROLLED_RE='^events-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}\.[0-9]{3}(-[a-z]+)?\.log(\.gz)?$'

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

day_arg="" force=0
while [ $# -gt 0 ]; do
  case "$1" in
    --date) day_arg="${2:-}"; shift 2 || true ;;
    --force) force=1; shift ;;
    *) echo "usage: $0 [--date YYYY-MM-DD [--force]]" >&2; exit 2 ;;
  esac
done
[ "$force" -eq 0 ] || [ -n "$day_arg" ] || { echo "--force only with --date" >&2; exit 2; }
# SEC FB-R3-SEC-DATA-07: counting runs on production only.
[ "$(envval APP_ENV)" = "production" ] || { echo "refused: landing events are counted on the production stack only (APP_ENV=production)" >&2; exit 2; }
switch=$(envval LANDING_EVENTS); [ "$switch" = on ] || switch=off
command -v jq >/dev/null || die "jq is not installed"

dateadd() { jq -nr --arg d "$1" --argjson n "$2" '$d | strptime("%Y-%m-%d") | mktime + $n * 86400 | strftime("%Y-%m-%d")'; }
today_vn=$(jq -nr 'now + 25200 | strftime("%Y-%m-%d")')
yesterday=$(dateadd "$today_vn" -1)
if [ -n "$day_arg" ]; then
  [[ "$day_arg" =~ ^20[0-9]{2}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$ ]] && [ "$(dateadd "$day_arg" 0)" = "$day_arg" ] \
    || { echo "--date must be a real day YYYY-MM-DD" >&2; exit 2; }
  [[ "$day_arg" < "$today_vn" ]] || { echo "refused: $day_arg is not over yet in Vietnam (today $today_vn)" >&2; exit 2; }
fi

allow="$le/track-allowlist.json"
[ -r "$allow" ] && [ -r "$le/regex.jq" ] && [ -r "$le/aggregate.jq" ] || die "landing-events/ files missing (copy the whole infra bundle)"
re=$(jq -r -f "$le/regex.jq" "$allow") || die "track-allowlist.json unreadable"

umask 077
mkdir -p "$out_dir"
if command -v flock >/dev/null; then exec 9>"$out_dir/.lock"; flock -n 9 || die "another run is going on"; fi
tmp=$(mktemp -d "$out_dir/.tmp.XXXXXX"); trap 'rm -rf "$tmp"' EXIT
csv="$out_dir/landing-daily.csv" flags="$out_dir/landing-daily-flags.csv" done_f="$out_dir/landing-daily-done.txt"
nots_f="$out_dir/landing-daily-nots.txt"   # "<file> <n>" already alerted – server state only, never printed
touch "$done_f"
H='date,event,pos,lang,src,dev,count' HF='date,flag,value,baseline'
rc_final=0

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
n_files=$(grep -c '^#FILE ' "$tmp/stream" || true)

aggregate() { # day → $tmp/agg.json
  jq -R -n --arg day "$1" --arg re "$re" --slurpfile al "$allow" -f "$le/aggregate.jq" < "$tmp/stream" > "$tmp/agg.json" \
    || die "aggregation failed"
}
# A scan with no day: which Vietnam days each file holds, and the lines without a readable time.
aggregate ""; cp "$tmp/agg.json" "$tmp/scan.json"
is_done() { grep -qx "$1" "$done_f"; }

# Days to count
days=()
if [ -n "$day_arg" ]; then days=("$day_arg")
else
  if [ "$switch" = on ] && ! is_done "$yesterday"; then days+=("$yesterday"); fi
  while IFS= read -r d; do
    { [ -n "$d" ] && [[ "$d" < "$today_vn" ]] && ! is_done "$d"; } || continue
    [ "$switch" = on ] && [ "$d" = "$yesterday" ] && continue
    days+=("$d")
  done < <(jq -r '[.files[] | keys[] | select(. != "?")] | unique[]' "$tmp/scan.json")
  # oldest first: the flags of a day look at the days before it
  if [ "${#days[@]}" -gt 1 ]; then
    sorted=(); while IFS= read -r d; do sorted+=("$d"); done < <(printf '%s\n' "${days[@]}" | LC_ALL=C sort -u)
    days=("${sorted[@]}")
  fi
fi

keep_other_days() { # file header day → rows of other days (the header must be exactly ours, or nothing is overwritten)
  [ -s "$1" ] || return 0
  [ "$(head -n 1 "$1")" = "$2" ] || die "$1: unexpected header – not overwritten"
  tail -n +2 "$1" | awk -F, -v d="$3" '$1 != d'
}
total_of() { [ -s "$csv" ] || { echo 0; return 0; }; awk -F, -v d="$1" 'NR > 1 && $1 == d { s += $7 } END { print s + 0 }' "$csv"; }

count_day() { # day → steps 2–5; sets badl_day
  local day="$1" valid invalid back have median prev=() d i
  badl_day=0
  aggregate "$day"
  valid=$(jq -r '.valid' "$tmp/agg.json"); invalid=$(jq -r '.invalid_pair' "$tmp/agg.json"); badl_day=$(jq -r '.bad_line' "$tmp/agg.json")
  if is_done "$day"; then
    if ! jq -e --arg d "$day" '[.files[] | has($d)] | any' "$tmp/agg.json" >/dev/null; then
      log "$day: already counted, raw lines gone – CSV kept ($(total_of "$day") signals)"; badl_day=0; return 0
    fi
    if [ "$valid" -lt "$(total_of "$day")" ] && [ "$force" -eq 0 ]; then
      alert "$day: recount gives $valid signals, the CSV holds $(total_of "$day") – a file of that day was already removed; CSV kept (--force replaces it)"
      rc_final=1; badl_day=0; return 0
    fi
  fi
  # 3. CSV, rows of the day replaced
  { keep_other_days "$csv" "$H" "$day"
    jq -r --arg d "$day" '.counts | to_entries[] | "\($d),\(.key),\(.value)"' "$tmp/agg.json"
  } | LC_ALL=C sort > "$tmp/rows"
  { echo "$H"; cat "$tmp/rows"; } > "$tmp/csv"
  awk -F, 'NR > 1 && (NF != 7 || $7 !~ /^[1-9][0-9]*$/) { bad = 1 } END { exit bad }' "$tmp/csv" || die "CSV would not have 7 columns"
  mv "$tmp/csv" "$csv"
  # 4. read back: the day is done only when the CSV holds exactly what was counted
  back=$(total_of "$day")
  [ "$back" = "$valid" ] || die "read-back of $day: CSV total $back, counted $valid – day NOT marked done, no file removed"
  { cat "$done_f"; echo "$day"; } | LC_ALL=C sort -u > "$tmp/done"; mv "$tmp/done" "$done_f"
  # 5. flags
  have=0
  for i in 1 2 3 4 5 6 7; do
    d=$(dateadd "$day" "-$i")
    if is_done "$d"; then have=$((have + 1)); prev+=("$d"); fi
  done
  {
    if [ "$have" -lt 7 ]; then echo "$day,baseline_short,$have,7"
    else
      median=$(for d in "${prev[@]}"; do total_of "$d"; done | sort -n | sed -n 4p)
      [ "$valid" -le $((20 * median)) ] || echo "$day,spike,$valid,$median"
      jq -r --rawfile c "$csv" --arg d "$day" --argjson prev "$(printf '%s\n' "${prev[@]}" | jq -R . | jq -sc .)" '
        ($c | split("\n") | .[1:] | map(select(. != "") | split(","))) as $rows
        | .counts | to_entries[] | select((.key | startswith("pv,")) and .value >= 50) | .key as $k | .value as $n
        | ([$prev[] as $p | ([$rows[] | select(.[0] == $p and (.[1:6] | join(",")) == $k) | .[6] | tonumber] | add // 0)]
           | sort | .[3]) as $med
        | select($n > 5 * $med) | "\($d),dominant_pv,\($n),\($med)"' "$tmp/agg.json"
    fi
    jq -r --arg d "$day" '[.counts | to_entries[] | select(.key | startswith("pv,") | not) | .value] as $v
      | ($v | add // 0) as $n | ($v | max // 0) as $m
      | if $n >= 30 and $m * 2 > $n then "\($d),dominant,\($m),\($n)" else empty end' "$tmp/agg.json"
    [ "$invalid" -eq 0 ] || echo "$day,invalid_pair,$invalid,"
    [ "$badl_day" -eq 0 ] || echo "$day,bad_line,$badl_day,"
  } > "$tmp/newflags"
  # bad_line_nots of this day stays: it was alerted once and is not recounted (ARC 209-06)
  { keep_other_days "$flags" "$HF" "$day"; { [ ! -s "$flags" ] || awk -F, -v d="$day" 'NR > 1 && $1 == d && $2 == "bad_line_nots"' "$flags"; }
    cat "$tmp/newflags"; } | LC_ALL=C sort > "$tmp/frows"
  { echo "$HF"; cat "$tmp/frows"; } > "$tmp/flags"; mv "$tmp/flags" "$flags"
  log "$day: $valid signals in $(grep -c "^$day," "$csv" || true) rows; invalid_pair $invalid; bad_line $badl_day; flags: $(cut -d, -f2 "$tmp/newflags" | tr '\n' ' ')"
  if [ "$badl_day" -gt 0 ]; then
    alert "$day: $badl_day events line(s) not clean (a forbidden key, another status/method/uri) – check the Caddy events filter"
    rc_final=1
  fi
}

for d in ${days[@]+"${days[@]}"}; do count_day "$d"; done
[ "${#days[@]}" -gt 0 ] || log "no day to count (LANDING_EVENTS=$switch, $n_files events file(s))"

# Lines without a readable time: alert once per file and count (state: nots_f), flag under the last day counted.
new_nots=0
jq -r '.nots | to_entries[] | "\(.key) \(.value)"' "$tmp/scan.json" > "$tmp/nots"
while read -r f n; do
  old=""; [ ! -s "$nots_f" ] || old=$(awk -v f="$f" '$1 == f { print $2 }' "$nots_f" | tail -n 1)
  [ "$n" -le "${old:-0}" ] || new_nots=$((new_nots + n - ${old:-0}))
done < "$tmp/nots"
cp "$tmp/nots" "$nots_f"
if [ "$new_nots" -gt 0 ]; then
  fday=$yesterday; [ "${#days[@]}" -eq 0 ] || fday=${days[${#days[@]}-1]}
  { keep_other_days "$flags" "$HF" "" | awk -F, -v d="$fday" '!($1 == d && $2 == "bad_line_nots")'; echo "$fday,bad_line_nots,$new_nots,"; } \
    | LC_ALL=C sort > "$tmp/frows"
  { echo "$HF"; cat "$tmp/frows"; } > "$tmp/flags"; mv "$tmp/flags" "$flags"
  alert "$new_nots new events line(s) without a readable time (not JSON or no ts) – check the Caddy events filter; alerted once"
  rc_final=1
fi

# 6. files whose every line belongs to a done day: rolled ones; with the switch off, events.log too
removed=0
while IFS= read -r f; do
  if [ "$f" = events.log ]; then [ "$switch" = off ] || continue
  else [[ "$f" =~ $ROLLED_RE ]] || continue; fi
  dc --profile landing exec -T landing rm -f -- "$events_dir/$f" || die "cannot remove a counted events file"
  removed=$((removed + 1))
done < <(jq -r --rawfile donelist "$done_f" '($donelist | split("\n") | map(select(. != ""))) as $ok
  | .files | to_entries[]
  | select((.value | keys) as $k | ($k | length) > 0 and all($k[]; . as $x | $ok | index([$x]) != null)) | .key' "$tmp/scan.json")
# 7. hard cap: nothing older than 7 days, whatever happened above (SEC OPS209-01, DATA B2). While on, Caddy holds
# events.log open: it is never deleted (new lines would go to a deleted file); it is rolled at the next signal after
# 24 h and its lines are counted every day.
keep_live=""; [ "$switch" = off ] || keep_live=events.log
# shellcheck disable=SC2016
capped=$(dc --profile landing exec -T landing sh -c '[ -d "$1" ] || { echo 0; exit 0; }; find "$1" -type f -name "events*" ! -name "${2:-.}" -mmin +10080 -print -delete | wc -l' \
  sh "$events_dir" "$keep_live" | tr -d ' \r') || die "cannot apply the 7-day cap to the events files"
[[ "$capped" =~ ^[0-9]+$ ]] || die "7-day cap: unexpected answer"
log "LANDING_EVENTS=$switch: ${#days[@]} day(s) counted; events files: $n_files read, $removed removed after counting, $capped removed by the 7-day cap"
exit "$rc_final"
