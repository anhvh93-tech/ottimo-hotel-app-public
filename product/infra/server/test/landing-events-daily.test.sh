#!/usr/bin/env bash
# Test of bin/landing-events-daily.sh (FB-INV-014, DATA spec B1/B2, OPS AC4/AC5; ARC-on-ops-pr-209 01/02/05/06/07,
# SEC-on-ops-pr-209 OPS209-01/02/03) with sample events logs, without a server: a stub `dc` runs the container side
# (`exec -T landing …`) on a temp directory (LE_TEST_DIR). Rolled files carry the names Caddy v2.11.7 really writes
# (events-<time>.<ms>-size.log.gz, -time). Covers:
#   Vietnam day boundary (UTC 16Z = same day, 17Z = next day), the 7-column CSV, invalid_pair, bad_line (forbidden key,
#   other status, %-escaped uri, a uri with a line break), lines without a readable time (alerted once, not per run),
#   baseline_short, spike, dominant (≥ 30 non-pv, > 50 %), dominant_pv (> 5 × own median and ≥ 50), rerun of a done
#   day (same files = same result; fewer lines = refused unless --force; no file left = kept), rolled files removed
#   only when all their days are done (gz included, events.log never while on), timer run with the switch off (days
#   left in the files counted, events.log removed, no 0-day written), the 7-day mtime cap on and off, refusals
#   (staging, test hook on production, a day not over, a foreign CSV header), no log line or file name ever printed.
#   bash product/infra/server/test/landing-events-daily.test.sh
set -Eeuo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/infra/server/bin" "$T/home"
cp "$here/../bin/landing-events-daily.sh" "$T/infra/server/bin/"
cp -R "$here/../landing-events" "$T/infra/server/landing-events"
cat > "$T/infra/server/bin/dc-stub" <<'STUB'
#!/usr/bin/env bash
# stub of bin/dc: only `--profile landing exec -T landing <command…>`, run here instead of in the container
[ "$1 $2 $3 $4 $5" = "--profile landing exec -T landing" ] || { echo "stub dc: unexpected $*" >&2; exit 9; }
shift 5
exec "$@"
STUB
chmod +x "$T/infra/server/bin/"*
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "ok   $*"; }
bad() { fail=$((fail + 1)); echo "FAIL $*"; }
EV="$T/events" ST="$T/home/state/landing-events"
envfile() { printf 'APP_ENV=%s\nLANDING_EVENTS=%s\n' "$1" "$2" > "$T/home/.env"; }
run() { # → sets rc, out
  rc=0
  out=$(env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/home" LE_TEST_DC="$T/infra/server/bin/dc-stub" LE_TEST_DIR="$EV" \
    bash "$T/infra/server/bin/landing-events-daily.sh" "$@" 2>&1) || rc=$?
}
line() { # ts uri [status] [extra json] → one events line as Caddy writes it
  printf '{"level":"info","ts":"%s","logger":"http.log.access.events","msg":"handled request","request":{"proto":"HTTP/2.0","method":"POST","host":"ottimo.vn","uri":"%s"%s},"bytes_read":0,"size":0,"status":%s}\n' \
    "$1" "$2" "${4:-}" "${3:-204}"
}
reset() { rm -rf "$EV" "$T/home/state"; mkdir -p "$EV"; }
aged() { touch -t "$(jq -nr 'now - 8 * 86400 | strftime("%Y%m%d%H%M")')" "$@"; }   # mtime 8 days ago
vnday() { jq -nr --argjson n "$1" 'now + 25200 + $n * 86400 | strftime("%Y-%m-%d")'; } # Vietnam day, n days from today
utc_of() { printf '%sT03Z' "$1"; }                                                   # a ts inside that Vietnam day
noname() { case "$out" in *events-20*) bad "$1: output shows a rolled file name" ;; *) ok "$1: no file name in the output" ;; esac; }

