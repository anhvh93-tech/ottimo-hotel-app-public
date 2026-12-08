#!/usr/bin/env bash
# Test of the guard of bin/landing-events.sh on (SEC SEC-on-fb-inv-014-spec.md card R5-05, 5 row 12) without a server:
# a stub `dc` serves the running container's pages from a temp directory and answers the READ ONLY database query
# with FAKE_DB. Every case runs `on --check-only` (nothing may be switched: the stub fails on `up`), plus `on` on
# staging and argument errors. Pass: five pages, one version V, en/vi counting sentence, en footer line, current
# published rows = V + the served bytes. Refused: staging; no --property; a missing language; two versions; no
# version tag; en or vi sentence missing; footer missing; published version older (publish not run yet); published
# bytes differ; a language not published; guard row bad; not exactly one property; /data/events not writable (ARC
# 209-03); test hook on production. `status` prints the events files as count, size, oldest day – no name (SEC 209-03).
#   bash product/infra/server/test/landing-events-switch.test.sh
set -Eeuo pipefail
here=$(cd "$(dirname "$0")" && pwd)
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
mkdir -p "$T/infra/server/bin" "$T/home/state" "$T/srv"
cp "$here/../bin/landing-events.sh" "$T/infra/server/bin/"
cat > "$T/infra/server/bin/dc-stub" <<'STUB'
#!/usr/bin/env bash
case "$*" in
  "--profile landing exec -T landing cat "*) f="${!#}"; exec cat "$LE_SRV${f#/srv/landing}" ;;
  "exec -T postgres sh -c "*) cat >/dev/null; printf '%b\n' "$FAKE_DB" ;;
  "--profile landing exec -T landing sh -c test -d /data/events && test -w /data/events") [ -z "${LE_NOWRITE:-}" ] ;;
  "--profile landing exec -T landing sh -c [ -d /data/events ]"*) printf '%b\n' "${LE_STAT:-}" ;;
  *) echo "stub dc: unexpected $*" >&2; exit 9 ;;
