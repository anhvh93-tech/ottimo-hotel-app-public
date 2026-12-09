#!/usr/bin/env bash
# Test of bin/landing-events-weekly.sh + landing-events/weekly.jq + landing-events/weekly-mail.mjs and of
# bin/website-requests-daily.sh + website-requests-daily.sql (FB-INV-014, DATA spec B3, E2 tasks 5–6, AC7; ARC
# FB-R5-ARC-OPS-209-07; SEC S2, R5-05). The Desk count runs on a REAL dev database (lib-devdb.sh: production postgres
# image, roles, every migration, synthetic rows only); a stub `dc` sends `exec -T postgres …` there and stands for
# the one-off worker of `run … worker` (records stdin, answers like weekly-mail.mjs). Covers:
#   Desk count per Vietnam day (16:59:59Z = same day, 17:00:00Z = next day, both ends of the week), spam / erased
#   smoke request / other property not counted, 0-days printed, parameter refusals, unknown property → 3, guard row;
#   weekly text line by line: first week (a day missing, no week before → no division by zero), flagged days
#   (spike, dominant) left out and named, 1 taken off pv/home/en/direct/d per 204 smoke POST (a failed one not),
#   comparison of daily averages the second week, Desk count unreadable → still sent + exit 1, CSV missing/malformed
#   → exit 1 and nothing sent, mail failure → exit 1, --print sends nothing, staging and test hooks on production
#   refused, --week must be a Monday of a finished week, brand HTML (only palette colours, Lora, Be Vietnam Pro, one
#   Light Oak rule), no "events-" and no address anywhere in the output, nothing written under state/;
#   weekly-mail.mjs with node and stub modules: recipient = EMAIL_FROM, multipart text + html, bad input refused.
# Needs Docker + jq (+ node for the last part).   bash product/infra/server/test/landing-events-weekly.test.sh
set -Eeuo pipefail
here=$(cd "$(dirname "$0")" && pwd)
# shellcheck source=/dev/null
. "$here/lib-devdb.sh"
DB="ottimo-lw-test-$$"
T=$(mktemp -d)
cleanup() { devdb_stop "$DB"; rm -rf "$T"; }
[ -n "${KEEP:-}" ] || trap cleanup EXIT
mkdir -p "$T/infra/server/bin" "$T/home/state/landing-events"
cp "$here/../bin/landing-events-weekly.sh" "$here/../bin/website-requests-daily.sh" "$T/infra/server/bin/"
cp "$here/../website-requests-daily.sql" "$T/infra/server/"
cp -R "$here/../landing-events" "$T/infra/server/landing-events"
cat > "$T/infra/server/bin/dc-stub" <<'STUB'
#!/usr/bin/env bash
# stub of bin/dc: `exec -T postgres sh -c <psql…> sh <args…>` → the test container (WR_DOWN=1: postgres down);
# `run --rm --no-deps -T --entrypoint node worker --input-type=module -e <program>` → records argv/program/stdin,
# answers like weekly-mail.mjs (WK_MAIL=fail: SMTP refused).
if [ "$1 $2 $3" = "exec -T postgres" ]; then
  shift 3
  [ "${WR_DOWN:-0}" != 1 ] || { echo "service postgres is not running" >&2; exit 1; }
  exec docker exec -i "$LW_DB" "$@"
fi
if [ "$1 $2 $3 $4 $5 $6 $7 $8 $9" = "run --rm --no-deps -T --entrypoint node worker --input-type=module -e" ]; then
  printf '%s\n' "${@:1:9}" > "$LW_REC/argv"; printf '%s' "${10}" > "$LW_REC/prog"; cat > "$LW_REC/stdin"
  echo " Container x-worker-run Creating" >&2
  if [ "${WK_MAIL:-ok}" = fail ]; then echo "weekly-mail: failed (SMTP_STUB)"; exit 1; fi
  if [ "${WK_MAIL:-ok}" = silent ]; then echo "network ottimo-prod_egress not found" >&2; exit 17; fi
  if [ "${WK_MAIL:-ok}" = leak ]; then echo "Error: rejected for someone@example.test" >&2; exit 1; fi
  echo "weekly-mail: sent"; exit 0
