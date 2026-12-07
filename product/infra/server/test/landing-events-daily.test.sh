#!/usr/bin/env bash
# Test of bin/landing-events-daily.sh (FB-INV-014, DATA spec B1/B2, OPS AC4/AC5) with sample events logs, without a
# server: a stub `dc` runs the container side (`exec -T landing …`) on a temp directory (LE_TEST_DIR). Covers:
#   Vietnam day boundary (UTC 16Z = same day, 17Z = next day), the 7-column CSV, invalid_pair, bad_line (forbidden key,
#   other status, %-escaped uri, no readable time), baseline_short, spike, dominant (≥ 30 non-pv, > 50 %), rerun =
#   same files (no doubling), rolled files removed only when all their days are done (gz included, events.log never),
#   an unfinished last line of the live file skipped, refusals (staging, switch off, test hook on production, a day
#   not over, a foreign CSV header), and no log line content ever printed.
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

# ── 1. day boundary, invalid_pair, bad_line, baseline_short ──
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
  echo 'not json at all 198.51.100.7'                                              # → bad_line (no time)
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
2026-11-15,baseline_short,0,7
2026-11-15,invalid_pair,1,"
[ "$(cat "$ST/landing-daily-flags.csv")" = "$want_flags" ] && ok "flags: bad_line 4, invalid_pair 1, baseline_short" \
  || bad "flags: $(cat "$ST/landing-daily-flags.csv")"
case "$out" in *203.0.113*|*198.51.100*|*remote_ip*|*'"uri"'*) bad "output shows log content: $out" ;; *) ok "output: numbers and names only" ;; esac
[ "$(stat -c %a "$ST/landing-daily.csv" 2>/dev/null || stat -f %Lp "$ST/landing-daily.csv")" = 600 ] && ok "CSV mode 0600" || bad "CSV mode"
cp "$ST/landing-daily.csv" "$T/csv1"; cp "$ST/landing-daily-flags.csv" "$T/flags1"
run --date "$D"
cmp -s "$ST/landing-daily.csv" "$T/csv1" && cmp -s "$ST/landing-daily-flags.csv" "$T/flags1" && ok "rerun of the same day: identical files (no doubling)" \
  || bad "rerun changed the files"
[ -f "$EV/events.log" ] && ok "events.log never removed" || bad "events.log removed"
run --date 2026-11-14
grep -q '^2026-11-14,pv,home,en,direct,d,1$' "$ST/landing-daily.csv" && grep -q '^2026-11-15,pv,home,en,direct,d,2$' "$ST/landing-daily.csv" \
  && ok "another day added, the first kept" || bad "day 14: $(cat "$ST/landing-daily.csv")"

# ── 2. rolled files: removed only when every day in them is done; gz read too ──
reset; envfile production on
line 2026-11-20T01Z /e/1/pv/home/en/google/m > "$EV/events.log"
{ line 2026-11-19T17Z /e/1/pv/home/en/direct/d; line 2026-11-20T00Z /e/1/sec/rooms/en/direct/d; } > "$EV/events-2026-11-20T00-30-00.000.log"
{ line 2026-11-20T02Z /e/1/faq/q12/ko/qr/m; } | gzip > "$EV/events-2026-11-20T03-00-00.000.log.gz"
{ line 2026-11-20T16Z /e/1/map/location/zh/other/d; line 2026-11-20T17Z /e/1/map/location/zh/other/d; } > "$EV/events-2026-11-21T00-00-00.000.log"
run --date 2026-11-20
[ "$rc" = 0 ] || bad "clean day rc=$rc: $out"
[ "$(grep -c '^2026-11-20,' "$ST/landing-daily.csv")" = 5 ] && grep -q '^2026-11-20,faq,q12,ko,qr,m,1$' "$ST/landing-daily.csv" \
  && ok "live + rolled + gz files counted" || bad "CSV: $(cat "$ST/landing-daily.csv")"
{ [ ! -e "$EV/events-2026-11-20T00-30-00.000.log" ] && [ ! -e "$EV/events-2026-11-20T03-00-00.000.log.gz" ]; } \
  && ok "rolled files of done days removed (plain + gz)" || bad "rolled files of done days still there: $(ls "$EV")"