# ── 1. day boundary, invalid_pair, bad_line, lines without time (once), baseline_short, rerun ──
D=2026-11-15
reset; envfile production on
{
  line 2026-11-14T16Z /e/1/pv/home/en/direct/d            # Vietnam 14/11 23:00 – not this day
  line 2026-11-14T17Z /e/1/pv/home/en/direct/d            # Vietnam 15/11 00:00
  line 2026-11-15T03Z /e/1/pv/home/en/direct/d
  line 2026-11-15T16Z /e/1/pv/home/ru/direct/m            # Vietnam 15/11 23:00
  line 2026-11-15T17Z /e/1/pv/home/ru/direct/m            # Vietnam 16/11 00:00 – not this day
  line 2026-11-15T05Z /e/1/zalo/sticky/vi/facebook/m
  line 2026-11-15T05Z /e/1/zalo/privacy/vi/facebook/m     # each segment allowed, the pair is not → invalid_pair
  line 2026-11-15T05Z /e/1/pv/home/en/direct/d 204 ',"remote_ip":"203.0.113.9"'   # Caddy filter broken → bad_line
  line 2026-11-15T05Z /e/1/pv/home/en/direct/d 404                                 # → bad_line
  line 2026-11-15T05Z '/e/1/%70v/home/en/direct/d'                                 # → bad_line (SEC R5-06)
  line 2026-11-15T05Z '/e/1/pv/home/en/direct/d\n/x'                               # → bad_line (ARC 209-05 b)
  echo 'not json at all 198.51.100.7'                                              # → no time: alerted once
  printf '{"level":"info","ts":"2026-11-15T06Z","logger":"http.log.acc'            # unfinished last line: skipped
} > "$EV/events.log"
run --date "$D"
want_csv="date,event,pos,lang,src,dev,count
2026-11-15,pv,home,en,direct,d,2
2026-11-15,pv,home,ru,direct,m,1
2026-11-15,zalo,sticky,vi,facebook,m,1"
[ "$rc" = 1 ] && ok "bad lines → exit 1 after writing" || bad "rc=$rc: $out"
[ "$(cat "$ST/landing-daily.csv")" = "$want_csv" ] && ok "CSV: Vietnam day boundary 16Z/17Z, 7 columns, exact rows" \
  || bad "CSV: $(cat "$ST/landing-daily.csv")"
want_flags="date,flag,value,baseline
2026-11-15,bad_line,4,
2026-11-15,bad_line_nots,1,
2026-11-15,baseline_short,0,7
2026-11-15,invalid_pair,1,"
[ "$(cat "$ST/landing-daily-flags.csv")" = "$want_flags" ] && ok "flags: bad_line 4 (incl. a uri with a line break), bad_line_nots 1, invalid_pair 1, baseline_short" \
  || bad "flags: $(cat "$ST/landing-daily-flags.csv")"
grep -q 'without a readable time' <<<"$out" && ok "line without time: alerted" || bad "no alert for the line without time"
case "$out" in *203.0.113*|*198.51.100*|*remote_ip*|*'"uri"'*) bad "output shows log content: $out" ;; *) ok "output: numbers only" ;; esac
[ "$(stat -c %a "$ST/landing-daily.csv" 2>/dev/null || stat -f %Lp "$ST/landing-daily.csv")" = 600 ] && ok "CSV mode 0600" || bad "CSV mode"
cp "$ST/landing-daily.csv" "$T/csv1"; cp "$ST/landing-daily-flags.csv" "$T/flags1"
run --date "$D"
cmp -s "$ST/landing-daily.csv" "$T/csv1" && cmp -s "$ST/landing-daily-flags.csv" "$T/flags1" && ok "rerun of the same day: identical files (no doubling)" \
  || bad "rerun changed the files: $(cat "$ST/landing-daily-flags.csv")"
grep -q 'without a readable time' <<<"$out" && bad "line without time alerted a second time (ARC 209-06)" || ok "line without time: not alerted again"
[ -f "$EV/events.log" ] && ok "events.log never removed while on" || bad "events.log removed"
run --date 2026-11-14
grep -q '^2026-11-14,pv,home,en,direct,d,1$' "$ST/landing-daily.csv" && grep -q '^2026-11-15,pv,home,en,direct,d,2$' "$ST/landing-daily.csv" \
  && ok "another day added, the first kept" || bad "day 14: $(cat "$ST/landing-daily.csv")"

