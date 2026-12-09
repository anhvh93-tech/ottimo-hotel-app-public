#!/usr/bin/env bash
# CI guard for infra/caddy/Caddyfile.landing – the public form proxy of US-155 (SEC s1-SEC-on-us155 condition 2,
# FB-R3-SEC-US155-02) and the LP-v2 price estimate + languages (ARC lp-v2-design 2.6/3.2, SEC SR-PE-10, SR-LC-06,
# ARC FB-R4-ARC-OPS-LPV2-01). Stock caddy image, Caddy's internal CA on *.localhost, a stub "api" (Caddy answering
# with what it received) on a private Docker network. Checks, with LANDING_PUBLIC_API=on:
#   - GET  /v1/public/properties/<slug>/form-token       → proxied (stub answers), X-Forwarded-For set by Caddy
#   - POST /v1/public/properties/<slug>/booking-requests → proxied
#   - GET  /v1/public/properties/<slug>/price-estimate?… → proxied with its query; a client X-Forwarded-For is
#     replaced by the address Caddy saw (the api trusts only this container – TRUST_PROXY); query of 256 bytes ok,
#     257 bytes → 404; raw UTF-8 in the query (≤ 256 characters, > 256 bytes) → 404, the same text %-encoded is
#     proxied; POST/HEAD, a sub-path, upper-case slug → 404 – none of these reach the api
#   - GET  /v1/public/properties/<slug>/monthly-rates    → proxied (FB-INV-010 Dot 1), X-Forwarded-For set by Caddy, a
#     client X-Forwarded-For replaced; any query (even a bare "?x"), POST/HEAD/OPTIONS, a sub-path, upper-case or
#     1-char slug, /monthly-rate, /monthly-rates/ → 404 – none of these reach the api
#   - POST with Content-Length > 16 KB                   → 413, nothing reaches the api
#   - POST chunked 64 KB (no Content-Length)             → 413, nothing reaches the api
#   - any other /v1/* (other operation, wrong method, bad slug, /v1/me, /v1/public/…/availability) → 404
#   - languages: /ru/, /ko/ served (no /ru block any more); 404 page of the path's language (/vi/x, /ko/x, /ru/x),
#     English 404 when the build has no 404 page for it (/zh/x here) or for an unknown prefix (/ja/x)
#   - Authorization never reaches the api (SEC FB-R4-SEC-OPS-054-01, V5-67), with both access snippets of
#     /run/secrets/landing_access: production (no restriction) – a client Basic or Bearer header on each of the four
#     operations arrives empty at the stub; staging (basic auth with a throw-away password made by this run + X-Robots-Tag)
#     – the right password passes on all four operations and the api still sees no Authorization; no or a wrong
#     password → 401 with X-Robots-Tag noindex, nothing reaches the api
# and with LANDING_PUBLIC_API unset (the default): form-token, price-estimate and monthly-rates → 404.
# FB-INV-014 counting /e/1/… (DATA spec A–B; SEC SEC-on-web-analytics.md 3a + cards 01/02/05–08, SEC-on-fb-inv-014-spec.md
# 5 rows 1, 2, 5–9, card R5-06), the "on" container with LANDING_EVENTS=on, the "off" one without it:
#   - FE-LP's track-regex.mjs --check accepts the Caddyfile; FE-LP's JSON = the infra copy; regex.jq(infra copy) =
#     node output = path_regexp, character by character
#   - valid POST (with/without same-origin Origin / Sec-Fetch-Site) → 204, no body, no-store, security headers, no
#     Set-Cookie; Sec-GPC: 1 → 204 not logged; query, bare "?", %2F, %70, dot segment, trailing slash, upper case, other
#     version, value or pair outside the list, cross-site, foreign Origin, GET/HEAD/PUT/OPTIONS, a body, chunked → 404,
#     logged nowhere
#   - routing of the loggers: valid signals only in the events file (0600), never on stdout; pages stay on stdout as
#     http.log.access.main with IP /24; events lines carry only the allowed keys, ts to the hour UTC, no query;
#     aggregate.jq counts the real lines; off (default): /e/* 204, nothing logged, no events file; LANDING_EVENTS=yes
#     does not adapt
#   - no redirect in the events file (BUG-R5-020): HTTP→HTTPS 308 of the main host (with and without port in Host, with a
#     query, the 08/12 production case "GET / HTTP/1.1, Host = LANDING_HOST, no query"), the www redirects (308 + 301) and
#     the site's own 301 (/en, /en/…, /book/, /vi/book/) – the events file gets no new line after each; the 308 of the main
#     host stays on stdout as http.log.access.main with IP /24
# Needs Docker + curl. Exit 0 = ok, 1 = a rule is broken. CHECK_LANDING_CADDYFILE runs the checks on another file
# (only to show that a check goes red on an older Caddyfile).
set -Eeuo pipefail

here=$(cd "$(dirname "$0")" && pwd)
caddyfile="${CHECK_LANDING_CADDYFILE:-$here/../caddy/Caddyfile.landing}"
CADDY_IMAGE=caddy:2-alpine@sha256:d8542f48d34a9cf4e4c11a478865229840e87e4c96ea3f439101f31a5d35f75f
port="${CHECK_LANDING_PORT:-28643}"
port_off="${CHECK_LANDING_PORT_OFF:-28644}"
port_stg="${CHECK_LANDING_PORT_STG:-28645}"
port_roll="${CHECK_LANDING_PORT_ROLL:-28646}"
port_http="${CHECK_LANDING_PORT_HTTP:-28647}"
net="ottimo-landing-check-$$"
work=$(mktemp -d "${TMPDIR:-/tmp}/landing-check.XXXXXX")
fails=0
ok() { echo "ok   $*"; }
bad() { echo "FAIL $*"; fails=$((fails + 1)); }
cleanup() {
  docker rm -f "$net-api" "$net-on" "$net-off" "$net-stg" "$net-roll" >/dev/null 2>&1 || true
  docker network rm "$net" >/dev/null 2>&1 || true
  rm -rf "$work"
}
[ -n "${KEEP:-}" ] || trap cleanup EXIT