[ -e "$EV/events-2026-11-21T00-00-00.000.log" ] && [ -e "$EV/events.log" ] && ok "rolled file with a day not done kept; live file kept" \
  || bad "a file was removed too early: $(ls "$EV")"
run --date 2026-11-21
[ ! -e "$EV/events-2026-11-21T00-00-00.000.log" ] && ok "kept file removed once its last day is done" || bad "not removed after day 21"

# ── 3. spike (7 done days, median) and dominant (≥ 30 non-pv, > 50 %) ──
reset; envfile production on
mkdir -p "$ST"
{ echo 'date,event,pos,lang,src,dev,count'
  for d in 01:1 02:1 03:1 04:2 05:2 06:2 07:2; do echo "2026-10-${d%%:*},pv,home,ru,direct,m,${d#*:}"; done; } > "$ST/landing-daily.csv"
printf '2026-10-%s\n' 01 02 03 04 05 06 07 > "$ST/landing-daily-done.txt"
for _ in $(seq 1 41); do line 2026-10-08T01Z /e/1/pv/home/ru/direct/m; done > "$EV/events.log"
run --date 2026-10-08
grep -qx '2026-10-08,spike,41,2' "$ST/landing-daily-flags.csv" && ok "spike: 41 > 20 × median 2" || bad "spike: $(cat "$ST/landing-daily-flags.csv") $out"
for _ in $(seq 1 40); do line 2026-10-08T01Z /e/1/pv/home/ru/direct/m; done > "$EV/events.log"
run --date 2026-10-08
grep -q ',spike,' "$ST/landing-daily-flags.csv" && bad "40 = 20 × 2 flagged as spike" || ok "no spike at exactly 20 × median (rerun replaced the flag)"
{ for _ in $(seq 1 16); do line 2026-10-09T02Z /e/1/zalo/sticky/vi/facebook/m; done
  for _ in $(seq 1 14); do line 2026-10-09T02Z /e/1/sec/rooms/vi/facebook/m; done
  for _ in $(seq 1 50); do line 2026-10-09T02Z /e/1/pv/home/vi/facebook/m; done; } > "$EV/events.log"
run --date 2026-10-09
grep -qx '2026-10-09,dominant,16,30' "$ST/landing-daily-flags.csv" && ok "dominant: 16 of 30 non-pv (pv not counted)" \
  || bad "dominant: $(cat "$ST/landing-daily-flags.csv")"
{ for _ in $(seq 1 16); do line 2026-10-10T02Z /e/1/zalo/sticky/vi/facebook/m; done
  for _ in $(seq 1 13); do line 2026-10-10T02Z /e/1/sec/rooms/vi/facebook/m; done; } > "$EV/events.log"
run --date 2026-10-10
grep -q '^2026-10-10,dominant' "$ST/landing-daily-flags.csv" && bad "dominant under 30 non-pv" || ok "no dominant with 29 non-pv signals"

# ── 4. refusals ──
envfile staging on; run --date "$D"
[ "$rc" = 2 ] && ok "staging refused" || bad "staging rc=$rc"
envfile production off; run --date "$D"
[ "$rc" = 0 ] && grep -q 'not on' <<<"$out" && ok "switch off: nothing counted, exit 0" || bad "off rc=$rc $out"
envfile production on; run --date 2099-01-01
[ "$rc" = 2 ] && ok "day not over yet refused" || bad "future day rc=$rc"
run --date 2026-02-30
[ "$rc" = 2 ] && ok "impossible date refused" || bad "2026-02-30 rc=$rc"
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