# ── 2. rolled files (real Caddy names): removed only when every day in them is done; gz read too ──
reset; envfile production on
R1=events-2026-11-20T00-30-00.000-size.log R2=events-2026-11-20T03-00-00.000-time.log.gz R3=events-2026-11-21T00-00-00.000-size.log
line 2026-11-20T01Z /e/1/pv/home/en/google/m > "$EV/events.log"
{ line 2026-11-19T17Z /e/1/pv/home/en/direct/d; line 2026-11-20T00Z /e/1/sec/rooms/en/direct/d; } > "$EV/$R1"
{ line 2026-11-20T02Z /e/1/faq/q12/ko/qr/m; } | gzip > "$EV/$R2"
{ line 2026-11-20T16Z /e/1/map/location/zh/other/d; line 2026-11-20T17Z /e/1/map/location/zh/other/d; } > "$EV/$R3"
line 2026-11-20T05Z /e/1/pv/home/vi/direct/m > "$EV/events-other-name.log"      # not a rolled name: never removed by step 6
run --date 2026-11-20
[ "$rc" = 0 ] || bad "clean day rc=$rc: $out"
[ "$(grep -c '^2026-11-20,' "$ST/landing-daily.csv")" = 6 ] && grep -q '^2026-11-20,faq,q12,ko,qr,m,1$' "$ST/landing-daily.csv" \
  && ok "live + rolled + gz files counted" || bad "CSV: $(cat "$ST/landing-daily.csv")"
{ [ ! -e "$EV/$R1" ] && [ ! -e "$EV/$R2" ]; } && ok "rolled files of done days removed (-size plain, -time gz – SEC OPS209-02)" \
  || bad "rolled files of done days still there: $(ls "$EV")"
[ -e "$EV/$R3" ] && [ -e "$EV/events.log" ] && ok "rolled file with a day not done kept; live file kept" \
  || bad "a file was removed too early: $(ls "$EV")"
[ -e "$EV/events-other-name.log" ] && ok "a file without the rolled-name pattern is not removed after counting" || bad "odd name removed"
noname "rolled files"
run --date 2026-11-21
[ ! -e "$EV/$R3" ] && ok "kept file removed once its last day is done" || bad "not removed after day 21"
# ARC 209-01: rerun of a done day whose files are partly or wholly gone
cp "$ST/landing-daily.csv" "$T/csv2"
mv "$EV/events.log" "$T/live"; mv "$EV/events-other-name.log" "$T/other"
run --date 2026-11-20
[ "$rc" = 0 ] && grep -q 'raw lines gone' <<<"$out" && cmp -s "$ST/landing-daily.csv" "$T/csv2" \
  && ok "rerun of a done day with no file left: CSV kept, exit 0" || bad "gone rerun rc=$rc: $out"
mv "$T/live" "$EV/events.log"
run --date 2026-11-20
[ "$rc" = 1 ] && cmp -s "$ST/landing-daily.csv" "$T/csv2" && grep -q 'CSV kept' <<<"$out" \
  && ok "rerun with fewer lines than the CSV: refused, CSV kept, exit 1" || bad "fewer rerun rc=$rc: $out"
run --date 2026-11-20 --force
[ "$rc" = 0 ] && [ "$(grep -c '^2026-11-20,' "$ST/landing-daily.csv")" = 1 ] && ok "--force replaces the day with the lines left" \
  || bad "--force rc=$rc: $(grep '^2026-11-20,' "$ST/landing-daily.csv")"

# ── 3. spike (7 done days, median), dominant (≥ 30 non-pv, > 50 %), dominant_pv (> 5 × own median, ≥ 50) ──
reset; envfile production on
mkdir -p "$ST"
{ echo 'date,event,pos,lang,src,dev,count'
  for d in 01:1 02:1 03:1 04:2 05:2 06:2 07:2; do echo "2026-10-${d%%:*},pv,home,ru,direct,m,${d#*:}"; done; } > "$ST/landing-daily.csv"
