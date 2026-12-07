#!/usr/bin/env bash
# Test of bin/guest-demographics.sh + guest-demographics-monthly.sql (FB-INV-014 D2; SEC SEC-on-fb-inv-014-spec.md
# cards R5-01..03, 5 row 16; OPS AC8) on a REAL dev database: the postgres image of production, the roles of
# infra/postgres/init, every migration (lib-devdb.sh), then synthetic data only (names "Test …", no real guest).
# A stub `dc` sends `exec -T postgres …` to that container (PN_TEST_DC, as the other wrappers' tests).
# Cases: month total < 3 (only total '<3'); small cells merged into ONE other_small (1+1+1 → 3; S = 4 as 1 + 3 → 4;
# a lone 1 with a 7 → the whole dimension merged); merged profile counted once; removed companion, child,
# cancelled / no_show not counted; one guest with two stays in a month counted once; age band only with
# crm_consent granted; a guest under 16 excluded from every dimension; website_source dropped while direct:website
# is merged; one basis per run; the guard row (a session that is not ottimo_readonly → withheld); a write in the SQL
# refused (READ ONLY); a row outside the 5-column shape → whole output withheld; parameters refused (regex, order,
# 25 months, basis), unknown property → exit 3; SHA pins; production without pins refused; no file written.
# Needs Docker + jq.   bash product/infra/server/test/guest-demographics.test.sh
set -Eeuo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=lib-devdb.sh
. "$here/lib-devdb.sh"
DB="ottimo-gd-test-$$"
T=$(mktemp -d)
cleanup() { devdb_stop "$DB"; rm -rf "$T"; }
[ -n "${KEEP:-}" ] || trap cleanup EXIT
mkdir -p "$T/infra/server/bin" "$T/home"
cp "$here/../bin/guest-demographics.sh" "$T/infra/server/bin/"
cp "$here/../guest-demographics-monthly.sql" "$T/infra/server/"
cat > "$T/infra/server/bin/dc-stub" <<'STUB'
#!/usr/bin/env bash
# stub of bin/dc: `exec -T postgres sh -c <psql…> sh <args…>` → the test container. GD_NOROLE=1 drops the role
# option (a session that stays superuser – the guard row must catch it).
[ "$1 $2 $3" = "exec -T postgres" ] || { echo "stub dc: unexpected $*" >&2; exit 9; }
shift 3
if [ "${GD_NOROLE:-0}" = 1 ]; then set -- "$1" "$2" "${3// -c role=ottimo_readonly/}" "${@:4}"; fi
exec docker exec -i "$GD_DB" "$@"
STUB
chmod +x "$T/infra/server/bin/"*
printf 'APP_ENV=staging\n' > "$T/home/.env"
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "ok   $*"; }
bad() { fail=$((fail + 1)); echo "FAIL $*"; }
run() { # args… → rc, out (stdout), err (stderr)
  rc=0
  out=$(env -i PATH="$PATH" HOME="$T" DOCKER_CONFIG="${DOCKER_CONFIG:-$HOME/.docker}" ${DOCKER_HOST:+DOCKER_HOST="$DOCKER_HOST"} OTTIMO_HOME="$T/home" PN_TEST_DC="$T/infra/server/bin/dc-stub" GD_DB="$DB" \
    GD_NOROLE="${GD_NOROLE:-0}" bash "$T/infra/server/bin/guest-demographics.sh" "$@" 2>"$T/err") || rc=$?
  err=$(cat "$T/err")
}
has() { grep -qxF -- "$1" <<<"$out"; }

devdb_start "$DB" || { echo "FAIL dev database did not start / migrate"; exit 1; }
echo "ok   dev database: production image, roles, $(jq '.entries | length' "$devdb_product/services/api/src/db/migrations/meta/_journal.json") migrations"

# ── synthetic data (superuser, triggers and FKs off for the seed only: session_replication_role = replica) ──
devdb_psql "$DB" <<'SQL'
SET session_replication_role = replica;
INSERT INTO organization (id, code, name, created_at, updated_at) VALUES ('00000000-0000-4000-8000-000000000001', 'TST', 'Test org', now(), now());
INSERT INTO property (id, organization_id, code, name, created_at, updated_at) VALUES
  ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-000000000001', 'DLT', 'Test property', now(), now()),
  ('00000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-000000000001', 'OTH', 'Other property', now(), now());
