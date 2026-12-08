#!/usr/bin/env bash
# FB-INV-014 switch of the anonymous counting /e/1/… of ottimo.vn (LANDING_EVENTS in .env → Caddyfile.landing). The
# ONLY way to change LANDING_EVENTS (SEC SEC-on-fb-inv-014-spec.md card R5-05, 5 row 12; DATA spec C3 steps 4–6).
# Run as the deploy user on the PRODUCTION stack (README 12.4):
#   landing-events.sh on --property DLT [--check-only]   checks, then on + smoke POST
#   landing-events.sh off                                 off (always allowed – first step of any landing rollback)
#   landing-events.sh status                              switch in .env and in the running container, events files, timer
# `on` refuses (nothing changed) unless ALL hold – ADR-014 6.3 condition 4 "the notice describes the counting BEFORE
# anything is counted", enforced by the machine, not only by the runbook:
#   (a) the RUNNING landing container serves the five privacy pages (/privacy/ = en, /vi/ /ko/ /zh/ /ru/privacy/), each
#       with exactly one <meta name="ottimo-notice-version">, all five the same version V;
#   (b) the en and vi pages carry the counting sentence approved by SEC (DATA spec C1, Phụ lục A/B);
#   (c) the en home page carries the footer line footer.counting (DATA spec C2);
#   (d) in the database (role ottimo_readonly, READ ONLY, guard row – as ops-check.sh psql_ro), for the one property
#       with code --property: the CURRENT row of privacy_notice_version (superseded_at IS NULL) of each of the five
#       languages has version V and body_sha256 = sha256 of the page served – i.e. publish-privacy-notice.sh --apply
#       ran for exactly these bytes;
#   (e) APP_ENV=production (staging stays off – SEC FB-R3-SEC-DATA-07);
#   (f) /data/events of the running container is writable by the container user (ARC FB-R5-ARC-OPS-209-03: a volume
#       first created by an image without /data/events belongs to root, and Caddy could not open its events file).
# `off` and `status` print the events files as a count, a size and the DAY of the oldest one – never a file name (a
# rolled name carries a time to the millisecond – SEC FB-R5-SEC-OPS209-03). After `off` the daily timer must stay
# enabled until /data/events is empty: it counts the days left and removes the files (7 days at the latest).
# After the switch (landing container re-created with the same image tag) a smoke POST /e/1/pv/home/en/direct/d through
# this host's edge must answer 204, add one line to the events file and none to stdout; otherwise the switch goes back
# to off by itself. The time of the smoke POST is written to state/landing-events.log: DATA subtracts 1 from
# pv/home/en/direct/d of that Vietnam day (SEC R5-05). Every on/off is recorded there too (no personal data).
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
if [ -z "${OTTIMO_HOME:-}" ] && [ -f "$here/../../../.ottimo-home" ]; then OTTIMO_HOME=$(cd "$here/../../.." && pwd); fi
OTTIMO_HOME="${OTTIMO_HOME:-/opt/ottimo}"
export OTTIMO_HOME
state="$OTTIMO_HOME/state"
envf="$OTTIMO_HOME/.env"
log() { echo "[landing-events $(date -u +%Y-%m-%dT%H:%M:%SZ)] $*"; logger -t ottimo-deploy -- "landing-events: $*" 2>/dev/null || true; }
die() { log "REFUSED: $*"; exit 1; }
envval() { sed -n "s/^$1=//p" "$envf" 2>/dev/null | tail -n 1 | tr -d '\r' | sed -e 's/^"//' -e 's/"$//'; }
real_prod=0
if [ "$(cat "$OTTIMO_HOME/.ottimo-home" 2>/dev/null)" = "production" ] || [ "$(basename "$OTTIMO_HOME")" = "ottimo-prod" ]; then real_prod=1; fi
if [ -n "${LE_TEST_DC:-}" ] && [ "$real_prod" -eq 1 ]; then echo "refused: LE_TEST_DC is not allowed on production" >&2; exit 2; fi
dc() { "${LE_TEST_DC:-$here/dc}" "$@"; }

# The approved texts (DATA spec C1 EN/VI = SEC Phụ lục A/B, C2 EN). Searched as plain substrings of the built HTML.
C1_EN='we count page views and taps as daily totals only'
C1_VI='OTTIMO chỉ đếm tổng lượt xem và lượt bấm theo ngày'
FOOTER_EN='No cookies. Visits are counted as daily totals only.'
LOCS="en vi ko zh ru"

cmd="${1:-}"; shift || true
property="" check_only=0
while [ $# -gt 0 ]; do
  case "$1" in
    --property) property="${2:-}"; shift 2 || true ;;
    --check-only) check_only=1; shift ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done
case "$cmd" in on|off|status) ;; *) echo "usage: $0 on --property <CODE> [--check-only] | off | status" >&2; exit 2 ;; esac
[ -r "$envf" ] || { echo "$envf missing" >&2; exit 1; }
cur=$(envval LANDING_EVENTS)
case "${cur:-off}" in on|off) ;; *) echo "LANDING_EVENTS='$cur' in $envf – only on or off (Caddy would not start); fix it with: $0 off" >&2 ;; esac
[ -r "$state/landing_tag" ] && LANDING_TAG=$(cat "$state/landing_tag") || LANDING_TAG=""
export LANDING_TAG