printf '2026-10-%s\n' 01 02 03 04 05 06 07 > "$ST/landing-daily-done.txt"
for _ in $(seq 1 41); do line 2026-10-08T01Z /e/1/pv/home/ru/direct/m; done > "$EV/events.log"
run --date 2026-10-08
grep -qx '2026-10-08,spike,41,2' "$ST/landing-daily-flags.csv" && ok "spike: 41 > 20 × median 2" || bad "spike: $(cat "$ST/landing-daily-flags.csv") $out"
for _ in $(seq 1 40); do line 2026-10-08T01Z /e/1/pv/home/ru/direct/m; done > "$EV/events.log"
run --date 2026-10-08 --force
grep -q ',spike,' "$ST/landing-daily-flags.csv" && bad "40 = 20 × 2 flagged as spike" || ok "no spike at exactly 20 × median (--force rerun replaced the flag)"
{ for _ in $(seq 1 16); do line 2026-10-09T02Z /e/1/zalo/sticky/vi/facebook/m; done
  for _ in $(seq 1 14); do line 2026-10-09T02Z /e/1/sec/rooms/vi/facebook/m; done
  for _ in $(seq 1 50); do line 2026-10-09T02Z /e/1/pv/home/vi/facebook/m; done; } > "$EV/events.log"
run --date 2026-10-09
grep -qx '2026-10-09,dominant,16,30' "$ST/landing-daily-flags.csv" && ok "dominant: 16 of 30 non-pv (pv not counted)" \
  || bad "dominant: $(cat "$ST/landing-daily-flags.csv")"
grep -qx '2026-10-09,dominant_pv,50,0' "$ST/landing-daily-flags.csv" && ok "dominant_pv: a pv combination never seen in the 7 done days before, 50 signals" \
  || bad "dominant_pv 10-09: $(cat "$ST/landing-daily-flags.csv")"
grep -q '^2026-10-08,dominant_pv' "$ST/landing-daily-flags.csv" && bad "dominant_pv under 50 signals" || ok "no dominant_pv under 50 signals (10-08: 40)"
{ echo 'date,event,pos,lang,src,dev,count'
  for d in 11 12 13 14 15 16 17; do echo "2026-10-$d,pv,home,ru,direct,m,10"; echo "2026-10-$d,pv,privacy,en,google,d,3"; done; } > "$ST/landing-daily.csv"
printf '2026-10-%s\n' 11 12 13 14 15 16 17 > "$ST/landing-daily-done.txt"
{ for _ in $(seq 1 51); do line 2026-10-18T02Z /e/1/pv/home/ru/direct/m; done
  for _ in $(seq 1 50); do line 2026-10-18T02Z /e/1/pv/home/ko/qr/m; done
  for _ in $(seq 1 49); do line 2026-10-18T02Z /e/1/pv/home/zh/qr/m; done
  for _ in $(seq 1 15); do line 2026-10-18T02Z /e/1/pv/privacy/en/google/d; done; } > "$EV/events.log"