INSERT INTO channel (id, organization_id, property_id, code, name, channel_group, created_at, updated_at) VALUES
  ('00000000-0000-4000-8000-0000000000c1', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', 'direct', 'Direct', 'direct', now(), now()),
  ('00000000-0000-4000-8000-0000000000c2', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', 'booking', 'OTA', 'ota', now(), now()),
  ('00000000-0000-4000-8000-0000000000c3', '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', 'agent_x', 'Agent', 'agent', now(), now());
-- guests: g<n>; nationality, date of birth, consent
CREATE TEMP TABLE g(n int, nat text, dob date, consent text, merged int);
INSERT INTO g VALUES
  (1,'RU',NULL,'not_asked',NULL), (2,'RU','1990-01-01','not_asked',NULL), (3,'RU','1990-01-01','granted',NULL),
  (4,'RU',NULL,'not_asked',NULL), (5,'RU','1990-01-01','granted',NULL), (6,'VN','1990-01-01','granted',NULL),
  (7,'CN',NULL,'not_asked',NULL), (8,'KR',NULL,'not_asked',NULL), (9,'RU',NULL,'not_asked',1),
  (10,'DE',NULL,'not_asked',NULL), (11,'FR',NULL,'not_asked',NULL), (12,'US',NULL,'not_asked',NULL),
  (13,'RU','2015-06-01','granted',NULL), (20,'JP',NULL,'not_asked',NULL);
INSERT INTO guest (id, organization_id, code, full_name, name_search, source, nationality_code, date_of_birth, crm_consent,
                   merged_into_id, created_at, updated_at)
SELECT ('00000000-0000-4000-8000-1' || lpad(n::text, 11, '0'))::uuid, '00000000-0000-4000-8000-000000000001',
       'G' || n, 'Test ' || n, 'test ' || n, 'import', nat, dob, consent,
       CASE WHEN merged IS NOT NULL THEN ('00000000-0000-4000-8000-1' || lpad(merged::text, 11, '0'))::uuid END, now(), now()
  FROM g;
-- reservations: r<n>, booker g<b>, channel, status, dates, direct source
CREATE TEMP TABLE r(n int, b int, ch text, st text, a date, d date, ds text, dss text);
INSERT INTO r VALUES
  (1, 1,'c1','checked_out','2026-02-01','2026-02-28','website','facebook'),
  (2, 2,'c1','checked_out','2026-02-03','2026-02-20','walk_in',NULL),
  (3, 3,'c1','in_house','2026-02-05','2026-04-05','zalo_phone',NULL),
  (4, 5,'c2','checked_out','2026-01-25','2026-02-05',NULL,NULL),
  (41,5,'c2','checked_out','2026-02-10','2026-02-20',NULL,NULL),
  (5, 6,'c2','checked_out','2026-02-02','2026-02-12',NULL,NULL),
  (6, 7,'c2','checked_out','2026-02-04','2026-02-14',NULL,NULL),
  (7, 8,'c3','checked_out','2026-02-06','2026-02-16',NULL,NULL),
  (8, 9,'c1','checked_out','2026-02-01','2026-02-02','walk_in',NULL),
  (9, 11,'c1','cancelled','2026-02-01','2026-02-10','walk_in',NULL),
  (10,12,'c1','no_show','2026-02-01','2026-02-10','walk_in',NULL),
  (11,13,'c1','checked_out','2026-02-01','2026-02-10','walk_in',NULL),
  (12,20,'c1','checked_out','2026-01-10','2026-01-20','walk_in',NULL);
INSERT INTO reservation (id, organization_id, property_id, code, status, stay_type, channel_id, payment_model, booker_guest_id,
                         folio_id, arrival_date, departure_date, adults, pricing_snapshot, direct_source, direct_sub_source,
                         status_before_cancel, cancel_reason_code, cancelled_at, created_at, updated_at)
SELECT ('00000000-0000-4000-8000-2' || lpad(n::text, 11, '0'))::uuid, '00000000-0000-4000-8000-000000000001',
       '00000000-0000-4000-8000-0000000000a1', 'R' || n, st, 'long', ('00000000-0000-4000-8000-0000000000' || ch)::uuid,
       'direct', ('00000000-0000-4000-8000-1' || lpad(b::text, 11, '0'))::uuid, gen_random_uuid(), a, d, 1, '{}'::jsonb,
       ds, dss, CASE WHEN st IN ('cancelled', 'no_show') THEN 'confirmed' END,
       CASE WHEN st = 'cancelled' THEN 'guest_cancelled' END, CASE WHEN st = 'cancelled' THEN now() END, now(), now()
  FROM r;
-- r3: companion g4 (counted), companion g10 removed (not counted), one child (never read)
INSERT INTO reservation_guest (id, organization_id, property_id, reservation_id, role, price_age_band, guest_id, removed_at,
                               child_name_enc, child_data_key_id, created_at)
VALUES
  (gen_random_uuid(), '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-200000000003', 'companion', 'adult', '00000000-0000-4000-8000-100000000004', NULL, NULL, NULL, now()),
  (gen_random_uuid(), '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-200000000003', 'companion', 'adult', '00000000-0000-4000-8000-100000000010', now(), NULL, NULL, now()),
  (gen_random_uuid(), '00000000-0000-4000-8000-000000000001', '00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-200000000003', 'child', 'child_6_11', NULL, NULL, '\x00'::bytea, gen_random_uuid(), now());
SQL
ok "synthetic data loaded"

# ── 1. in_house, Jan–Feb 2026 ──
run --property DLT --from 2026-01 --to 2026-02
[ "$rc" = 0 ] || bad "in_house run rc=$rc: $err"
# January: g20 + g5 (r4 from 25/01) = 2 → only the total row, '<3'
[ "$(grep -c '^2026-01|' <<<"$out")" = 1 ] && has '2026-01|in_house|total|all|<3' && ok "month total < 3: only 'total <3' printed" \
  || bad "January: $(grep '^2026-01' <<<"$out" | tr '\n' ' ')"
# February: g1..g8 (g9 merged into g1, g5 twice, g10 removed, g11 cancelled, g12 no_show, g13 under 16, child) = 8
has '2026-02|in_house|total|all|8' && ok "total 8: merged profile once, two stays once, removed companion / child / cancelled / no_show / under 16 out" \
  || bad "February total: $(grep '^2026-02|in_house|total' <<<"$out")"
has '2026-02|in_house|nationality_group|RU|5' && has '2026-02|in_house|nationality_group|other_small|3' \
  && [ "$(grep -c '^2026-02|in_house|nationality_group|' <<<"$out")" = 2 ] \
  && ok "three cells of 1 (VN, CN, KR) → one other_small = 3, names not printed" || bad "nationality: $(grep 'nationality_group' <<<"$out" | tr '\n' ' ')"
has '2026-02|in_house|channel_group|direct|4' && has '2026-02|in_house|channel_group|other_small|4' \
  && [ "$(grep -c '^2026-02|in_house|channel_group|' <<<"$out")" = 2 ] && ok "S = 4 as 1 + 3 (agent, ota) → one other_small = 4" \
  || bad "channel_group: $(grep 'channel_group' <<<"$out" | tr '\n' ' ')"
has '2026-02|in_house|age_band|35-44|3' && has '2026-02|in_house|age_band|unknown|5' \
  && ok "age band only for crm_consent granted (g2 has a birth date, no consent → unknown); under 16 not in any band" \
  || bad "age_band: $(grep 'age_band' <<<"$out" | tr '\n' ' ')"
grep -q '|website_source|' <<<"$out" && bad "website_source printed while direct:website is merged" || ok "website_source dropped (direct:website inside other_small)"
grep -Eq '\|(VN|CN|KR|agent|ota|<25)\|' <<<"$out" && bad "a merged value name is printed" || ok "no merged value name printed"
grep -q '|arrival|' <<<"$out" && bad "two bases in one output" || ok "one basis per run (in_house only)"
grep -qi 'test \|G[0-9]\|R[0-9]\|1990\|2015' <<<"$out" && bad "a name, code or date of birth printed" || ok "no name, code or date of birth in the output"
[ -z "$(find "$T/home" -type f ! -name .env)" ] && ok "nothing written under OTTIMO_HOME (stdout only)" || bad "files written: $(find "$T/home" -type f)"

# ── 2. arrival basis ──
run --property DLT --from 2026-02 --to 2026-02 --basis arrival
[ "$rc" = 0 ] && has '2026-02|arrival|total|all|8' && ! grep -q '|in_house|' <<<"$out" && ok "--basis arrival: arrival rows only" \
  || bad "arrival rc=$rc: $(head -c 300 <<<"$out") $err"

# ── 3. parameters ──
for a in "--property dlt --from 2026-01 --to 2026-02" "--property DLT --from 2026-1 --to 2026-02" "--property DLT --from 2026-03 --to 2026-02" \
  "--property DLT --from 2024-01 --to 2026-01" "--property DLT --from 2026-01 --to 2026-02 --basis both" "--property DLT --from 2026-01" \
  "--property DLT;SELECT --from 2026-01 --to 2026-02" "--property DLT --from 2026-13 --to 2026-13"; do
  # shellcheck disable=SC2086 # word splitting of the case on purpose
  run $a
  [ "$rc" = 2 ] && [ -z "$out" ] && ok "refused (exit 2, nothing on stdout): $a" || bad "$a → rc=$rc $out"
done
run --property DLT --from 2025-03 --to 2027-02
[ "$rc" = 0 ] && ok "24 months accepted" || bad "24 months rc=$rc $err"
run --property XYZ --from 2026-01 --to 2026-02
[ "$rc" = 3 ] && [ -z "$out" ] && ok "unknown property → SQL guard, exit 3, nothing on stdout" || bad "unknown property rc=$rc $out"

# ── 4. guard row and output shape ──
GD_NOROLE=1 run --property DLT --from 2026-02 --to 2026-02
[ "$rc" = 1 ] && [ -z "$out" ] && ok "session not ottimo_readonly (superuser) → withheld" || bad "no role rc=$rc $out"
cp "$T/infra/server/guest-demographics-monthly.sql" "$T/orig.sql"
printf "BEGIN TRANSACTION READ ONLY;\nINSERT INTO organization (id, code, name, created_at, updated_at) VALUES (gen_random_uuid(), 'X', 'X', now(), now());\nROLLBACK;\n" \
  > "$T/infra/server/guest-demographics-monthly.sql"
run --property DLT --from 2026-02 --to 2026-02
[ "$rc" = 1 ] && [ -z "$out" ] && ok "a write in the SQL fails (READ ONLY), nothing printed" || bad "write rc=$rc $out"
[ "$(devdb_psql "$DB" -tA -c "SELECT count(*) FROM organization")" = 1 ] && ok "database unchanged" || bad "a row was written"
printf "SELECT '2026-02', 'in_house', 'total', full_name, 1 FROM guest LIMIT 1;\n" > "$T/infra/server/guest-demographics-monthly.sql"
run --property DLT --from 2026-02 --to 2026-02
[ "$rc" = 1 ] && [ -z "$out" ] && ok "a row with a name (space) → whole output withheld" || bad "name row rc=$rc $out"
cp "$T/orig.sql" "$T/infra/server/guest-demographics-monthly.sql"

# ── 5. SHA pins ──
printf '%064d  guest-demographics-monthly.sql\n%064d  bin/guest-demographics.sh\n' 0 0 > "$T/infra/server/guest-demographics.sha256"
run --property DLT --from 2026-02 --to 2026-02
[ "$rc" = 2 ] && grep -q 'pinned' <<<"$err" && ok "SHA pin mismatch → refused" || bad "pin mismatch rc=$rc"
sh256() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }
printf '%s  guest-demographics-monthly.sql\n%s  bin/guest-demographics.sh\n' "$(sh256 "$T/infra/server/guest-demographics-monthly.sql")" \
  "$(sh256 "$T/infra/server/bin/guest-demographics.sh")" > "$T/infra/server/guest-demographics.sha256"
run --property DLT --from 2026-02 --to 2026-02
[ "$rc" = 0 ] && ok "matching SHA pins → runs" || bad "matching pins rc=$rc $err"
rm -f "$T/infra/server/guest-demographics.sha256"
mkdir -p "$T/ottimo-prod"; printf 'APP_ENV=production\n' > "$T/ottimo-prod/.env"
rc=0; env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/ottimo-prod" bash "$T/infra/server/bin/guest-demographics.sh" \
  --property DLT --from 2026-02 --to 2026-02 >/dev/null 2>"$T/err" || rc=$?
[ "$rc" = 2 ] && grep -q 'no SEC pin file' "$T/err" && ok "production without SEC pins → refused" || bad "production no pins rc=$rc $(cat "$T/err")"
rc=0; env -i PATH="$PATH" HOME="$T" OTTIMO_HOME="$T/ottimo-prod" PN_TEST_DC=/bin/true bash "$T/infra/server/bin/guest-demographics.sh" \
  --property DLT --from 2026-02 --to 2026-02 >/dev/null 2>&1 || rc=$?
[ "$rc" = 2 ] && ok "test hook refused on production" || bad "hook on production rc=$rc"

echo "guest-demographics: $pass passed, $fail failed"
[ "$fail" -eq 0 ]