set_switch() { # on|off → .env rewritten in place (same owner and mode), landing container re-created
  local tmp
  tmp=$(mktemp "$state/.env-events.XXXXXX")
  { grep -v '^LANDING_EVENTS=' "$envf" || true; echo "LANDING_EVENTS=$1"; } > "$tmp"
  cat "$tmp" > "$envf"; rm -f "$tmp"
  [ -n "$LANDING_TAG" ] || die "no landing deployed (state/landing_tag)"
  dc --profile landing up --detach --wait --wait-timeout 180 landing >/dev/null || { log "FAIL: landing container not healthy after LANDING_EVENTS=$1"; return 1; }
  echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) switch LANDING_EVENTS=$1 landing_tag=$LANDING_TAG" >> "$state/landing-events.log"
}
events_lines() { # number of lines in the live events file of the running container (0 when absent)
  # shellcheck disable=SC2016
  dc --profile landing exec -T landing sh -c 'cat /data/events/events.log 2>/dev/null | wc -l' | tr -d ' \r' || echo 0
}
events_summary() { # "<n> file(s), <bytes> B, oldest written <YYYY-MM-DD>" – no file name
  local raw n b min
  # shellcheck disable=SC2016
  raw=$(dc --profile landing exec -T landing sh -c '[ -d /data/events ] || exit 0; find /data/events -type f -name "events*" -exec stat -c "%Y %s" {} +' 2>/dev/null) \
    || { echo "unreadable (landing not running?)"; return 0; }
  read -r n b min < <(awk 'NF == 2 && $1 ~ /^[0-9]+$/ && $2 ~ /^[0-9]+$/ { n++; b += $2; if (min == "" || $1 < min) min = $1 }
    END { print n + 0, b + 0, (min == "" ? 0 : min) }' <<<"$raw")
  if [ "${n:-0}" -eq 0 ]; then echo none; return 0; fi
  echo "$n file(s), $b B, oldest written $(jq -nr --argjson t "$min" '$t | strftime("%Y-%m-%d")' 2>/dev/null || echo '?')"
}
smoke_post() { # → HTTP code of one valid signal through this host's edge
  local host port addr
  host=$(envval LANDING_HOST); port="${SMOKE_HTTPS_PORT:-443}"; addr="${SMOKE_ADDR:-127.0.0.1}"
  curl --silent --max-time 20 --retry 3 --retry-delay 3 --retry-all-errors --resolve "$host:$port:$addr" -X POST \
    -H 'Content-Length: 0' -H "Origin: https://$host" -H 'Sec-Fetch-Site: same-origin' -o /dev/null -w '%{http_code}' \
    "https://$host:$port/e/1/pv/home/en/direct/d" || echo 000
}

if [ "$cmd" = status ]; then
  echo "LANDING_EVENTS in .env: ${cur:-<unset> (= off)}"
  echo "LANDING_EVENTS in the running landing container: $(dc --profile landing exec -T landing printenv LANDING_EVENTS 2>/dev/null || echo '<not set or not running>')"
  # shellcheck disable=SC2016
  echo "events files: $(events_summary)"
  echo "daily timer: $(systemctl is-enabled "ottimo-landing-events@$(basename "$OTTIMO_HOME").timer" 2>/dev/null || echo 'not enabled')"
  [ -r "$state/landing-events.log" ] && { echo "last switches / smoke POSTs:"; tail -n 5 "$state/landing-events.log"; }
  exit 0
fi

if [ "$cmd" = off ]; then
  set_switch off || exit 1
  before=$(events_lines); code=$(smoke_post); after=$(events_lines)
  log "events files left: $(events_summary) – keep the daily timer ottimo-landing-events@$(basename "$OTTIMO_HOME").timer ENABLED until there are none: it counts the days left and removes the files (at the latest 7 days after the last write – SEC OPS209-01)"
  if [ "$code" = 204 ] && [ "$before" = "$after" ]; then log "OK: LANDING_EVENTS=off – /e/ answers 204, nothing logged"; exit 0; fi
  log "WARNING: off, but smoke gave $code, events lines $before → $after – check: $0 status"; exit 1
fi

# ── on ──
[ "$(envval APP_ENV)" = production ] || die "counting is switched on only on the production stack (SEC FB-R3-SEC-DATA-07)"
[[ "$property" =~ ^[A-Z0-9]{2,8}$ ]] || die "--property <CODE> required (e.g. DLT)"
[ -n "$LANDING_TAG" ] || die "no landing deployed (state/landing_tag)"
dc --profile landing exec -T landing sh -c 'test -d /data/events && test -w /data/events' >/dev/null 2>&1 \
  || die "(f) /data/events of the running landing is not writable by the container user – the landing-events volume was created by an older image (README 12.4: remove the volume while off, recreate with the new image)"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
# (a)–(c) pages of the RUNNING container
for l in $LOCS; do
  if [ "$l" = en ]; then p=/srv/landing/privacy/index.html; else p="/srv/landing/$l/privacy/index.html"; fi
  dc --profile landing exec -T landing cat "$p" > "$tmp/$l.html" 2>/dev/null && [ -s "$tmp/$l.html" ] \
    || die "(a) the running landing has no privacy page for $l"
done
dc --profile landing exec -T landing cat /srv/landing/index.html > "$tmp/home.html" 2>/dev/null || die "(c) cannot read the en home page"
ver=""
for l in $LOCS; do
  metas=$(grep -oE '<meta [^>]*name="ottimo-notice-version"[^>]*>' "$tmp/$l.html" || true)
  [ "$(grep -c . <<<"$metas" || true)" = 1 ] || die "(a) $l privacy page: not exactly one notice version tag"
  v=$(sed -nE 's/.*[[:space:]]content="([^"]*)".*/\1/p' <<<"$metas")
  [[ "$v" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}(\.[1-9][0-9]?)?$ ]] || die "(a) $l privacy page: version unreadable"
  [ -z "$ver" ] || [ "$ver" = "$v" ] || die "(a) privacy pages carry different versions ($ver, $l $v) – one label for all five"
  ver=$v
  printf '%s %s\n' "$l" "$(sha "$tmp/$l.html")" >> "$tmp/shas"
