#!/usr/bin/env bash
# Test of the /e/ route guard of infra/server/bin/deploy-landing.sh (SEC FB-R5-SEC-FELP-01, FB-INV-014) and of the
# LANDING_EVENTS checks (SEC FB-R5-SEC-DATA-05). Self-contained: small fake landing images FROM alpine (a home page,
# with or without a JS file holding "/e/1/" = the counting module), a temp OTTIMO_HOME whose infra/caddy/Caddyfile.landing
# is the repo's file or a broken copy. Every case runs --check-only (or stops before `switch`): no container started.
#   bash infra/server/test/deploy-landing-route.test.sh        (workstation or CI; needs docker, jq)
# Cases: counting image + repo Caddyfile → passes (off, on is checked by landing-events.sh) · no /e/ route → refused ·
# route regex ≠ allowlist → refused · allowlist inside the image ≠ bundle copy, or absent → refused (ARC 209-04) · Caddyfile missing → refused · two `log_name events` → refused · import line
# missing → refused · image without the module, no Caddyfile → passes · --rollback to a counting image without the
# route → refused · LANDING_EVENTS=on + --rollback → refused · LANDING_EVENTS=yes → refused.
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
infra=$(cd "$here/../.." && pwd)
script="$infra/server/bin/deploy-landing.sh"
caddy_src="$infra/caddy/Caddyfile.landing"
if [ -e /opt/ottimo-prod ] || [ -e /opt/ottimo/.ottimo-home ]; then
  echo "refused: this is an OTTIMO server – run this test on a workstation or in CI" >&2; exit 2
fi
base="${BASE_IMAGE:-alpine:3.20}"
repo=ottimo-landing-route-test

home=$(mktemp -d "${TMPDIR:-/tmp}/dlr-test.XXXXXX")
mkdir -p "$home/secrets" "$home/state" "$home/bin" "$home/img" "$home/infra/caddy"
printf '# test\n' > "$home/secrets/landing_access"
write_env() { # LANDING_EVENTS value
  cat > "$home/.env" <<ENV
APP_ENV=staging
EDGE_MODE=edge
LANDING_HOST=landing.dlr-test.invalid
LANDING_WWW_HOST=www.landing.dlr-test.invalid
LANDING_IMAGE=$repo
LANDING_BASE_URL=https://landing.dlr-test.invalid
LANDING_PUBLIC_API=off
LANDING_EVENTS=$1
ENV
}
if ! command -v flock >/dev/null; then printf '#!/bin/sh\nexit 0\n' > "$home/bin/flock"; chmod +x "$home/bin/flock"; fi
built=()
cleanup() { [ "${#built[@]}" -eq 0 ] || docker image rm "${built[@]}" >/dev/null 2>&1 || true; rm -rf "$home"; }
trap cleanup EXIT

img() { # tag counting(0|1) [allowlist: same (default) | other | none]
  local d="$home/img/$1"
  mkdir -p "$d/srv/landing/_astro" "$d/usr/share/ottimo"
  printf '<html><body>home</body></html>\n' > "$d/srv/landing/index.html"
  printf 'export const a=1;\n' > "$d/srv/landing/_astro/page.js"
  if [ "$2" -eq 1 ]; then printf 'const p=`/e/1/${e}/${p}`;navigator.sendBeacon(p);\n' > "$d/srv/landing/_astro/track.js"; fi
  case "${3:-same}" in
    same) cp "$infra/server/landing-events/track-allowlist.json" "$d/usr/share/ottimo/" ;;
    other) jq '.srcs -= ["self"]' "$infra/server/landing-events/track-allowlist.json" > "$d/usr/share/ottimo/track-allowlist.json" ;;
    none) printf 'placeholder\n' > "$d/usr/share/ottimo/README" ;;
  esac
  printf 'FROM %s\nCOPY srv /srv\nCOPY usr /usr\n' "$base" > "$d/Dockerfile"
  docker build -q -t "$repo:$1" "$d" >/dev/null
  built+=("$repo:$1")
}
cf() { # variant: repo | noroute | otherre | none | twolog | noimport
  local f="$home/infra/caddy/Caddyfile.landing"
  rm -f "$f"
  case "$1" in
    repo) cp "$caddy_src" "$f" ;;
    noroute) grep -vE '^[[:space:]]*path_regexp \^/e/1/' "$caddy_src" > "$f" ;;
    otherre) sed 's#|self)/(m|d)\$#)/(m|d)$#' "$caddy_src" > "$f" ;;
    none) ;;
    twolog) awk '{ print } /^[[:space:]]*log_name events[[:space:]]*$/ { print }' "$caddy_src" > "$f" ;;
    noimport) grep -vF 'import landing_events_{$LANDING_EVENTS:off}' "$caddy_src" > "$f" ;;
  esac
}

pass=0 fail=0
ok() { echo "PASS  $*"; pass=$((pass + 1)); }
ko() { echo "FAIL  $*"; fail=$((fail + 1)); }
dl() { PATH="$home/bin:$PATH" OTTIMO_HOME="$home" OTTIMO_STEP_FILE="$home/step" bash "$script" "$@" 2>&1; }
expect() { # name want-rc grep-text args…
  local name="$1" want="$2" text="$3" out rc; shift 3
  out=$(dl "$@") && rc=0 || rc=$?
  if [ "$rc" -eq "$want" ] && grep -qF -- "$text" <<<"$out"; then ok "$name"; else ko "$name (rc=$rc)"; echo "$out" | tail -5; fi
}

echo "== images ($base)"
img counting 1
img counting-otherlist 1 other
img counting-nolist 1 none
img plain 0
echo plain > "$home/state/landing_tag"; : > "$home/state/deploy-history.log"

echo "== cases"
write_env off
cf repo
expect "1 counting image + repo Caddyfile → passes" 0 "the mounted Caddyfile.landing has the /e/1/ route = allowlist" counting --no-pull --check-only
expect "1b image allowlist ≠ bundle copy → refused (ARC 209-04)" 1 "differs from the server bundle" counting-otherlist --no-pull --check-only
expect "1c counting image without its allowlist → refused (ARC 209-04)" 1 "not its allowlist" counting-nolist --no-pull --check-only
cf noroute
expect "2 counting image, Caddyfile without the /e/ route → refused (FELP-01)" 1 "has no /e/1/ route" counting --no-pull --check-only
cf otherre
expect "3 route regex ≠ allowlist → refused" 1 "differs from the allowlist" counting --no-pull --check-only
cf none
expect "4 Caddyfile missing → refused" 1 "Caddyfile.landing is missing" counting --no-pull --check-only
cf twolog
expect "5 two log_name events → refused (FELP-S3)" 1 "lacks the events switch wiring" counting --no-pull --check-only
cf noimport
expect "6 import by LANDING_EVENTS missing → refused" 1 "lacks the events switch wiring" counting --no-pull --check-only
cf none
expect "7 image without the module, no Caddyfile → passes" 0 "has no counting module" plain --no-pull --check-only
cf noroute; echo counting > "$home/state/landing_previous_tag"
expect "8 --rollback to a counting image without the route → refused" 1 "has no /e/1/ route" --rollback --no-pull --check-only
cf repo; write_env on
expect "9 LANDING_EVENTS=on + --rollback → refused (R5-05)" 1 "run landing-events.sh off first" --rollback --no-pull --check-only
write_env yes
expect "10 LANDING_EVENTS=yes → refused" 1 "only on or off" counting --no-pull --check-only

echo "== $pass passed, $fail failed"
[ "$fail" -eq 0 ]