esac
STUB
chmod +x "$T/infra/server/bin/"*
echo landing-sha-test > "$T/home/state/landing_tag"
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "ok   $*"; }
bad() { fail=$((fail + 1)); echo "FAIL $*"; }
sh256() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
page() { # loc version [extra text]
  local d="$T/srv/privacy"; [ "$1" = en ] || d="$T/srv/$1/privacy"
  mkdir -p "$d"
  printf '<!doctype html><html lang="%s"><head><meta name="ottimo-notice-version" content="%s"></head><body>%s</body></html>\n' "$1" "$2" "${3:-}" > "$d/index.html"
}
good_site() {
  rm -rf "$T/srv"; mkdir -p "$T/srv"
  page en 2026-12-10 'To see how the website is used, we count page views and taps as daily totals only – without cookies.'
  page vi 2026-12-10 'Để biết website được xem thế nào, OTTIMO chỉ đếm tổng lượt xem và lượt bấm theo ngày – không dùng cookie.'
  for l in ko zh ru; do page "$l" 2026-12-10 "notice $l"; done
  printf '<footer>No cookies. Visits are counted as daily totals only.</footer>\n' > "$T/srv/index.html"
}
published() { # → FAKE_DB for the current pages (version per argument, default the pages')
  local v="${1:-2026-12-10}" l f s="ro-ok\nprops|1"
  for l in en ko ru vi zh; do
    f="$T/srv/privacy/index.html"; [ "$l" = en ] || f="$T/srv/$l/privacy/index.html"
    s+="\npn|$l|$v|$(sh256 "$f")"
  done
  printf '%b' "$s"
}
run() { # env… -- args…
  local e=(); while [ "$1" != -- ]; do e+=("$1"); shift; done; shift
  rc=0
  out=$(env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/home" LE_TEST_DC="$T/infra/server/bin/dc-stub" LE_SRV="$T/srv" ${e[@]+"${e[@]}"} \
    bash "$T/infra/server/bin/landing-events.sh" "$@" 2>&1) || rc=$?
}
expect_refused() { # label pattern env… -- args…
  local label="$1" pat="$2"; shift 2
  run "$@"
  if [ "$rc" != 0 ] && grep -q -- "$pat" <<<"$out" && ! grep -q 'checks passed' <<<"$out"; then ok "refused: $label"; else bad "$label (rc=$rc): $out"; fi
}
printf 'APP_ENV=production\nLANDING_HOST=ottimo.invalid\nLANDING_EVENTS=off\n' > "$T/home/.env"

good_site
run "FAKE_DB=$(published)" -- on --property DLT --check-only
[ "$rc" = 0 ] && grep -q 'CHECK ONLY' <<<"$out" && ok "all conditions met → checks pass (check only, nothing switched)" || bad "pass case rc=$rc: $out"
grep -q '^LANDING_EVENTS=off$' "$T/home/.env" && ok ".env untouched by --check-only" || bad ".env changed"

expect_refused "no --property" "property" "FAKE_DB=$(published)" -- on --check-only
rm "$T/srv/ru/privacy/index.html"; expect_refused "a language without its privacy page" "(a) the running landing has no privacy page for ru" "FAKE_DB=x" -- on --property DLT --check-only
good_site; page zh 2026-12-11 'notice zh'; expect_refused "two versions" "different versions" "FAKE_DB=$(published)" -- on --property DLT --check-only
good_site; printf '<html>no tag</html>\n' > "$T/srv/ko/privacy/index.html"; expect_refused "no version tag" "not exactly one notice version" "FAKE_DB=x" -- on --property DLT --check-only
good_site; page en 2026-12-10 'This website sets no cookies.'; expect_refused "en sentence missing" "(b) en" "FAKE_DB=$(published)" -- on --property DLT --check-only
good_site; page vi 2026-12-10 'Website này không đặt cookie.'; expect_refused "vi sentence missing" "(b) vi" "FAKE_DB=$(published)" -- on --property DLT --check-only
good_site; printf '<footer>Privacy notice</footer>\n' > "$T/srv/index.html"; expect_refused "footer line missing" "(c)" "FAKE_DB=$(published)" -- on --property DLT --check-only
good_site
expect_refused "publish not run (current row = previous label)" "publish-privacy-notice.sh" "FAKE_DB=$(published 2026-11-16)" -- on --property DLT --check-only
expect_refused "published bytes differ" "(d) en" "FAKE_DB=$(published | sed 's/^pn|en|2026-12-10|.*/pn|en|2026-12-10|0000000000000000000000000000000000000000000000000000000000000000/')" -- on --property DLT --check-only
expect_refused "a language not published" "(d) zh: no single" "FAKE_DB=$(published | grep -v '^pn|zh|')" -- on --property DLT --check-only
expect_refused "guard row bad" "guard" "FAKE_DB=$(published | sed 's/^ro-ok$/ro-bad/')" -- on --property DLT --check-only
expect_refused "two properties with the code" "exactly one property" "FAKE_DB=$(published | sed 's/^props|1$/props|2/')" -- on --property DLT --check-only
expect_refused "(f) /data/events not writable (volume made by an older image – ARC 209-03)" "(f) /data/events" "LE_NOWRITE=1" "FAKE_DB=$(published)" -- on --property DLT --check-only
echo landing-sha-test > "$T/home/state/landing_tag"
run "LE_STAT=1796600000 120\n1796000000 50" -- status
grep -q '^events files: 2 file(s), 170 B, oldest written 2026-11-30$' <<<"$out" && ! grep -q 'events-20' <<<"$out" \
  && ok "status: count, size and day of the oldest events file – no file name (SEC OPS209-03)" || bad "status: $out"
run -- status
grep -q '^events files: none$' <<<"$out" && ok "status: no events file → none" || bad "status empty: $out"
printf 'APP_ENV=staging\nLANDING_EVENTS=off\n' > "$T/home/.env"
expect_refused "staging" "production stack" "FAKE_DB=$(published)" -- on --property DLT --check-only
grep -q '^LANDING_EVENTS=off$' "$T/home/.env" && ok "refusals never touch .env" || bad ".env changed by a refusal"
mkdir -p "$T/ottimo-prod"; printf 'APP_ENV=production\n' > "$T/ottimo-prod/.env"
rc=0; env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/ottimo-prod" LE_TEST_DC=/bin/true bash "$T/infra/server/bin/landing-events.sh" status >/dev/null 2>&1 || rc=$?
[ "$rc" = 2 ] && ok "test hook refused on production" || bad "hook on production rc=$rc"
run -- maybe
[ "$rc" = 2 ] && ok "unknown command refused" || bad "unknown command rc=$rc"

echo "landing-events switch: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