fi
echo "stub dc: unexpected $*" >&2; exit 9
STUB
chmod +x "$T/infra/server/bin/"*
mkdir -p "$T/rec" "$T/tbin"
# fake coreutils timeout (macOS has none): records the limit, WK_TIMEOUT=1 answers 124 like a real timeout
cat > "$T/tbin/timeout" <<'TMO'
#!/usr/bin/env bash
echo "$1" > "$LW_REC/timeout"; shift
[ "${WK_TIMEOUT:-0}" != 1 ] || exit 124
exec "$@"
TMO
chmod +x "$T/tbin/timeout"
pass=0 fail=0
ok() { pass=$((pass + 1)); echo "ok   $*"; }
bad() { fail=$((fail + 1)); echo "FAIL $*"; }
ST="$T/home/state/landing-events"
printf 'APP_ENV=production\nLANDING_EVENTS=on\n' > "$T/home/.env"
run() { # script args… → rc, out (stdout), err (stderr); env: TODAY, WR_DOWN, WK_MAIL, HOME_DIR
  rc=0; rm -f "$T/rec/"*
  out=$(env -i PATH="$T/tbin:$PATH" HOME="$T" DOCKER_CONFIG="${DOCKER_CONFIG:-$HOME/.docker}" ${DOCKER_HOST:+DOCKER_HOST="$DOCKER_HOST"} \
    OTTIMO_HOME="${HOME_DIR:-$T/home}" LE_TEST_DC="$T/infra/server/bin/dc-stub" PN_TEST_DC="$T/infra/server/bin/dc-stub" \
    ${TODAY:+LE_TEST_TODAY="$TODAY"} LW_DB="$DB" LW_REC="$T/rec" WR_DOWN="${WR_DOWN:-0}" WK_MAIL="${WK_MAIL:-ok}" WK_TIMEOUT="${WK_TIMEOUT:-0}" \
    bash "$T/infra/server/bin/$1" "${@:2}" 2>"$T/err") || rc=$?
  err=$(cat "$T/err")
}
clean() { # $1 label: no rolled file name and no address in what the script printed
  if grep -qE 'events-[0-9]|@' <<<"$out$err"; then bad "$1: output shows a file name or an address"; else ok "$1: no 'events-<time>' and no '@' in the output"; fi
}
sent() { [ -s "$T/rec/stdin" ]; }

devdb_start "$DB" || { echo "FAIL dev database did not start / migrate"; exit 1; }
echo "ok   dev database: production image, roles, $(jq '.entries | length' "$here/../../../services/api/src/db/migrations/meta/_journal.json") migrations"

# ── synthetic website requests (superuser, FKs off for the seed only); times are UTC ──
devdb_psql "$DB" <<'SQL'
SET session_replication_role = replica;
INSERT INTO organization (id, code, name, created_at, updated_at) VALUES ('00000000-0000-4000-8000-000000000001', 'TST', 'Test org', now(), now());
INSERT INTO property (id, organization_id, code, name, created_at, updated_at) VALUES
  ('00000000-0000-4000-8000-0000000000a1', '00000000-0000-4000-8000-000000000001', 'DLT', 'Test property', now(), now()),
  ('00000000-0000-4000-8000-0000000000a2', '00000000-0000-4000-8000-000000000001', 'OTH', 'Other property', now(), now());
CREATE TEMP TABLE w(n int, prop text, ts timestamptz, st text, reason text);
INSERT INTO w VALUES
  (1, 'a1', '2026-12-06T16:59:59Z', 'new', NULL),          -- Vietnam 06/12 23:59:59 – week before
  (2, 'a1', '2026-12-06T17:00:00Z', 'new', NULL),          -- Vietnam 07/12 00:00 – first second of the week
  (3, 'a1', '2026-12-07T16:59:59Z', 'new', NULL),          -- Vietnam 07/12 23:59:59
  (4, 'a1', '2026-12-07T17:00:00Z', 'new', NULL),          -- Vietnam 08/12 00:00
  (5, 'a1', '2026-12-09T03:00:00Z', 'spam', NULL),         -- spam bin: not counted
  (6, 'a1', '2026-12-09T03:00:00Z', 'declined', 'erased_on_request'),  -- the US-155 smoke ends so: not counted
  (7, 'a1', '2026-12-09T04:00:00Z', 'declined', 'no_availability'),    -- a real declined request: counted
  (8, 'a2', '2026-12-09T04:00:00Z', 'new', NULL),          -- other property
  (9, 'a1', '2026-12-13T16:59:59Z', 'new', NULL),          -- Vietnam 13/12 23:59:59 – last second of the week
  (10, 'a1', '2026-12-13T17:00:00Z', 'new', NULL);         -- Vietnam 14/12 00:00 – next week