mkdir -p "$work/site"
printf '<!doctype html><title>landing</title>\n' > "$work/site/index.html"
printf '<!doctype html><title>404</title>\n' > "$work/site/404.html"
# LP-v2 languages: vi, ko, ru with their own 404 page; zh without one (an older build) → English 404.
for l in vi ko zh ru; do mkdir -p "$work/site/$l"; printf '<!doctype html><title>home %s</title>\n' "$l" > "$work/site/$l/index.html"; done
for l in vi ko ru; do mkdir -p "$work/site/$l/404"; printf '<!doctype html><title>404 %s</title>\n' "$l" > "$work/site/$l/404/index.html"; done
printf '# production: no access restriction\n' > "$work/access"
# Staging snippet, same shape as init-secrets.sh writes it: a password made for this run only (never stored), its
# bcrypt hash from the same Caddy image.
stg_pw="check-$(od -An -N12 -tx1 /dev/urandom | tr -d ' \n')"
stg_hash=$(docker run --rm "$CADDY_IMAGE" caddy hash-password --plaintext "$stg_pw")
printf '# staging preview: basic auth (user ottimo) + noindex\nbasic_auth {\n\tottimo %s\n}\nheader X-Robots-Tag "noindex, nofollow"\n' \
  "$stg_hash" > "$work/access-stg"
# Stub api: tells what arrived – method, path, forwarded client, body length actually received.
cat > "$work/api.caddy" <<'EOF'
{
	admin off
}
:3000 {
	respond "api {method} {path} xff={header.X-Forwarded-For} cl={header.Content-Length} q={query} auth={header.Authorization}" 200
	log {
		output stdout
		format json
	}
}
EOF
chmod -R a+rX "$work"
docker network create "$net" >/dev/null
docker run -d --name "$net-api" --network "$net" --network-alias api -v "$work/api.caddy:/etc/caddy/Caddyfile:ro" "$CADDY_IMAGE" >/dev/null
run_landing() { # name host-port api-switch [access-snippet]   (LE=on|off → LANDING_EVENTS; unset = not passed; HP = host port for :80)
  docker run -d --name "$1" --network "$net" -e LANDING_HOST=landing.localhost -e LANDING_WWW_HOST=www.landing.localhost \
    -e ACME_EMAIL=ops@example.invalid -e LANDING_PUBLIC_API="$3" ${LE:+-e LANDING_EVENTS="$LE"} \
    -v "$caddyfile:/etc/caddy/Caddyfile:ro" -v "$work/site:/srv/landing:ro" -v "${4:-$work/access}:/run/secrets/landing_access:ro" \
    -p "127.0.0.1:$2:443" ${HP:+-p "127.0.0.1:$HP:80"} "$CADDY_IMAGE" >/dev/null
}
LE=on HP="$port_http" run_landing "$net-on" "$port" on
run_landing "$net-off" "$port_off" ''
run_landing "$net-stg" "$port_stg" on "$work/access-stg"
sleep 4

req() { # port method path [curl args…] → "<code> <body>"
  local p="$1" m="$2" path="$3"; shift 3
  curl --silent --insecure --max-time 15 --retry 5 --retry-delay 1 --retry-all-errors \
    --resolve "landing.localhost:$p:127.0.0.1" -X "$m" -o "$work/body" -w '%{http_code}' "$@" "https://landing.localhost:$p$path" \
    || true
  printf ' '; head -c 200 "$work/body" 2>/dev/null || true
}
api_hits() { docker logs "$net-api" 2>/dev/null | grep -c '"uri":"/v1/public/properties/dlt/booking-requests"' || true; }
price_hits() { docker logs "$net-api" 2>/dev/null | grep -c '"uri":"/v1/public/properties/[^"]*price-estimate' || true; }
monthly_hits() { docker logs "$net-api" 2>/dev/null | grep -c '"uri":"/v1/public/properties/[^"]*monthly-rate' || true; }

out=$(req "$port" GET /v1/public/properties/dlt/form-token)
case "$out" in "200 api GET /v1/public/properties/dlt/form-token xff="[0-9]*) ok "form-token proxied, X-Forwarded-For set ($out)" ;;
  *) bad "form-token: $out" ;; esac
out=$(req "$port" POST /v1/public/properties/dlt/booking-requests -H 'Content-Type: application/json' --data '{"a":1}')
case "$out" in "200 api POST /v1/public/properties/dlt/booking-requests"*) ok "booking-requests proxied" ;; *) bad "booking-requests: $out" ;; esac

before=$(api_hits)
head -c 20000 /dev/zero | tr '\0' 'a' > "$work/20k"
out=$(req "$port" POST /v1/public/properties/dlt/booking-requests -H 'Content-Type: application/json' --data-binary "@$work/20k")
[ "${out%% *}" = 413 ] && ok "declared 20 KB body → 413" || bad "declared 20 KB body → $out"
head -c 65536 /dev/zero | tr '\0' 'a' > "$work/64k"
out=$(req "$port" POST /v1/public/properties/dlt/booking-requests -H 'Content-Type: application/json' \
  -H 'Transfer-Encoding: chunked' --data-binary "@$work/64k")
[ "${out%% *}" = 413 ] && ok "chunked 64 KB body → 413" || bad "chunked 64 KB body → $out"
sleep 1
after=$(api_hits)
[ "$before" = "$after" ] && ok "oversized bodies never reached the api" || bad "an oversized body reached the api ($before → $after)"