done
grep -qF "$C1_EN" "$tmp/en.html" || die "(b) en privacy page without the counting sentence – wrong image"
grep -qF "$C1_VI" "$tmp/vi.html" || die "(b) vi privacy page without the counting sentence – wrong image"
grep -qF "$FOOTER_EN" "$tmp/home.html" || die "(c) en home page without the footer line \"$FOOTER_EN\""
# (d) published rows, READ ONLY as ottimo_readonly behind the guard row (ops-check.sh psql_ro)
RO_GUARD_SQL="SELECT CASE WHEN current_user = 'ottimo_readonly' AND current_setting('transaction_read_only') = 'on'
  AND (SELECT rolbypassrls AND NOT rolsuper FROM pg_roles WHERE rolname = current_user) THEN 'ro-ok' ELSE 'ro-bad' END;"
PN_SQL="SELECT 'props|' || count(*) FROM property WHERE code = :'property';
SELECT 'pn|' || n.locale || '|' || n.version || '|' || n.body_sha256
  FROM privacy_notice_version n JOIN property p ON p.organization_id = n.organization_id
 WHERE p.code = :'property' AND n.superseded_at IS NULL ORDER BY n.locale;"
# shellcheck disable=SC2016 # $1 and $POSTGRES_* expand inside the container's shell
db=$(printf '%s\n%s\n' "$RO_GUARD_SQL" "$PN_SQL" | dc exec -T postgres sh -c \
  'PGOPTIONS="-c default_transaction_read_only=on -c role=ottimo_readonly" psql -X -q -v ON_ERROR_STOP=1 -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tA -v property="$1" -f -' \
  sh "$property" 2>/dev/null) || die "(d) database read failed (ottimo_readonly, READ ONLY)"
[ "$(head -n 1 <<<"$db")" = ro-ok ] || die "(d) guard: the session is not ottimo_readonly READ ONLY"
grep -qx 'props|1' <<<"$db" || die "(d) not exactly one property with code $property"
for l in $LOCS; do
  h=$(awk -v l="$l" '$1 == l { print $2 }' "$tmp/shas")
  row=$(grep "^pn|$l|" <<<"$db" || true)
  [ "$(grep -c . <<<"$row" || true)" = 1 ] || die "(d) $l: no single current published notice row"
  [ "$row" = "pn|$l|$ver|$h" ] || die "(d) $l: the current published notice is not version $ver with the bytes served – run publish-privacy-notice.sh --version $ver --apply first (README 12.4 step 4)"
done
log "checks passed: running landing $LANDING_TAG serves notice $ver (5 languages, published bytes), counting sentence en/vi, footer line en"
if [ "$check_only" -eq 1 ]; then log "CHECK ONLY: nothing switched"; exit 0; fi

set_switch on || { set_switch off || true; exit 1; }
before=$(events_lines); t=$(date -u +%Y-%m-%dT%H:%M:%SZ); code=$(smoke_post); sleep 1; after=$(events_lines)
echo "$t smoke POST /e/1/pv/home/en/direct/d code=$code (DATA: subtract 1 from pv,home,en,direct,d of that Vietnam day)" >> "$state/landing-events.log"
stdout_hit=$(dc --profile landing logs --no-color --since 2m landing 2>/dev/null | grep -c '"uri":"/e/' || true)
if [ "$code" = 204 ] && [ "$after" -gt "$before" ] && [ "$stdout_hit" = 0 ]; then
  log "OK: LANDING_EVENTS=on – smoke POST at $t: 204, one line in the events file, none on stdout"
  log "next: sudo systemctl enable --now ottimo-landing-events@$(basename "$OTTIMO_HOME").timer (once; README 12.4 step 6)"
  exit 0
fi
log "FAIL: smoke after on: code $code, events lines $before → $after, /e/ lines on stdout $stdout_hit – switching back off"
set_switch off || true
exit 1