INSERT INTO website_booking_request (id, organization_id, property_id, ref_code, status, arrival_date, departure_date,
  stay_kind, adults, locale, preferred_channel, consent_version, consent_at, reply_by, last_activity_at, pii_purged_at,
  decline_reason_code, created_at, updated_at)
SELECT gen_random_uuid(), '00000000-0000-4000-8000-000000000001', ('00000000-0000-4000-8000-0000000000' || prop)::uuid,
       lpad(n::text, 8, 'A'), st, '2027-01-10', '2027-01-12', 'short', 1, 'en', 'email', '2026-12-08', ts, ts, ts, ts,
       reason, ts, ts
  FROM w;
SQL

echo "== website-requests-daily.sh"
run website-requests-daily.sh --property DLT --from 2026-12-07 --to 2026-12-13
want_wr="2026-12-07|2
2026-12-08|1
2026-12-09|1
2026-12-10|0
2026-12-11|0
2026-12-12|0
2026-12-13|1"
if [ "$rc" = 0 ] && [ "$out" = "$want_wr" ]; then ok "W1 one row per Vietnam day: 17:00:00Z → next day, 16:59:59Z → same day, spam/erased/other property out, 0-days"
else bad "W1 rc=$rc out=$out err=$err"; fi
run website-requests-daily.sh --property DLT --from 2026-12-06 --to 2026-12-06
[ "$rc" = 0 ] && [ "$out" = "2026-12-06|1" ] && ok "W2 16:59:59Z of 06/12 stays on 06/12" || bad "W2 rc=$rc out=$out"
run website-requests-daily.sh --property DLT --from 2026-12-14 --to 2026-12-14
[ "$rc" = 0 ] && [ "$out" = "2026-12-14|1" ] && ok "W3 17:00:00Z of 13/12 is 14/12" || bad "W3 rc=$rc out=$out"
run website-requests-daily.sh --property NOPE --from 2026-12-07 --to 2026-12-13
[ "$rc" = 3 ] && [ -z "$out" ] && ok "W4 unknown property → exit 3 (SQL guard), nothing printed" || bad "W4 rc=$rc out=$out"
for args in "--property dlt --from 2026-12-07 --to 2026-12-13" "--property DLT --from 2026-12-13 --to 2026-12-07" \
            "--property DLT --from 2026-02-30 --to 2026-03-01" "--property DLT --from 2026-01-01 --to 2026-03-05" \
            "--property DLT --from 2026-12-07" "--property DLT --from 2026-12-07 --to 2026-12-13 --x"; do
  # shellcheck disable=SC2086
  run website-requests-daily.sh $args
  [ "$rc" = 2 ] && [ -z "$out" ] && ok "W5 refused: $args" || bad "W5 rc=$rc for: $args"
done
WR_DOWN=1 run website-requests-daily.sh --property DLT --from 2026-12-07 --to 2026-12-13
[ "$rc" = 1 ] && [ -z "$out" ] && ok "W6 postgres down → exit 1, nothing printed" || bad "W6 rc=$rc out=$out"
# the guard row: a session that is not ottimo_readonly is caught (the SQL is run as the superuser here)
gq=$(printf '%s\n' "SELECT CASE WHEN current_user = 'ottimo_readonly' AND current_setting('transaction_read_only') = 'on' THEN 'ro-ok' ELSE 'ro-bad' END;" | devdb_psql "$DB" -tA)
[ "$gq" = ro-bad ] && ok "W7 guard row says ro-bad for a superuser session" || bad "W7 guard: $gq"
if grep -qiE 'select[^;]*(guest_name|phone_e164|email|note|ref_code|contact_hmac)' "$here/../website-requests-daily.sql" \
  || ! grep -q 'BEGIN TRANSACTION READ ONLY' "$here/../website-requests-daily.sql" || ! grep -q '^ROLLBACK;' "$here/../website-requests-daily.sql"; then
  bad "W8 SQL selects a personal column or is not READ ONLY + ROLLBACK"
else ok "W8 SQL: count(*) only, READ ONLY, ROLLBACK"; fi