run --date 2026-10-18
fl=$(grep '^2026-10-18,dominant_pv,' "$ST/landing-daily-flags.csv" || true)
[ "$fl" = "2026-10-18,dominant_pv,50,0
2026-10-18,dominant_pv,51,10" ] && ok "dominant_pv: 51 > 5 × 10 and a new combination 50 (median 0); 49 (< 50) and 15 = 5 × 3 not flagged" \
  || bad "dominant_pv: $fl"

# ── 4. switch off: the timer run still counts what is left and removes the files; 7-day cap (SEC OPS209-01) ──
reset; envfile production off
run
[ "$rc" = 0 ] && grep -q 'no day to count' <<<"$out" && [ ! -s "$ST/landing-daily-done.txt" ] && ok "off, no file: nothing counted, no 0-day, exit 0" \
  || bad "off empty rc=$rc: $out"
P=$(vnday -3) Y=$(vnday -1)
line "$(utc_of "$P")" /e/1/pv/home/en/direct/d > "$EV/events.log"
line "$(utc_of "$P")" /e/1/sec/rooms/en/direct/d > "$EV/events-2026-01-01T00-00-00.000-size.log"
run
[ "$rc" = 0 ] && grep -q "^$P,pv,home,en,direct,d,1$" "$ST/landing-daily.csv" && grep -qx "$P" "$ST/landing-daily-done.txt" \
  && ! grep -qx "$Y" "$ST/landing-daily-done.txt" && ok "off: a day left in the files counted; yesterday not written as a 0-day" \
  || bad "off count rc=$rc: $out / $(cat "$ST/landing-daily-done.txt" 2>/dev/null)"
[ -z "$(ls -A "$EV")" ] && ok "off: events.log and the rolled file removed once their day is done" || bad "off: files left $(ls "$EV" | wc -l)"
echo 'not json' > "$EV/events.log"; aged "$EV/events.log"
echo 'not json' > "$EV/events-2026-01-02T00-00-00.000-time.log"
run
[ ! -e "$EV/events.log" ] && [ -e "$EV/events-2026-01-02T00-00-00.000-time.log" ] && grep -q '1 removed by the 7-day cap' <<<"$out" \
  && ok "off: a file not written for 7 days goes by the cap (even with a line without time); a fresh one stays" \
  || bad "off cap: $(ls "$EV" | wc -l) files, $out"
noname "off run"
envfile production on; rm -rf "$EV"; mkdir -p "$EV"
line "$(utc_of "$(vnday -9)")" /e/1/pv/home/en/direct/d > "$EV/events-2026-01-03T00-00-00.000-size.log"; aged "$EV/"*
echo 'not json' > "$EV/events-2026-01-04T00-00-00.000-size.log"; aged "$EV/events-2026-01-04T00-00-00.000-size.log"
line "$(utc_of "$Y")" /e/1/pv/home/en/direct/d > "$EV/events.log"
run
[ "$(find "$EV" -type f ! -name events.log | wc -l | tr -d ' ')" = 0 ] && grep -qx "$(vnday -9)" "$ST/landing-daily-done.txt" && grep -qx "$Y" "$ST/landing-daily-done.txt" \
  && ok "on, timer run: yesterday + a day left behind counted, old files gone (after counting / by the cap)" \
  || bad "on timer run rc=$rc: $(ls "$EV" | wc -l) files; $out"
aged "$EV/events.log"; run
[ -e "$EV/events.log" ] && ok "on: the live events.log is never deleted by age (Caddy holds it open)" || bad "on: live file deleted by the cap"

# ── 5. refusals ──
envfile staging on; run --date "$D"
[ "$rc" = 2 ] && ok "staging refused" || bad "staging rc=$rc"
envfile production on; run --date 2099-01-01
[ "$rc" = 2 ] && ok "day not over yet refused" || bad "future day rc=$rc"
run --date 2026-02-30
[ "$rc" = 2 ] && ok "impossible date refused" || bad "2026-02-30 rc=$rc"
run --force
[ "$rc" = 2 ] && ok "--force without --date refused" || bad "--force alone rc=$rc"
mkdir -p "$T/ottimo-prod"; printf 'APP_ENV=production\nLANDING_EVENTS=on\n' > "$T/ottimo-prod/.env"
rc=0; env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/ottimo-prod" LE_TEST_DC="$T/infra/server/bin/dc-stub" \
  bash "$T/infra/server/bin/landing-events-daily.sh" --date "$D" >/dev/null 2>&1 || rc=$?
[ "$rc" = 2 ] && ok "test hook refused on the production stack" || bad "hook on production rc=$rc"
reset; envfile production on; mkdir -p "$ST"; printf 'something,else\n1,2\n' > "$ST/landing-daily.csv"
line 2026-11-15T03Z /e/1/pv/home/en/direct/d > "$EV/events.log"
run --date "$D"
[ "$rc" = 1 ] && [ "$(cat "$ST/landing-daily.csv")" = "$(printf 'something,else\n1,2')" ] && ok "foreign CSV header: refused, file untouched" \
  || bad "foreign header rc=$rc"

echo "landing-events-daily: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