# ── LP-v2 price estimate (ARC lp-v2-design 2.6, SEC SR-PE-10) ──
pq='roomType=studio&stayType=short&arrival=2026-12-01&departure=2026-12-03&adults=2&children=0&infants=0'
out=$(req "$port" GET "/v1/public/properties/dlt/price-estimate?$pq")
case "$out" in "200 api GET /v1/public/properties/dlt/price-estimate xff="[0-9]*" q=$pq"*) ok "price-estimate proxied with its query, X-Forwarded-For set" ;;
  *) bad "price-estimate: $out" ;; esac
# A guest-supplied X-Forwarded-For never reaches the api as the client address (the api keys its limits on it).
out=$(req "$port" GET "/v1/public/properties/dlt/price-estimate?$pq" -H 'X-Forwarded-For: 203.0.113.66')
case "$out" in "200 api GET /v1/public/properties/dlt/price-estimate xff="*203.0.113.66*) bad "client X-Forwarded-For passed on: $out" ;;
  "200 api GET /v1/public/properties/dlt/price-estimate xff="[0-9]*) ok "client X-Forwarded-For replaced by the address Caddy saw" ;;
  *) bad "price-estimate with X-Forwarded-For: $out" ;; esac
q256="x=$(head -c 254 /dev/zero | tr '\0' 'a')"; q257="x=$(head -c 255 /dev/zero | tr '\0' 'a')"
out=$(req "$port" GET "/v1/public/properties/dlt/price-estimate?$q256")
[ "${out%% *}" = 200 ] && ok "price-estimate query of 256 bytes → proxied" || bad "query 256 bytes → ${out:0:80}"
# Printable ASCII only (SEC FB-R4-SEC-OPS-LPV2-03): 100 × "ệ" raw = 102 characters but 302 bytes → 404; the same
# text %-encoded (what a browser sends) is plain ASCII and goes through when ≤ 256 bytes.
qutf="x=$(printf 'ệ%.0s' $(seq 1 100))"; qpct="x=$(printf '%%E1%%BB%%87%.0s' $(seq 1 20))"
out=$(req "$port" GET "/v1/public/properties/dlt/price-estimate?$qpct")
[ "${out%% *}" = 200 ] && ok "price-estimate %-encoded UTF-8 query (182 bytes) → proxied" || bad "%-encoded query → ${out:0:80}"
before=$(price_hits)
for c in "GET /v1/public/properties/dlt/price-estimate?$q257" "GET /v1/public/properties/dlt/price-estimate?$qutf" \
  "GET /v1/public/properties/dlt/price-estimate?x=%E1%BB%87&y=ệ" "POST /v1/public/properties/dlt/price-estimate" \
  "HEAD /v1/public/properties/dlt/price-estimate" "GET /v1/public/properties/dlt/price-estimate/x" \
  "GET /v1/public/properties/DLT/price-estimate" "GET /v1/public/properties/dlt/price-estimates" \
  "GET /v1/public/properties/d/price-estimate"; do
  if [ "${c%% *}" = HEAD ]; then  # a real HEAD request (curl -X HEAD would wait for a body)
    out=$(curl --silent --insecure --max-time 15 --resolve "landing.localhost:$port:127.0.0.1" --head -o /dev/null \
      -w '%{http_code}' "https://landing.localhost:$port${c#* }" || true)
  else out=$(req "$port" "${c%% *}" "${c#* }"); fi
  [ "${out%% *}" = 404 ] && ok "404: ${c:0:72}" || bad "${c:0:72} → ${out:0:80}"
done
sleep 1
[ "$(price_hits)" = "$before" ] && ok "refused price-estimate requests never reached the api" || bad "a refused price-estimate request reached the api"

# ── FB-INV-010 Dot 1 monthly rates (OpenAPI 0.3.13 add-on 2): GET, exact path, no query ──
out=$(req "$port" GET /v1/public/properties/dlt/monthly-rates)
case "$out" in "200 api GET /v1/public/properties/dlt/monthly-rates xff="[0-9]*" q= "*) ok "monthly-rates proxied, X-Forwarded-For set" ;;
  *) bad "monthly-rates: $out" ;; esac
out=$(req "$port" GET /v1/public/properties/dlt/monthly-rates -H 'X-Forwarded-For: 203.0.113.66')
case "$out" in "200 api GET /v1/public/properties/dlt/monthly-rates xff="*203.0.113.66*) bad "monthly-rates: client X-Forwarded-For passed on: $out" ;;
  "200 api GET /v1/public/properties/dlt/monthly-rates xff="[0-9]*) ok "monthly-rates: client X-Forwarded-For replaced by the address Caddy saw" ;;
  *) bad "monthly-rates with X-Forwarded-For: $out" ;; esac
before=$(monthly_hits)
for c in "GET /v1/public/properties/dlt/monthly-rates?x" "GET /v1/public/properties/dlt/monthly-rates?roomType=studio" \
  "POST /v1/public/properties/dlt/monthly-rates" "OPTIONS /v1/public/properties/dlt/monthly-rates" \
  "HEAD /v1/public/properties/dlt/monthly-rates" "GET /v1/public/properties/dlt/monthly-rates/x" \
  "GET /v1/public/properties/dlt/monthly-rates/" "GET /v1/public/properties/DLT/monthly-rates" \
  "GET /v1/public/properties/d/monthly-rates" "GET /v1/public/properties/dlt/monthly-rate"; do
  if [ "${c%% *}" = HEAD ]; then
    out=$(curl --silent --insecure --max-time 15 --resolve "landing.localhost:$port:127.0.0.1" --head -o /dev/null \
      -w '%{http_code}' "https://landing.localhost:$port${c#* }" || true)
  else out=$(req "$port" "${c%% *}" "${c#* }"); fi
  [ "${out%% *}" = 404 ] && ok "404: ${c:0:72}" || bad "${c:0:72} → ${out:0:80}"