echo "== landing-events-weekly.sh – first week 07–13/12 (counting on 08/12)"
cat > "$ST/landing-daily.csv" <<'CSV'
date,event,pos,lang,src,dev,count
2026-12-08,pv,home,en,direct,d,3
2026-12-08,pv,home,ru,google,m,10
2026-12-08,pv,home,ru,self,m,2
2026-12-08,pv,privacy,en,self,d,1
2026-12-08,sec,book,ru,google,m,3
2026-12-08,sec,rooms,ru,google,m,6
2026-12-08,zalo,sticky,ru,google,m,2
2026-12-09,addr,location,ru,google,m,1
2026-12-09,call,contact,vi,facebook,m,1
2026-12-09,facebook,footer,vi,facebook,m,1
2026-12-09,faq,q1,en,direct,d,1
2026-12-09,faq,q10,en,direct,d,4
2026-12-09,faq,q2,en,direct,d,1
2026-12-09,faq,q3,en,direct,d,4
2026-12-09,form_start,book,ru,google,m,1
2026-12-09,gallery,premium-one-bedroom-1,ru,google,m,2
2026-12-09,lang,header,en,direct,d,2
2026-12-09,map,location,ru,google,m,1
2026-12-09,plan,hero,vi,facebook,m,1
2026-12-09,plan,sticky,ru,google,m,2
2026-12-09,pv,home,en,instagram,m,1
2026-12-09,pv,home,ko,qr,m,1
2026-12-09,pv,home,vi,facebook,m,4
2026-12-09,pv,home,zh,other,d,2
2026-12-09,pv,notfound,en,direct,d,1
2026-12-09,room,premium-one-bedroom-1,ru,google,m,1
2026-12-09,whatsapp,contact,ru,google,m,1
2026-12-10,pv,home,en,direct,d,500
2026-12-11,pv,home,ru,zalo,m,5
2026-12-11,sec,why,ru,zalo,m,1
2026-12-12,pv,home,ru,zalo,m,1
2026-12-12,zalo,hero,ru,zalo,m,40
2026-12-13,pv,home,en,direct,d,1
CSV
cat > "$ST/landing-daily-flags.csv" <<'CSV'
date,flag,value,baseline
2026-12-08,baseline_short,0,7
2026-12-09,invalid_pair,2,
2026-12-10,spike,500,3
2026-12-12,dominant,40,40
CSV
printf '2026-12-08\n2026-12-09\n2026-12-10\n2026-12-11\n2026-12-12\n2026-12-13\n' > "$ST/landing-daily-done.txt"
{ echo "2026-12-08T08:46:58Z switch LANDING_EVENTS=on landing_tag=sha-0000000"
  echo "2026-12-08T08:47:12Z smoke POST /e/1/pv/home/en/direct/d code=204 (DATA: subtract 1 from pv,home,en,direct,d of that Vietnam day)"
  echo "2026-12-09T01:00:00Z smoke POST /e/1/pv/home/en/direct/d code=000 (DATA: subtract 1 from pv,home,en,direct,d of that Vietnam day)"
} > "$T/home/state/landing-events.log"
before=$(cd "$T/home" && find . -type f | sort; cat state/landing-events/* | cksum)

want_a='OTTIMO – ottimo.vn, tuần 07/12–13/12  (chưa có tuần trước)

1. Lượt vào trang (không tính lượt chuyển trang nội bộ)   27   (chưa có tuần trước)
   Lượt xem trang (tính cả đổi ngôn ngữ, trang privacy)    30
2. Nguồn (lượt vào):   google 10 · facebook 4 · zalo 5 · instagram 1 · qr 1 · khác 2 · không rõ 4
3. Ngôn ngữ trang:     EN 6 · VI 4 · KO 1 · ZH 2 · RU 17      Thiết bị: di động 77 % · máy tính 23 %
4. Kéo tới mục (trên 100 lượt xem trang chủ):
   Why 4 · Rooms 21 · Amenities 0 · Location 0 · Plan your stay 11 · FAQ 0 · Contact 0
5. Hạng phòng – mở ảnh / hỏi phòng:
   City Studio 0/0 · Garden Studio 0/0 · Premium One-Bedroom 2/1 · Signature Two-Bedroom 0/0
6. Bấm "Plan your stay" 3 (trên 100 lượt xem: 11) – hero 1 · header 0 · menu 0 · thanh đáy 2 · location 0
   Bắt đầu điền form 1 · Yêu cầu nhận trong Desk 5
7. Liên hệ: Zalo 2 · gọi 1 · WhatsApp 1 · Telegram 0 · Viber 0 · email 0   (trên 100 lượt xem: 14)
8. Khác: Maps 1 · chép địa chỉ 1 · Facebook 1 · đổi ngôn ngữ 2 · 3 câu FAQ mở nhiều nhất: câu 3 4, câu 10 4, câu 1 1
9. Ghi chú dữ liệu: ngày có dấu hiệu bất thường, chưa tính: 10/12 (spike), 12/12 (dominant) · thiếu dữ liệu 1 ngày (07/12) · tuần trước không có dữ liệu · đã trừ 1 lượt thử

Nhận xét (tối đa 5 dòng): DATA hoặc ORC viết khi trình.
Tìm kiếm Google: xem Search Console (lượt hiển thị, lượt nhấp, từ khóa).
"Lượt" không phải "người": một người tải lại trang được đếm hai lần.'

TODAY=2026-12-14 run landing-events-weekly.sh --property DLT --print
if [ "$rc" = 0 ] && [ "$out" = "$want_a" ]; then ok "A1 --print, first week: B3 text line by line (flagged days out + named, missing day, no week before, smoke taken off, Desk 5)"
else bad "A1 rc=$rc err=$err"; diff <(printf '%s\n' "$want_a") <(printf '%s\n' "$out") || true; fi
sent && bad "A2 --print sent an e-mail" || ok "A2 --print: nothing sent (worker not started)"
clean A3
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT --week 2026-12-07 --print
[ "$rc" = 0 ] && [ "$out" = "$want_a" ] && ok "A4 --week 2026-12-07 = the default week on Monday 14/12" || bad "A4 rc=$rc"
TODAY=2026-12-20 run landing-events-weekly.sh --property DLT --print
[ "$rc" = 0 ] && [ "$out" = "$want_a" ] && ok "A5 run on Sunday 20/12 → still the week 07–13/12 (14–20/12 not over)" || bad "A5 rc=$rc $(head -n 1 <<<"$out")"

echo "== e-mail path"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
if [ "$rc" = 0 ] && sent && [ "$(jq -r .text "$T/rec/stdin")" = "$want_a" ] \
  && [ "$(jq -r .subject "$T/rec/stdin")" = "OTTIMO – ottimo.vn, tuần 07/12–13/12" ]; then
  ok "E1 sent: text/plain part = the --print text, subject = title"; else bad "E1 rc=$rc err=$err"; fi
[ "$(cat "$T/rec/prog")" = "$(cat "$T/infra/server/landing-events/weekly-mail.mjs")" ] && ok "E2 the worker runs weekly-mail.mjs byte for byte" || bad "E2 program differs"
if grep -q '@' "$T/rec/argv" "$T/rec/stdin" || grep -qE '[A-Za-z0-9._%+-]+@[A-Za-z0-9-]+\.[A-Za-z]' "$T/rec/prog"; then bad "E3 an address in argv/stdin/program"; else ok "E3 no address in argv, stdin or the program (recipient = EMAIL_FROM inside the worker)"; fi
html=$(jq -r .html "$T/rec/stdin")
colours=$(grep -oE '#[0-9A-Fa-f]{6}' <<<"$html" | tr 'a-f' 'A-F' | sort -u | tr '\n' ' ')
if [ "$colours" = "#2B2B28 #B08D57 #F4F0E8 " ] && grep -q "font-family:Lora,Georgia" <<<"$html" \
  && grep -q "font-family:'Be Vietnam Pro',Arial" <<<"$html" && [ "$(grep -o 'border-top:1px solid #B08D57' <<<"$html" | wc -l | tr -d ' ')" = 1 ] \
  && ! grep -q 'text-transform' <<<"$html"; then ok "E4 html: Ink on Ivory, Lora title, Be Vietnam Pro body, one Light Oak rule, no other colour"
else bad "E4 html colours: $colours"; fi
grep -qF 'Yêu cầu nhận trong Desk 5' <<<"$html" && grep -qF '&quot;Plan your stay&quot;' <<<"$html" && ok "E5 html carries the same lines (escaped)" || bad "E5 html lines"
clean E6
after=$(cd "$T/home" && find . -type f | sort; cat state/landing-events/* | cksum)
[ "$before" = "$after" ] && ok "E7 nothing written under OTTIMO_HOME (no copy of the summary kept)" || bad "E7 files changed"
[ "$(cat "$T/rec/timeout" 2>/dev/null)" = 300 ] && ok "E7b dc run wrapped in timeout 300 (ARC WK-04)" || bad "E7b timeout not used"
WK_MAIL=fail TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && grep -q 'ALERT: .*e-mail failed (SMTP_STUB), exit 1' <<<"$err" && ok "E8 SMTP refused → exit 1 + alert with exit code" || bad "E8 rc=$rc err=$err"
WK_MAIL=silent TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && grep -q 'ALERT: .*no answer from the one-off worker (exit 17: network ottimo-prod_egress not found)' <<<"$err" \
  && ok "E8b worker gives no line → alert carries exit code + last stderr line (ARC WK-06)" || bad "E8b rc=$rc err=$err"
WK_MAIL=leak TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && grep -q '(exit 1: stderr withheld)' <<<"$err" && ! grep -q '@' <<<"$err" \
  && ok "E8c stderr line with an address → withheld, not in the alert" || bad "E8c rc=$rc err=$err"
WK_TIMEOUT=1 TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && grep -q '(exit 124: timed out after 300 s)' <<<"$err" && ok "E8d hung docker → timeout 124 named in the alert" || bad "E8d rc=$rc err=$err"
WR_DOWN=1 TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
if [ "$rc" = 1 ] && sent && grep -qF 'Yêu cầu nhận trong Desk không đọc được' "$T/rec/stdin" \
  && grep -qF 'số yêu cầu trong Desk không đọc được' "$T/rec/stdin" && grep -q 'ALERT: .*Desk count .*exit 1' <<<"$err"; then
  ok "E9 Desk count failed → summary still sent with 'không đọc được', then exit 1 + alert"; else bad "E9 rc=$rc err=$err"; fi

echo "== second week 14–20/12: comparison of daily averages"
for d in 14 15 16 17 18 19 20; do echo "2026-12-$d,pv,home,en,google,d,6" >> "$ST/landing-daily.csv"; echo "2026-12-$d" >> "$ST/landing-daily-done.txt"; done
TODAY=2026-12-21 run landing-events-weekly.sh --property DLT --print
l1=$(sed -n 3p <<<"$out"); l6=$(sed -n 12p <<<"$out"); l9=$(sed -n 15p <<<"$out")
[ "$(head -n 1 <<<"$out")" = 'OTTIMO – ottimo.vn, tuần 14/12–20/12  (so với tuần trước)' ] && ok "B1 title: so với tuần trước" || bad "B1 $(head -n 1 <<<"$out")"
# 42 entries / 7 days = 6.00 vs 27 entries / 4 usable days = 6.75 → -11 %
[ "$l1" = '1. Lượt vào trang (không tính lượt chuyển trang nội bộ)   42   (-11 %)' ] && ok "B2 line 1: -11 % (6.00 vs 6.75 a day)" || bad "B2 $l1"
[ "$l6" = '   Bắt đầu điền form 0 · Yêu cầu nhận trong Desk 1' ] && ok "B3 line 6: Desk 1 (17:00:00Z of 13/12 belongs to 14/12)" || bad "B3 $l6"
[ "$l9" = '9. Ghi chú dữ liệu: không có ngày bất thường · đủ 7 ngày dữ liệu · so sánh theo trung bình mỗi ngày (tuần này 7 ngày, tuần trước 4 ngày)' ] \
  && ok "B4 line 9: no flag, 7 days, average comparison named, no smoke this week" || bad "B4 $l9"

# ARC WK-02: a week with no usable day after a week with data → "không so được", never "-100 %"
TODAY=2026-12-28 run landing-events-weekly.sh --property DLT --print
[ "$rc" = 0 ] && [ "$(sed -n 3p <<<"$out")" = '1. Lượt vào trang (không tính lượt chuyển trang nội bộ)   0   (không so được, tuần này không có ngày dùng được)' ] \
  && ! grep -q '%)' <<<"$(sed -n 3p <<<"$out")" && ok "B5 week 21–27/12 without data → 'không so được' (ARC WK-02)" || bad "B5 rc=$rc $(sed -n 3p <<<"$out")"

echo "== refusals and broken input"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT --week 2026-12-08 --print
[ "$rc" = 2 ] && [ -z "$out" ] && ok "R1 --week not a Monday → exit 2" || bad "R1 rc=$rc"
TODAY=2026-12-13 run landing-events-weekly.sh --property DLT --week 2026-12-07 --print
[ "$rc" = 2 ] && [ -z "$out" ] && ok "R2 week not over in Vietnam → exit 2" || bad "R2 rc=$rc"
TODAY=2026-12-14 run landing-events-weekly.sh --print
[ "$rc" = 2 ] && ok "R3 no --property → exit 2" || bad "R3 rc=$rc"
printf 'APP_ENV=staging\nLANDING_EVENTS=off\n' > "$T/home/.env"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 2 ] && ! sent && grep -q 'production stack only' <<<"$err" && ok "R4 staging → refused, nothing sent" || bad "R4 rc=$rc err=$err"
printf 'APP_ENV=production\nLANDING_EVENTS=on\n' > "$T/home/.env"
mkdir -p "$T/ottimo-prod"; cp "$T/home/.env" "$T/ottimo-prod/.env"
HOME_DIR="$T/ottimo-prod" TODAY=2026-12-14 run landing-events-weekly.sh --property DLT --print
[ "$rc" = 2 ] && grep -q 'test variables are not allowed on production' <<<"$err" && ok "R5 test hooks on /opt/ottimo-prod → refused" || bad "R5 rc=$rc err=$err"
cp "$ST/landing-daily.csv" "$T/csv.bak"
echo "2026-12-13,pv,home,en,direct,d,1,9" >> "$ST/landing-daily.csv"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && ! sent && grep -q 'ALERT: landing-daily.csv is not in the daily format' <<<"$err" && ok "R6 CSV row with 8 columns → exit 1 + alert, nothing sent" || bad "R6 rc=$rc err=$err"
{ echo "date,event,pos,count"; tail -n +2 "$T/csv.bak"; } > "$ST/landing-daily.csv"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && ! sent && ok "R7 foreign CSV header → exit 1, nothing sent" || bad "R7 rc=$rc"
rm -f "$ST/landing-daily.csv"
TODAY=2026-12-14 run landing-events-weekly.sh --property DLT
[ "$rc" = 1 ] && ! sent && grep -q 'ALERT: a daily file is missing' <<<"$err" && ok "R8 CSV missing → exit 1 + alert, nothing sent" || bad "R8 rc=$rc err=$err"
cp "$T/csv.bak" "$ST/landing-daily.csv"
clean R9

echo "== weekly-mail.mjs (node, stub @ottimo/integrations + dist/config.js; no SMTP)"
if ! command -v node >/dev/null; then
  echo "SKIP weekly-mail.mjs part: node is not installed"
  if [ "${CI:-}" = true ]; then bad "CI=true: node missing, weekly-mail.mjs not tested"; fi
else
  app="$T/app"; mkdir -p "$app/dist" "$app/node_modules/@ottimo/integrations"
  printf 'exports.resolveFileSecrets = (e) => ({ ...e });\n' > "$app/dist/config.js"
  printf '{"name":"@ottimo/integrations","type":"module","exports":{"./common":"./common.js","./notification":"./notification.js"}}\n' \
    > "$app/node_modules/@ottimo/integrations/package.json"
  printf 'export class EnvCredentialProvider { constructor(e) { this.e = e; } async get() { if (process.env.LW_SETUP_FAIL) throw new Error("EMAIL_SMTP_PASSWORD_FILE unreadable"); return {}; } }\n' \
    > "$app/node_modules/@ottimo/integrations/common.js"
  cat > "$app/node_modules/@ottimo/integrations/notification.js" <<'NOTIF'
import { writeFileSync } from 'node:fs';
export const isEmailAddress = (v) => typeof v === 'string' && v.trim() === v && /^[a-z0-9._%+-]{1,64}@([a-z0-9-]{1,63}\.)+[a-z]{2,}$/i.test(v);
export const mapSmtpError = () => ({ code: 'SMTP_STUB' });
export const smtpConfigFromCredentials = (c, o) => ({ from: o.from ?? 'no-reply@example.test', fromName: 'OTTIMO' });
export const createSmtpTransport = () => ({
  verify: async () => {},
  sendMail: async (m) => { if (process.env.LW_SMTP_FAIL) throw new Error('x'); writeFileSync(process.env.LW_SENT, JSON.stringify(m)); },
  close: () => {},
});
NOTIF
  mail_run() { # stdin-file env… → out, rc
    local input="$1"; shift
    rm -f "$T/sent.json"; rc=0
    out=$(cd "$app" && env -i PATH="$PATH" LW_SENT="$T/sent.json" EMAIL_PROVIDER=smtp "$@" \
      node --input-type=module -e "$(cat "$T/infra/server/landing-events/weekly-mail.mjs")" < "$input" 2>&1) || rc=$?
  }
  jq -n --rawfile t <(printf '%s\n' "$want_a") '{subject: "OTTIMO – ottimo.vn, tuần 07/12–13/12", text: $t, html: "<p>x</p>"}' > "$T/msg.json"
  mail_run "$T/msg.json" EMAIL_FROM=shared.box@example.test
  if [ "$rc" = 0 ] && [ "$out" = 'weekly-mail: sent' ] && [ "$(jq -r .to "$T/sent.json")" = shared.box@example.test ] \
    && [ "$(jq -r .text "$T/sent.json")" = "$want_a" ] && [ "$(jq -r .html "$T/sent.json")" = '<p>x</p>' ] \
    && [ "$(jq -r '.headers["Auto-Submitted"]' "$T/sent.json")" = auto-generated ]; then
    ok "M1 sent to EMAIL_FROM (the shared mailbox), text + html parts, Auto-Submitted"; else bad "M1 rc=$rc: $out"; fi
  grep -q '@' <<<"$out" && bad "M2 the address is printed" || ok "M2 one line, no address printed"
  printf 'not json' > "$T/bad.json"; mail_run "$T/bad.json" EMAIL_FROM=shared.box@example.test
  [ "$rc" = 2 ] && [ ! -e "$T/sent.json" ] && ok "M3 input not JSON → exit 2, nothing sent" || bad "M3 rc=$rc $out"
  jq '.subject = "a\nBcc: x"' "$T/msg.json" > "$T/hdr.json"; mail_run "$T/hdr.json" EMAIL_FROM=shared.box@example.test
  [ "$rc" = 2 ] && [ ! -e "$T/sent.json" ] && ok "M4 line break in the subject → exit 2" || bad "M4 rc=$rc $out"
  mail_run "$T/msg.json" EMAIL_FROM=
  [ "$rc" = 2 ] && [ "$out" = 'weekly-mail: failed (EMAIL_FROM missing or invalid)' ] && ok "M5 no EMAIL_FROM → exit 2" || bad "M5 rc=$rc $out"
  mail_run "$T/msg.json" EMAIL_FROM=shared.box@example.test EMAIL_PROVIDER=mock
  [ "$rc" = 2 ] && [ ! -e "$T/sent.json" ] && ok "M6 EMAIL_PROVIDER not smtp → exit 2" || bad "M6 rc=$rc $out"
  mail_run "$T/msg.json" EMAIL_FROM=shared.box@example.test EMAIL_SMTP_HOST=relay.example.test LW_SETUP_FAIL=1
  [ "$rc" = 1 ] && [ "$out" = 'weekly-mail: failed (setup)' ] && [ ! -e "$T/sent.json" ] \
    && ok "M8 setup error (credentials) → one line 'failed (setup)', no stack trace (SEC S4)" || bad "M8 rc=$rc $out"
  mail_run "$T/msg.json" EMAIL_FROM=shared.box@example.test LW_SMTP_FAIL=1
  [ "$rc" = 1 ] && [ "$out" = 'weekly-mail: failed (SMTP_STUB)' ] && ok "M7 SMTP error → exit 1, mapped code only" || bad "M7 rc=$rc $out"
fi

u="$here/../systemd"
if grep -qx 'TimeoutStartSec=15min' "$u/ottimo-landing-events-weekly@.service" && grep -qx 'TimeoutStartSec=15min' "$u/ottimo-landing-events@.service" \
  && grep -qx 'After=ottimo-landing-events@%i.service' "$u/ottimo-landing-events-weekly@.service" \
  && grep -qx 'OnCalendar=Mon \*-\*-\* 08:00:00 Asia/Ho_Chi_Minh' "$u/ottimo-landing-events-weekly@.timer"; then
  ok "U units: TimeoutStartSec=15min (weekly + daily), weekly after the daily unit, Monday 08:00 VN (ARC WK-04)"; else bad "U unit settings"; fi
[ -x "$here/../bin/landing-events-weekly.sh" ] && [ -x "$here/../bin/website-requests-daily.sh" ] && ok "X both scripts are executable" || bad "X execute bit"
echo "landing-events-weekly: $pass ok, $fail failed"
[ "$fail" -eq 0 ]