done
sleep 1
[ "$(monthly_hits)" = "$before" ] && ok "refused monthly-rates requests never reached the api" || bad "a refused monthly-rates request reached the api"

# ── LP-v2 languages: /ru/ open, 404 page by language (ARC lp-v2-design 3.2, SR-LC-06) ──
for c in "/ru/ home ru" "/ko/ home ko" "/zh/ home zh" "/vi/x 404 vi" "/ko/x 404 ko" "/ru/x/y 404 ru" "/ru home ru" \
  "/zh/x 404</title>" "/ja/x 404</title>" "/x 404</title>"; do
  path=${c%% *} want=${c#* }
  out=$(req "$port" GET "$path")
  case "$want" in home*) code=200 ;; *) code=404 ;; esac
  case "$out" in "$code <!doctype html><title>$want"*) ok "$path → $code ${want%</title>} " ;; *) bad "$path → ${out:0:80} (expected $code $want)" ;; esac
done

for c in "POST /v1/public/properties/dlt/form-token" "GET /v1/public/properties/dlt/booking-requests" \
  "GET /v1/public/properties/dlt/availability" "POST /v1/public/properties/dlt/offers" "GET /v1/public/properties/DLT/form-token" \
  "GET /v1/public/properties/d/form-token" "GET /v1/me" "POST /v1/auth/login" "GET /v1/public/properties/dlt/form-token/x" \
  "GET /health"; do
  out=$(req "$port" ${c%% *} "${c#* }")
  [ "${out%% *}" = 404 ] && ok "404: $c" || bad "$c → $out"
done

# ── Authorization stays at Caddy (SEC FB-R4-SEC-OPS-054-01, V5-67), both access snippets ──
# The stub answers "… auth=<Authorization it received>", last in its body, so an empty header ends the body with "auth=".
ops3=("GET /v1/public/properties/dlt/form-token" "POST /v1/public/properties/dlt/booking-requests"
  "GET /v1/public/properties/dlt/price-estimate?$pq" "GET /v1/public/properties/dlt/monthly-rates")
proxied_without_auth() { # label → ok when the last request got 200 from the stub and the stub saw no Authorization
  local code="$1" label="$2" body
  body=$(cat "$work/body" 2>/dev/null || true)
  case "$body" in *auth=?*) bad "$label: Authorization reached the api" ;;
    "api "*" auth=") [ "$code" = 200 ] && ok "$label: proxied, api saw no Authorization" || bad "$label → $code" ;;
    *) bad "$label → $code ${body:0:80}" ;; esac
}
for c in "${ops3[@]}"; do
  m=${c%% *} path=${c#* }
  extra=(); [ "$m" = POST ] && extra=(-H 'Content-Type: application/json' --data '{"a":1}')
  for h in 'Basic b3R0aW1vOmNsaWVudC1zZW50' 'Bearer client-sent-token'; do
    out=$(req "$port" "$m" "$path" -H "Authorization: $h" ${extra[@]+"${extra[@]}"})
    proxied_without_auth "${out%% *}" "production snippet, client ${h%% *} header, $m ${path%%\?*}"
  done
  out=$(req "$port_stg" "$m" "$path" -u "ottimo:$stg_pw" ${extra[@]+"${extra[@]}"})
  proxied_without_auth "${out%% *}" "staging snippet, right preview password, $m ${path%%\?*}"
done
before_auth=$(docker logs "$net-api" 2>/dev/null | grep -c '"uri":"/v1/' || true)
for c in "${ops3[@]}"; do
  m=${c%% *} path=${c#* }
  extra=(); [ "$m" = POST ] && extra=(-H 'Content-Type: application/json' --data '{"a":1}')
  for who in none wrong; do
    creds=(); [ "$who" = wrong ] && creds=(-u "ottimo:not-$stg_pw")
    out=$(req "$port_stg" "$m" "$path" -D "$work/hdr" ${creds[@]+"${creds[@]}"} ${extra[@]+"${extra[@]}"})
    if [ "${out%% *}" = 401 ] && grep -qi '^x-robots-tag:.*noindex' "$work/hdr"; then
      ok "staging snippet, $who password, $m ${path%%\?*} → 401 with X-Robots-Tag noindex"
    else bad "staging snippet, $who password, $m ${path%%\?*} → ${out:0:80}"; fi
  done
done
sleep 1
[ "$(docker logs "$net-api" 2>/dev/null | grep -c '"uri":"/v1/' || true)" = "$before_auth" ] \
  && ok "staging requests without the preview password never reached the api" || bad "a 401 staging request reached the api"

out=$(req "$port_off" GET /v1/public/properties/dlt/form-token)
[ "${out%% *}" = 404 ] && ok "LANDING_PUBLIC_API unset → form-token 404 (proxy off by default)" || bad "proxy off: $out"
out=$(req "$port_off" GET "/v1/public/properties/dlt/price-estimate?$pq")
[ "${out%% *}" = 404 ] && ok "LANDING_PUBLIC_API unset → price-estimate 404" || bad "proxy off, price-estimate: $out"
out=$(req "$port_off" GET /v1/public/properties/dlt/monthly-rates)
[ "${out%% *}" = 404 ] && ok "LANDING_PUBLIC_API unset → monthly-rates 404" || bad "proxy off, monthly-rates: $out"

# ── FB-INV-014 anonymous counting /e/1/… (DATA spec A1–A5, B1; SEC SEC-on-web-analytics.md 3a + cards 01, 02, 05–08;
#    SEC-on-fb-inv-014-spec.md 5 rows 1, 2, 5–9 + card R5-06). "$net-on" runs LANDING_EVENTS=on, "$net-off" without
#    the variable (default off). ──
le_dir="$here/../server/landing-events"
# 1. one allowlist, one regex (SEC FB-R3-SEC-DATA-04 (e), A2). FE-LP's apps/landing-web/src/lib/track-allowlist.json is
#    THE source; its generator scripts/track-regex.mjs --check must accept the Caddyfile (DATA spec E2 task 3). The
#    server keeps a byte-identical copy (infra/server/landing-events/) because only infra/ is shipped there, and
#    regex.jq (the jq twin of the generator, used without node) must print the same text from that copy.
fe_json="$here/../../apps/landing-web/src/lib/track-allowlist.json"
fe_gen="$here/../../apps/landing-web/scripts/track-regex.mjs"
cmp -s "$fe_json" "$le_dir/track-allowlist.json" && ok "FE-LP track-allowlist.json = infra copy (landing-events/track-allowlist.json)" \
  || bad "FE-LP track-allowlist.json differs from (or lacks) infra/server/landing-events/track-allowlist.json – change both in one PR"
fe_re=""
if command -v node >/dev/null; then
  node "$fe_gen" --check "$caddyfile" >/dev/null 2>&1 && ok "track-regex.mjs --check Caddyfile.landing" \
    || bad "track-regex.mjs --check Caddyfile.landing failed: paste the output of node apps/landing-web/scripts/track-regex.mjs"
  fe_re=$(node "$fe_gen" 2>/dev/null | tr -d '\r')
else bad "node missing: cannot run apps/landing-web/scripts/track-regex.mjs"; fi
want_re=$(jq -r -f "$le_dir/regex.jq" "$le_dir/track-allowlist.json")
have_re=$(sed -n 's/^[[:space:]]*path_regexp \(\^\/e\/.*\)$/\1/p' "$caddyfile")
[ -n "$want_re" ] && [ "$have_re" = "$want_re" ] && [ "$fe_re" = "$want_re" ] \
  && ok "regex.jq(infra copy) = track-regex.mjs = path_regexp of the Caddyfile" \
  || bad "regex.jq(infra copy), track-regex.mjs and the Caddyfile path_regexp are not the same text"
# ARC FB-R5-ARC-OPS-209-05 (a): the two generators on every branch of the rule, not only on today's JSON – no q run, a q
# run in the middle, q13 (no compression), a short run, and inputs both must refuse (*.err.json).
fx_bad=""
for f in "$here/fixtures/track-allowlist/"*.json; do
  j=$(jq -r -f "$le_dir/regex.jq" "$f" 2>/dev/null) && jr=0 || jr=1
  if command -v node >/dev/null; then
    n=$(node --input-type=module -e 'const [m, f] = process.argv.slice(1); const { trackRegex, loadAllowlist } = await import(m);
console.log(trackRegex(loadAllowlist(f)));' "$fe_gen" "$f" 2>/dev/null) && nr=0 || nr=1
  else n="" nr=9; fi
  case "$f" in *.err.json) want_rc=1 ;; *) want_rc=0 ;; esac
  { [ "$jr" = "$want_rc" ] && [ "$nr" = "$want_rc" ] && { [ "$want_rc" = 1 ] || { [ -n "$j" ] && [ "$j" = "$n" ]; }; }; } || fx_bad+=" $(basename "$f")"
done
[ -z "$fx_bad" ] && ok "regex.jq = track-regex.mjs on every fixture of infra/ci/fixtures/track-allowlist (same text, same refusals)" \
  || bad "regex.jq and track-regex.mjs differ on:$fx_bad"

ev() { # port path [curl args…] → "<code> <body>"
  local p="$1" path="$2"; shift 2
  curl --silent --insecure --max-time 15 --retry 3 --retry-delay 1 --retry-all-errors --path-as-is \
    --resolve "landing.localhost:$p:127.0.0.1" -o "$work/body" -D "$work/hdr" -w '%{http_code}' "$@" "https://landing.localhost:$p$path" \
    || true
  printf ' '; head -c 100 "$work/body" 2>/dev/null || true
}
events_file() { docker exec "$1" sh -c 'cat /data/events/events.log 2>/dev/null' || true; }
stdout_of() { docker logs "$1" 2>&1 || true; }
good=/e/1/pv/home/en/direct/d
# 2. valid signals → 204, empty body, no-store, every security header, no Set-Cookie (FB-R3-SEC-DATA-08)
for c in "$good|" "/e/1/sec/rooms/ru/google/m|Origin: https://landing.localhost" "/e/1/faq/q12/ko/qr/m|Sec-Fetch-Site: same-origin" \
  "/e/1/room/signature-two-bedrooms/zh/self/d|Content-Length: 0"; do
  path=${c%%|*} h=${c#*|}
  out=$(ev "$port" "$path" -X POST ${h:+-H "$h"})
  if [ "$out" = "204 " ] && grep -qi '^cache-control: no-store' "$work/hdr" && ! grep -qi '^set-cookie' "$work/hdr" \
    && grep -qi '^strict-transport-security: max-age=31536000; includeSubDomains' "$work/hdr" \
    && grep -qi "^content-security-policy: default-src 'self'" "$work/hdr" && grep -qi '^x-content-type-options: nosniff' "$work/hdr" \
    && grep -qi '^x-frame-options: DENY' "$work/hdr" && grep -qi '^referrer-policy: strict-origin-when-cross-origin' "$work/hdr"; then
    ok "valid signal ${path}${h:+ ($h)} → 204, no body, no-store, security headers, no Set-Cookie"
  else bad "valid signal $path ${h:+($h) }→ ${out:0:60} $(tr -d '\r' < "$work/hdr" | tr '\n' ' ' | head -c 200)"; fi
done
out=$(ev "$port" /e/1/call/book/vi/zalo/m -X POST --http1.1 -H "Content-Length: 0")
[ "$out" = "204 " ] && ok "valid signal over HTTP/1.1 (Content-Length: 0) → 204" || bad "HTTP/1.1 valid signal → ${out:0:60}"
# 3. Sec-GPC: 1 → 204, never logged
out=$(ev "$port" /e/1/zalo/sticky/vi/facebook/m -X POST -H 'Sec-GPC: 1')
[ "$out" = "204 " ] && grep -qi '^cache-control: no-store' "$work/hdr" && ok "Sec-GPC: 1 → 204" || bad "Sec-GPC → $out"
# 4. everything else under /e/ → 404, never logged (SEC FB-R3-SEC-DATA-05, FB-R5-SEC-DATA-06)
refused=("$good?name=0912345678|" "$good?|" "/e/1/pv%2Fhome/en/direct/d|" "/e/1/%70v/home/en/direct/d|" "/e/1/pv/home/en/direct/x/../d|"
  "/e/1/pv/home/en/direct/d/|" "/E/1/pv/home/en/direct/d|" "/e/2/pv/home/en/direct/d|" "/e/1/pv/home/en/direct|"
  "/e/1/pv/0912345678/en/direct/d|" "/e/1/pv/home/ja/direct/d|" "/e/1/pv/home/en/l.facebook.com/d|" "/e/1/pv/home/en/direct/t|"
  "/e/1/pv/na/en/direct/d|" "/e/1/PV/home/en/direct/d|" "$good|Sec-Fetch-Site: cross-site" "$good|Sec-Fetch-Site: same-site"
  "$good|Origin: https://evil.example" "$good|Origin: null" "$good|Origin: http://landing.localhost")
for c in "${refused[@]}"; do
  path=${c%%|*} h=${c#*|}
  out=$(ev "$port" "$path" -X POST ${h:+-H "$h"})
  [ "${out%% *}" = 404 ] && grep -qi '^cache-control: no-store' "$work/hdr" && ok "404: POST $path${h:+ ($h)}" || bad "POST $path ${h:+($h) }→ ${out:0:60}"
done
for m in GET HEAD PUT OPTIONS; do
  if [ "$m" = HEAD ]; then out=$(curl --silent --insecure --max-time 15 --resolve "landing.localhost:$port:127.0.0.1" --head -o /dev/null \
      -w '%{http_code}' "https://landing.localhost:$port$good" || true)
  else out=$(ev "$port" "$good" -X "$m"); fi
  [ "${out%% *}" = 404 ] && ok "404: $m $good" || bad "$m $good → ${out:0:60}"
done
out=$(ev "$port" "$good" -X POST --data 'x=1')
[ "${out%% *}" = 404 ] && ok "404: POST with a body" || bad "POST with a body → ${out:0:60}"
out=$(ev "$port" "$good" -X POST --http1.1 -H 'Transfer-Encoding: chunked' --data-binary 'x')
[ "${out%% *}" = 404 ] && ok "404: POST chunked (HTTP/1.1)" || bad "POST chunked → ${out:0:60}"
out=$(ev "$port" "$good" -X POST --http1.1)   # HTTP/1.1 without Content-Length (browsers send 0)
[ "${out%% *}" = 404 ] && ok "404: POST over HTTP/1.1 without Content-Length" || bad "HTTP/1.1 without Content-Length → ${out:0:60}"
sleep 1
# 5. where the lines went (SEC FB-R3-SEC-DATA-01 (a)–(c), -02)
ef=$(events_file "$net-on"); so=$(stdout_of "$net-on")
[ "$(grep -c '"uri":"/e/' <<<"$ef" || true)" = 5 ] && ok "events file: exactly the 5 valid signals (GPC and refused ones absent)" \
  || bad "events file has $(grep -c '"uri":"/e/' <<<"$ef" || true) /e/ lines (expected 5)"
grep -q '"uri":"/e/' <<<"$so" && bad "a /e/ request reached stdout (log main)" || ok "no /e/ request on stdout (valid ones go to the file only, refused ones nowhere)"
grep -q 'zalo/sticky' <<<"$ef$so" && bad "the Sec-GPC signal was logged" || ok "Sec-GPC signal logged nowhere"
out=$(ev "$port" / ); out=$(ev "$port" /missing-page); sleep 1
so=$(stdout_of "$net-on")
grep '"uri":"/"' <<<"$so" | grep -q '"logger":"http.log.access.main"' && grep -q '"uri":"/missing-page"' <<<"$so" \
  && ok "GET / and a 404 page stay on stdout, logger http.log.access.main" || bad "page requests not on stdout as main"
grep '"uri":"/"' <<<"$so" | grep -q '"remote_ip":"[0-9.]*\.0"' && ok "stdout still masks the client address to /24" || bad "stdout: IP /24 mask missing"
grep -q '"uri":"/' <<<"$(events_file "$net-on" | grep -v '"uri":"/e/')" && bad "a page request reached the events file" \
  || ok "no page request in the events file"
# 5b. BUG-R5-020: no redirect ever reaches the events file. On 08/12 production wrote 8 lines "GET / → 308, HTTP/1.1,
#     host = LANDING_HOST, no query" there: Caddy's automatic HTTP→HTTPS redirect on :80 skips `log_name main`, and
#     loggers are keyed by host name, so it went to both loggers of the host. Each case: the events file has no new line.
ev_lines() { events_file "$net-on" | grep -c . || true; }
redir_case() { # label want-code want-location curl-args…
  local label="$1" code="$2" loc="$3" before out; shift 3
  before=$(ev_lines)
  out=$(curl --silent --insecure --max-time 15 --retry 3 --retry-delay 1 --retry-all-errors --path-as-is \
    --resolve "landing.localhost:$port_http:127.0.0.1" --resolve "www.landing.localhost:$port_http:127.0.0.1" \
    --resolve "landing.localhost:$port:127.0.0.1" --resolve "www.landing.localhost:$port:127.0.0.1" \
    -o /dev/null -w '%{http_code} %{redirect_url}' "$@" || true)
  sleep 0.5
  if [ "$out" = "$code $loc" ] && [ "$(ev_lines)" = "$before" ]; then ok "redirect not in the events file: $label → $code"
  else bad "redirect $label → $out (expected $code $loc), events lines $before → $(ev_lines)"; fi
}
redir_case "08/12 case: GET / HTTP/1.1, Host landing.localhost, no query" 308 https://landing.localhost/ \
  --http1.1 -H 'Host: landing.localhost' "http://127.0.0.1:$port_http/"
redir_case "GET http://landing.localhost:<port>/" 308 https://landing.localhost/ "http://landing.localhost:$port_http/"
redir_case "GET http://…/rooms?utm_source=x" 308 'https://landing.localhost/rooms?utm_source=x' "http://landing.localhost:$port_http/rooms?utm_source=x"
redir_case "POST http://…$good (a signal sent over HTTP)" 308 "https://landing.localhost$good" -X POST -H 'Content-Length: 0' "http://landing.localhost:$port_http$good"
redir_case "GET http://www.…/" 308 https://www.landing.localhost/ "http://www.landing.localhost:$port_http/"
redir_case "GET https://www.…/rooms" 301 https://landing.localhost/rooms "https://www.landing.localhost:$port/rooms"
redir_case "redir /en" 301 "https://landing.localhost:$port/" "https://landing.localhost:$port/en"
redir_case "redir /en/rooms" 301 "https://landing.localhost:$port/rooms" "https://landing.localhost:$port/en/rooms"
redir_case "redir /book/" 301 "https://landing.localhost:$port/#book" "https://landing.localhost:$port/book/"
redir_case "redir /vi/book/" 301 "https://landing.localhost:$port/vi/#book" "https://landing.localhost:$port/vi/book/"
so=$(stdout_of "$net-on")
jq -e -s 'any(.[]; .logger == "http.log.access.main" and .status == 308 and .request.host == "landing.localhost"
    and .request.uri == "/" and (.request.remote_ip | test("^[0-9.]+\\.0$")))' <<<"$(grep '^{' <<<"$so")" >/dev/null 2>&1 \
  && ok "the HTTP→HTTPS 308 stays on stdout as http.log.access.main, IP /24" || bad "the HTTP→HTTPS 308 is not on stdout as main with IP /24"
grep '"uri":"/rooms' <<<"$so" | grep -q 'utm_source' && bad "a redirect's query reached stdout" || ok "redirect lines on stdout carry no query"
ef=$(events_file "$net-on")
# keys, time, query (SEC FB-R3-SEC-DATA-02; DATA B1 step 2)
keys_ok=1
while IFS= read -r l; do
  [ -n "$l" ] || continue
  jq -e '(keys - ["level","ts","logger","msg","request","bytes_read","size","status"]) == []
    and ((.request | keys) - ["proto","method","host","uri"]) == [] and (.ts | test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}Z$"))
    and (.request.uri | contains("?") | not) and .logger == "http.log.access.events" and .status == 204' <<<"$l" >/dev/null || keys_ok=0
done <<<"$ef"
[ "$keys_ok" = 1 ] && ok "events lines: allowed keys only (no IP, port, headers, TLS, duration), ts to the hour UTC, no query" \
  || bad "an events line has a forbidden key, a finer time or a query"
grep -Eq 'remote_ip|client_ip|remote_port|headers|"tls"|duration|user_id|Mozilla|curl/' <<<"$ef" && bad "events file holds a client detail" \
  || ok "events file holds no client detail"
mode=$(docker exec "$net-on" stat -c '%a' /data/events/events.log 2>/dev/null || echo none)
[ "$mode" = 600 ] && ok "events file mode 0600" || bad "events file mode $mode"
# 6. the daily script counts exactly what Caddy wrote (same regex, same allowlist; DATA B1)
le_day=$(jq -r 'select(.request.uri == "/e/1/pv/home/en/direct/d") | .ts' <<<"$ef" | head -n 1 \
  | jq -Rr 'strptime("%Y-%m-%dT%HZ") | mktime + 25200 | strftime("%Y-%m-%d")')
agg=$( { echo '#FILE events.log'; printf '%s\n' "$ef"; } | jq -R -n --arg day "$le_day" --arg re "$want_re" \
  --slurpfile al "$le_dir/track-allowlist.json" -f "$le_dir/aggregate.jq" )
[ "$(jq -c '[.valid, .bad_line, .invalid_pair, .counts["pv,home,en,direct,d"]]' <<<"$agg")" = '[5,0,0,1]' ] \
  && ok "aggregate.jq on the real Caddy lines: 5 valid, 0 bad_line, 0 invalid_pair" || bad "aggregate.jq on Caddy lines: $(jq -c 'del(.files)' <<<"$agg")"
# 7. LANDING_EVENTS unset (default off): /e/* → 204 no-store, nothing logged, no events file at all (FB-R3-SEC-DATA-07)
for c in "POST $good" "POST /e/1/pv/home/en/direct/x" "GET /e/anything"; do
  out=$(ev "$port_off" "${c#* }" -X "${c%% *}")
  [ "$out" = "204 " ] && grep -qi '^cache-control: no-store' "$work/hdr" && ok "events off: $c → 204 no-store" || bad "events off: $c → ${out:0:60}"
done
sleep 1
docker exec "$net-off" sh -c 'ls /data/events 2>/dev/null | grep -q .' && bad "events off: an events file exists" || ok "events off: no events file created"
grep -q '"uri":"/e/' <<<"$(stdout_of "$net-off")" && bad "events off: /e/ logged on stdout" || ok "events off: /e/ not logged"
# 8. an unknown switch value does not start (deploy-landing.sh / landing-events.sh refuse it before)
if docker run --rm -e LANDING_HOST=landing.localhost -e LANDING_WWW_HOST=www.landing.localhost -e ACME_EMAIL=ops@example.invalid \
  -e LANDING_EVENTS=yes -v "$caddyfile:/etc/caddy/Caddyfile:ro" -v "$work/access:/run/secrets/landing_access:ro" "$CADDY_IMAGE" \
  caddy adapt --config /etc/caddy/Caddyfile >/dev/null 2>&1; then bad "LANDING_EVENTS=yes adapts"; else ok "LANDING_EVENTS=yes refused by Caddy"; fi

# 9. a REAL rotation (SEC FB-R5-SEC-OPS209-02): the same Caddyfile with only roll_size 1MiB, ~6,000 valid signals.
#    The files Caddy rolls must match ROLLED_RE of landing-events-daily.sh (the name it removes after counting) and
#    aggregate.jq must count every signal that got its 204, across the live and the rolled (gz) files. A Caddy digest
#    that names its files differently turns this red. File names are never printed (SEC OPS209-03).
sed 's/^\([[:space:]]*\)roll_size 10MiB$/\1roll_size 1MiB/' "$caddyfile" > "$work/Caddyfile.roll"
if ! grep -q 'roll_size 1MiB' "$work/Caddyfile.roll"; then bad "rotation case: roll_size 10MiB not found in the Caddyfile"
else
  docker run -d --name "$net-roll" --network "$net" -e LANDING_HOST=landing.localhost -e LANDING_WWW_HOST=www.landing.localhost \
    -e ACME_EMAIL=ops@example.invalid -e LANDING_PUBLIC_API=on -e LANDING_EVENTS=on \
    -v "$work/Caddyfile.roll:/etc/caddy/Caddyfile:ro" -v "$work/site:/srv/landing:ro" -v "$work/access:/run/secrets/landing_access:ro" \
    -p "127.0.0.1:$port_roll:443" "$CADDY_IMAGE" >/dev/null
  sleep 4
  : > "$work/roll.cfg"
  for _ in $(seq 1 3000); do
    printf 'url = "https://landing.localhost:%s/e/1/gallery/standard-studio-garden-view/en/instagram/m"\noutput = "/dev/null"\n' "$port_roll"
    printf 'url = "https://landing.localhost:%s/e/1/room/premium-one-bedroom-1/ru/facebook/d"\noutput = "/dev/null"\n' "$port_roll"
  done >> "$work/roll.cfg"
  n204=$(curl --silent --insecure --http2 --parallel --parallel-max 64 --max-time 120 -X POST \
    --resolve "landing.localhost:$port_roll:127.0.0.1" -w '%{http_code}\n' -K "$work/roll.cfg" 2>/dev/null | grep -c '^204$' || true)
  for _ in $(seq 1 20); do  # the gzip of a rolled file runs in the background
    docker exec "$net-roll" sh -c 'ls /data/events | grep -q "^events-.*\.log$"' || break; sleep 1
  done
  names=$(docker exec "$net-roll" ls /data/events 2>/dev/null || true)
  rolled_re=$(sed -n "s/^ROLLED_RE='\(.*\)'\$/\1/p" "$here/../server/bin/landing-events-daily.sh")
  n_rolled=$(grep -vc '^events\.log$' <<<"$names" || true)
  n_match=$(grep -v '^events\.log$' <<<"$names" | grep -cE "$rolled_re" || true)
  if [ -n "$rolled_re" ] && [ "${n_rolled:-0}" -ge 1 ] && [ "$n_match" = "$n_rolled" ]; then
    ok "real rotation: $n_rolled rolled file(s), every name matches ROLLED_RE of landing-events-daily.sh"
  else bad "real rotation: $n_rolled rolled file(s), $n_match match ROLLED_RE (${rolled_re:+set}${rolled_re:-missing})"; fi
  # shellcheck disable=SC2016
  docker exec "$net-roll" sh -c 'cd /data/events && for f in events.log events-*.log events-*.log.gz; do [ -f "$f" ] || continue
      echo "#FILE $f"; case "$f" in *.gz) gzip -dc "$f" | awk 1 ;; *) cat "$f" ;; esac; done' > "$work/roll.stream" 2>/dev/null || true
  total=0 badl=0
  for d in $(grep -v '^#FILE ' "$work/roll.stream" | jq -r '.ts' 2>/dev/null | sort -u \
      | jq -Rr 'strptime("%Y-%m-%dT%HZ") | mktime + 25200 | strftime("%Y-%m-%d")' | sort -u); do
    a=$(jq -R -n --arg day "$d" --arg re "$want_re" --slurpfile al "$le_dir/track-allowlist.json" -f "$le_dir/aggregate.jq" < "$work/roll.stream")
    total=$((total + $(jq -r '.valid' <<<"$a"))); badl=$((badl + $(jq -r '.bad_line + ([.nots[]] | add // 0)' <<<"$a")))
  done
  if [ "$n204" -ge 5000 ] && [ "$total" = "$n204" ] && [ "$badl" = 0 ]; then
    ok "real rotation: aggregate.jq counts all $n204 signals (live + rolled gz), 0 bad lines"
  else bad "real rotation: $n204 answered 204, aggregate.jq counted $total, bad lines $badl"; fi
fi

if [ "$fails" -gt 0 ]; then echo "::error::Caddyfile.landing: $fails check(s) failed"; exit 1; fi
echo "OK: Caddyfile.landing – only the four public operations reach the api (form ≤ 16 KB, price GET ≤ 256-byte query, monthly-rates GET without query, no Authorization header), 404 by language, everything else 404; /e/1/… counting: clean signals only, to the events file only, off by default"
