# ARC review – OPS PR #209 "FB-INV-014: Caddy event logging, daily aggregation, demographics wrapper (C+)"

- Round 5 · Bước: Review · Người review: ARC · Ngày 08/12/2026
- Head `a6bd8839` (đã gồm FE-LP #207). Đọc: `gh pr diff 209`, `rounds/round-05/outputs/OPS/report.md` §23, `rounds/round-05/fb-inv-014/DATA-spec.md` (A, B, E), `product/docs/adr/ADR-014-landing-site.md` §6.
- Có chạy lại `bin/landing-events-daily.sh` bằng harness của `test/landing-events-daily.test.sh` (stub `dc`) để kiểm thẻ 01 và 02.

## 1. Kết luận

**ĐẠT CÓ ĐIỀU KIỆN.**

- **Được gộp ngay.** Lý do: mặc định `LANDING_EVENTS=off`, production không đổi hành vi. Route `/e/*` lúc `off` trả 204 và không ghi log. Như vậy image có module đếm không làm rò `/e/1/…` vào log `main`. Đó chính là lý do phải gộp route trước hoặc cùng #207.
- **Trước bước 4 của runbook 12.4 (`landing-events.sh on`)**, phải đóng:
  - 2 thẻ Major về dữ liệu: 01 (chạy lại một ngày đã dọn log thì mất số của ngày đó) và 02 (log thô tồn tại vô hạn sau khi `off`);
  - 1 thẻ Major về CI: 08 (4 test mới chưa có trong `ci.yml`). Phải xong trước khi gắn tag `landing-v*`.
- Thiết kế tổng thể đúng hướng:
  - nguồn allowlist duy nhất ở FE, bản chép phía infra được kiểm bằng CI;
  - máy chặn ở `deploy-landing.sh` và `landing-events.sh`;
  - `off` là bước đầu của mọi lần quay lui;
  - CSV tổng nằm ở `state/`.

Trả lời 7 câu của ORC:

| # | Câu hỏi | ARC |
|---|---|---|
| 1 | Allowlist chép 2 nơi, CI so từng byte | **Chấp nhận.** Máy chủ chỉ nhận bundle `infra/` và không có node. Bản chép có commit thì đọc được, test offline được, và `cmp` trong `check-caddy-landing.sh` làm nó thành một nguồn trên thực tế. Còn một khe lệch phiên bản giữa image và bundle trên máy chủ: thẻ 04. Sinh bản chép lúc đóng gói bundle thay vì commit là cải tiến sau, không bắt buộc (thẻ 10). |
| 2 | `regex.jq` = `track-regex.mjs` | **Đúng trên JSON hiện tại.** Cùng luật: thứ tự JSON (`keys_unsorted` = `Object.keys`), gộp đoạn `q1…q12`, chặn giá trị ngoài `[a-z0-9_-]`. CI so 3 chiều: jq, node và Caddyfile. Chỗ yếu: chỉ thử trên một JSON, và jq (Oniguruma) khác RE2 ở `^`/`$` đa dòng. Xem thẻ 05. |
| 3 | Script cộng, timer, `state/landing-events/`, ngày VN | **Ngày VN đúng.** `ts` UTC cắt tới giờ, +7 h: `16Z` thuộc ngày D, `17Z` thuộc D+1. Timer 00:15 `Asia/Ho_Chi_Minh` + `Persistent`. Script chặn ngày chưa hết. Thay cả ngày và đọc lại tổng là đúng B1. **Chấp nhận giả định `state/landing-events/`** thay cho `daily/` trong volume. Lý do: đúng chủ sở hữu (deploy user), được sao lưu, không phụ thuộc vòng đời volume của uid 10001. DATA/SEC cần sửa dòng B2 cho khớp. Lỗi: thẻ 01 (chạy lại sau khi dọn), 02 (khi `off`), 06 (dòng không đọc được giờ bị đếm lặp). |
| 4 | Compose, `Dockerfile.landing` | **Đạt.** Container vẫn `read_only`. Volume có tên gắn vào `/data/events`. Image tạo sẵn `/data/events` `0700` uid 10001, nên volume mới chép đúng chủ. Một bẫy nhỏ: volume được tạo trước bởi image cũ. Xem thẻ 03. |
| 5 | Quay lui | **Đúng thứ tự:** `off` trước, rồi `--rollback`. `deploy-landing.sh` chặn `--rollback` khi đang `on`. Smoke hỏng thì tự về `off`. Có 2 lỗ: log thô không tự hết hạn khi `off` (thẻ 02, runbook bước 4 đang ghi sai), và chưa cấm lùi bundle `infra/` khi image có module đếm còn chạy (thẻ 11). |
| 6 | Thứ tự phát hành | Xem mục 3. Tóm tắt: **gộp một lần qua #209** (đã chứa #207), không gộp #207 riêng, rồi làm mới bundle staging + production, rồi mới tag `landing-v*`. `route_check` trong `deploy-landing.sh` cưỡng chế "bundle trước image" bằng máy. |
| 7 | C+ còn là bước tạm hợp lệ tới ADR-014 §6.1 / US-158? | **Có.** Xem mục 4. ARC sẽ bổ sung §6.4 vào ADR-014. |

Phần FE-LP #207 nhìn từ kiến trúc (mục 5):
- tách `source.ts`: tốt;
- cờ build `VISIT_COUNTING`: đúng chỗ;
- một gợi ý đặt tên (thẻ 09).

**4 test mới chưa có trong CI: nên nối vào** (thẻ 08, Major).

## 2. Thẻ feedback

### FB-R5-ARC-OPS-209-01
- Mức độ: Major
- Vị trí: `product/infra/server/bin/landing-events-daily.sh` bước 3–4 và 6; README 12.4 "Chạy lại cùng ngày cho cùng kết quả"
- Vấn đề: Một ngày đã cộng xong thì các tệp đã xoay chứa trọn ngày đó bị xóa (bước 6). Nếu sau đó chạy lại `--date` cho ngày ấy, luồng đọc không còn dòng nào, `valid = 0`. Script **thay** các dòng của ngày đó bằng rỗng. Đọc lại thấy 0 = 0, ngày vẫn "done". Kết quả: mất im lặng số tổng của ngày đó, không báo động. Đã tái hiện bằng harness của test: lượt 1 ra `2026-11-15,pv,home,en,direct,d,3` và xóa `events-2026-11-15T20-00-00.000.log`; lượt 2 cùng `--date` ra CSV chỉ còn dòng tiêu đề. Test hiện có chỉ thử chạy lại khi tệp còn nguyên.
- Vì sao quan trọng: Runbook mời chạy lại bằng tay. CSV là nơi **duy nhất** còn số sau khi log thô bị xóa. Mất một ngày thì sai số tuần trình INV và sai trung vị của cờ `spike` trong 7 ngày sau.
- Đề xuất sửa:
  - Khi `day` đã có trong `landing-daily-done.txt` mà luồng đọc **không có tệp nào chứa `day`** (`.files[*][day]` rỗng), thì không ghi gì. Log "already counted, raw lines gone – kept", thoát 0.
  - Rộng hơn: nếu tổng mới < tổng đang có trong CSV của ngày đó thì từ chối, trừ khi có `--force`.
  - Thêm ca này vào `landing-events-daily.test.sh`.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-02
- Mức độ: Major
- Vị trí: `landing-events-daily.sh` (thoát 0 khi `LANDING_EVENTS` ≠ `on`); `Caddyfile.landing` snippet `landing_events_off`; README 12.4 "Quay lui" bước 3–4
- Vấn đề: `roll_keep_for 168h` chỉ chạy khi logger `events` còn tồn tại và còn ghi. Sau `off`, snippet `off` không có logger, nên không ai dọn tệp. Script cộng cũng thoát ngay ("nothing to count"). Log thô trong volume `landing-events` vì thế **ở lại vô thời hạn**. Đã tái hiện: với `off`, tệp `events-2026-11-01…log` cũ hơn 7 ngày vẫn còn sau khi chạy script. Runbook bước 4 ghi "Log thô còn lại tự hết hạn sau tối đa 7 ngày", câu này sai. Thêm nữa, những ngày chưa cộng lúc bấm `off` sẽ không bao giờ được cộng.
- Vì sao quan trọng:
  - Trái DATA-spec B2 và SEC FB-R3-SEC-DATA-06: log thô tối đa 7 ngày.
  - `off` là bước đầu của mọi lần quay lui, nên lỗi này sẽ xảy ra đúng lúc đội đang bận xử lý sự cố.
- Đề xuất sửa:
  - Khi `off`, script vẫn chạy (timer giữ nguyên). Script cộng các ngày đã hết mà chưa "done" và còn log. Sau đó xóa mọi tệp (kể cả `events.log`, vì logger đã đóng) có ngày mới nhất cũ hơn 7 ngày, hoặc mtime > 168 h.
  - `landing-events.sh off` in danh sách tệp còn lại và hạn xóa.
  - Đưa kiểm "không có log thô > 7 ngày" (AC5, OPS §23.4 còn mở) vào `ops-check.sh` trước khi bật `on`.
  - Sửa câu ở runbook bước 4.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-03
- Mức độ: Minor
- Vị trí: `docker/Dockerfile.landing` (`install -d … /data/events`); `docker-compose.prod.yml` volume `landing-events`; `landing-events.sh on`
- Vấn đề: Docker chỉ chép chủ sở hữu và quyền từ image vào volume có tên **lúc volume được tạo lần đầu**. Giả sử compose mới (sau khi làm mới bundle) dựng container landing bằng image cũ, chưa có `/data/events`, chẳng hạn khi `deploy-landing.sh --rollback` hoặc dựng lại trước khi có tag mới. Khi đó volume được tạo với chủ root `0755`. Image mới về sau không sửa lại được. Đến lúc `on`, Caddy (uid 10001) không mở được `events.log`, nên **toàn bộ landing không khởi động**. Smoke hỏng thì tự về `off`, nên không sập lâu, nhưng không bao giờ bật được và có vài chục giây landing chết.
- Vì sao quan trọng: Tính sẵn sàng của ottimo.vn. Nguyên nhân khó đoán khi đang chạy runbook.
- Đề xuất sửa:
  - Thêm điều kiện (f) vào `landing-events.sh on` (cả `--check-only`): `dc exec -T landing sh -c 'test -w /data/events'`.
  - Runbook ghi cách xử lý: volume rỗng thì `docker volume rm <stack>_landing-events` rồi dựng lại bằng image mới.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-04
- Mức độ: Minor
- Vị trí: `deploy-landing.sh` `route_check`
- Vấn đề: `route_check` so Caddyfile đang mount với regex sinh từ **bản chép allowlist trong bundle**. Nó không biết allowlist mà **image** được build theo. Ví dụ FE đổi slug hạng phòng ở commit X, image tag từ X, nhưng bundle trên máy chủ vẫn ở commit cũ. Khi đó 3 thứ trên máy chủ vẫn khớp nhau, deploy qua, nhưng trình duyệt gửi `gallery/<slug mới>` thì nhận 404, không ghi. Số bị mất im lặng. Không lộ dữ liệu cá nhân, vì 404 không ghi log.
- Vì sao quan trọng: Số đếm sai mà không ai biết. Mỗi lần đổi slug là một lần dễ quên làm mới bundle.
- Đề xuất sửa:
  - Lúc build, `Dockerfile.landing` gắn label `org.ottimo.track-allowlist.sha256=<sha256 của src/lib/track-allowlist.json>`.
  - `route_check` đọc label bằng `docker image inspect` và so với sha256 của `landing-events/track-allowlist.json` trong bundle. Lệch thì FAIL với lời nhắc "refresh the infra bundle".
  - Không cần đưa JSON vào `dist`.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-05
- Mức độ: Minor
- Vị trí: `infra/ci/check-caddy-landing.sh` (so `regex.jq` = `track-regex.mjs`); `landing-events/aggregate.jq` `clean($re)`
- Vấn đề:
  - (a) Phép so hai bộ sinh regex chỉ chạy trên JSON hiện tại. Các nhánh khác của luật gộp `q1…q12` chưa được thử: không có đoạn q, đoạn q ở giữa danh sách, có `q13`, giá trị sai dạng. Sau này một bên sửa mà bên kia không, CI vẫn xanh cho tới khi JSON chạm đúng nhánh đó.
  - (b) jq dùng Oniguruma: `^`/`$` khớp theo **từng dòng**. Caddy dùng RE2: khớp cả chuỗi. Một `uri` (sau `fromjson`) có ký tự xuống dòng có thể qua `test($re)` trong jq. Thực tế HTTP/1.1 và HTTP/2 không cho xuống dòng thô trong request target, và Caddy đã chặn trước bằng `orig_uri`, nên rủi ro thấp. Nhưng tính "tương đương" mới chỉ được chứng minh trên một đầu vào.
- Vì sao quan trọng: Bộ lọc cuối cùng ở phía máy chủ phải tự đứng được, không dựa vào việc Caddy đã lọc trước.
- Đề xuất sửa:
  - (a) Thêm 4–5 JSON mẫu nhỏ trong `infra/ci/fixtures/track-allowlist/`. CI chạy cả jq lẫn node trên từng tệp: chuỗi in ra bằng nhau, và lỗi xảy ra ở cùng các tệp.
  - (b) Trong `clean`, thêm `(.request.uri | test("^[ -~]+$") and (contains("\n") | not))` trước `test($re)`, hoặc dùng neo `\A…\z`.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-06
- Mức độ: Minor
- Vị trí: `aggregate.jq` (dòng không đọc được `ts` thì `bad_line += 1` "whatever its day"); bước 6 của script (tệp có `"?"` không bị xóa sớm)
- Vấn đề: Một dòng hỏng (không phải JSON, hoặc không có `ts`) bị đếm vào `bad_line` ở **mỗi** lần chạy, tức mỗi ngày, cho tới khi tệp hết hạn 7 ngày. Một sự cố thành 7 lần báo động `ottimo-alert` và 7 dòng cờ. Unit cũng "failed" 7 ngày liền, nên che mất sự cố mới.
- Vì sao quan trọng: Báo động lặp làm người trực quen bỏ qua cảnh báo.
- Đề xuất sửa: Chỉ đếm dòng `"?"` của một tệp ở lần chạy cho **ngày mới nhất** có trong tệp đó, hoặc ghi một cờ riêng `bad_line_nots`. Báo động một lần, kèm tên tệp. Không in nội dung dòng.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-07
- Mức độ: Minor
- Vị trí: `landing-events-daily.sh` bước 5; OPS §23.4
- Vấn đề: Gói này còn thiếu so với DATA-spec:
  - `dominant_pv`: đã có trong B1 bước 5 vì DATA đã nhận SEC S1, OPS ghi "chờ DATA nhận" là không còn đúng;
  - `landing-events-weekly` (B3, E2 việc 5);
  - đếm `website_booking_request` theo ngày (E2 việc 6);
  - kiểm AC5 trong `ops-check.sh`.
- Vì sao quan trọng: Không ảnh hưởng an toàn khi gộp. `dominant_pv` cần đủ 7 ngày nền mới có tác dụng. Bản tóm tắt tuần là thứ INV thực sự đọc.
- Đề xuất sửa:
  - `dominant_pv` vào trước ngày thứ 8 sau khi `on`;
  - weekly + đếm booking request vào trước thứ Hai đầu tiên sau khi `on`;
  - AC5 vào trước khi `on` (gộp với thẻ 02);
  - PO ghi vào backlog với mốc tương ứng.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-08
- Mức độ: Major
- Vị trí: `.github/workflows/ci.yml` job `infra-scripts`; OPS §23.4
- Vấn đề: 4 test mới chưa có bước trong CI: `landing-events-daily`, `landing-events-switch`, `guest-demographics`, `deploy-landing-route`. Danh sách shellcheck có `bin/*.sh` nhưng không có 4 tệp test này. `deploy-landing-route.test.sh` là thứ chứng minh máy chặn của SEC FB-R5-SEC-FELP-01 (Major). `landing-events-switch.test.sh` chứng minh máy chặn "thông báo trước khi đếm" (ADR-014 §6.3 điều kiện 4). Không có trong CI thì một lần sửa `deploy-landing.sh` về sau (việc thường xuyên) có thể làm hỏng máy chặn mà không ai biết.
- Vì sao quan trọng: Đây là các bảo đảm quyền riêng tư được cưỡng chế bằng máy. Theo quy ước của repo, mọi `*.test.sh` tương tự (`deploy-landing-privacy`, `rollback`, `backup-privacy-log`…) đều đã chạy trong CI.
- Đề xuất sửa: **Nối cả 4 vào CI.**
  - Ba test không cần DB thêm vào job `infra-scripts`, mỗi test một bước có tên.
  - `guest-demographics.test.sh` cần DB dev (image postgres production + roles + migration). Đặt cùng chỗ với `test-ops-check.sh`, vốn đã dựng postgres.
  - Thêm 4 tệp vào danh sách shellcheck.
  - Đây là thay đổi `ci.yml` chỉ **thêm bước kiểm**: không nới quyền, không đụng secret, không đổi `release.yml`.
  - Nếu ORC giữ quy ước "sửa CI cần INV OK" thì gom vào danh sách xin INV cuối round, kèm đề xuất "đồng ý". ARC không tạo ESC riêng.
  - Điều kiện: phải xong **trước khi gắn tag `landing-v*`**.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-09
- Mức độ: Suggestion
- Vị trí: `apps/landing-web/astro.config.ts` alias `@track` → `./src/components/NoBookingForm.astro` khi `!VISIT_COUNTING`
- Vấn đề: Bản thay rỗng của module đếm đang dùng lại component tên "NoBookingForm". Hiện tại nó chạy đúng. Nhưng ai sửa `NoBookingForm.astro` cho form, ví dụ thêm khối "liên hệ Zalo", thì nội dung đó sẽ âm thầm xuất hiện ở mọi trang qua `<Track />`.
- Vì sao quan trọng: Hai cờ build độc lập đang dính vào một tệp.
- Đề xuất sửa: Tạo `src/components/Empty.astro` (không render gì) và dùng nó cho cả hai alias `@booking-form` và `@track`, hoặc chỉ cho `@track`.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-10
- Mức độ: Suggestion
- Vị trí: `infra/server/landing-events/track-allowlist.json`
- Vấn đề: Bản chép có commit là chấp nhận được, có CI `cmp` giữ. Về lâu dài nên sinh bản này lúc đóng gói bundle `infra/` (bước 2 của README) từ `apps/landing-web/src/lib/track-allowlist.json`, để repo chỉ còn một tệp.
- Vì sao quan trọng: Bớt một chỗ người sửa phải nhớ. CI hiện tại đã bắt được lệch, nên không gấp.
- Đề xuất sửa: Làm khi OPS có script đóng gói bundle. Hiện bundle tạo bằng `tar` tay nên chưa cần.
- Trạng thái: Open

### FB-R5-ARC-OPS-209-11
- Mức độ: Minor
- Vị trí: `infra/server/README.md` 12.4 "Quay lui" và "Điều kiện trước"
- Vấn đề:
  - (a) Runbook chưa cấm **lùi bundle `infra/`** về bản không có route `/e/` trong lúc image có module đếm còn chạy. Lúc đó Caddy được dựng lại với Caddyfile cũ, các POST `/e/1/…` của trình duyệt rơi vào log `main` (IP /24, giờ chính xác). Đây đúng tình huống SEC FELP-01 muốn chặn. `route_check` chỉ chạy khi deploy image, không chạy khi lùi bundle.
  - (b) Điều kiện trước mới nói bundle production. Tag `landing-v*` cũng deploy staging, mà `route_check` sẽ từ chối nếu bundle staging cũ. Cách này an toàn nhưng làm kẹt lượt phát hành.
- Vì sao quan trọng: Quay lui thường làm dưới áp lực. Thứ tự phải nằm sẵn trên giấy.
- Đề xuất sửa:
  - (a) Thêm một dòng: "Lùi image về bản không có module đếm **trước**, rồi mới lùi bundle". Tốt hơn: `ops-check.sh` cảnh báo khi image đang chạy có `/e/1/` mà Caddyfile mount không có route.
  - (b) Thêm "bundle staging (`bootstrap-vps.sh --env staging`) cũng làm mới trước tag".
- Trạng thái: Open

## 3. Thứ tự phát hành (câu 6)

1. **Gộp #209 một lần.** Nhánh này đã chứa toàn bộ commit của #207, nên #207 sẽ hiện là merged. Không gộp #207 riêng trước: `main` sẽ có module đếm mà `Caddyfile.landing` chưa có route. `track.test.ts` của #207 còn `skipIf`, nên CI vẫn xanh và không ai thấy khe hở. Nếu ORC muốn giữ 2 dấu gộp, thì gộp #207 rồi #209 liền nhau, không có tag nào xen giữa.
2. **Làm mới bundle `infra/` trên staging và production** theo 12.3 bước 1:
   - gồm `Caddyfile.landing`, `landing-events/`, `bin/landing-events*.sh`, `deploy-landing.sh`, `backup.sh`;
   - cài unit systemd nhưng **chưa enable**;
   - `.env` có `LANDING_EVENTS=off`.
3. **Gắn tag `landing-v*`**: staging deploy với `off`, INV OK; production deploy với `off`.
4. `publish-privacy-notice.sh --apply` nhãn `2026-12-08`.
5. `landing-events.sh on --check-only`, rồi `on` (sau khi thẻ 01, 02, 03 đã đóng), rồi enable timer.

`route_check` cưỡng chế bước 2 trước bước 3 bằng máy. Thứ tự này khớp với đề xuất của OPS và SEC FELP-01.

## 4. C+ so với ADR-014 §6.1 / US-158 (câu 7)

C+ vẫn là bước tạm hợp lệ, và về quyền riêng tư còn chặt hơn §6.1:
- **Cùng các điều kiện §6.3.** Không cookie hay storage. Không bên thứ ba (CSP `connect-src 'self'` giữ nguyên). Log đếm không có IP hay định danh. Thông báo được đăng trước khi đếm, và máy kiểm điều này (`landing-events.sh on` (a)–(d)).
- **Khác §6.1:**
  - đích là route Caddy `/e/1/…` ghi tệp, không phải API `/v1/public/.../site-events` ghi DB;
  - chỉ có nhóm nguồn `src`, không lưu tên miền giới thiệu hay `utm_*` thô;
  - không cần đổi API, DB hay migration.

  Bảng 6.2 loại "Đọc log Caddy (GoAccess)" vì mất UTM và không đếm được lượt bấm. C+ không phải phương án đó: nó dùng route beacon riêng với allowlist, nên lý do loại không áp dụng.
- **Đường lên §6.1/US-158 còn mở và rẻ:**
  - CSV 7 cột = đúng khóa của một bảng tổng sau này `site_event_daily(property_id, date, event, pos, lang, src, dev, count)`, nhập lại được không mất gì;
  - ngữ pháp có số phiên bản (`/e/1` → `/e/2`) cho phép đổi đích mà route cũ trả 404;
  - phễu `website_booking_request` → đơn vẫn nằm trong DB như §6.1.
- **Khi nào chuyển:** khi cần đa cơ sở (tenant) trên cùng landing, cần nối số đếm với phễu trong Desk theo thời gian thực, hoặc lượng truy cập vượt mức ADR-014 §8.
- **Việc của ARC (không chặn PR):** bổ sung ADR-014 §6.4 "C+ – bước tạm đã chọn (FB-INV-014, ESC-034 = C)". Nội dung: lý do, điểm khác §6.1, điều kiện chuyển, ánh xạ CSV → bảng. ARC tự làm trong round này và ghi decision-log.

## 5. FE-LP #207 nhìn từ kiến trúc

- **Tách `src/scripts/source.ts`:** đúng.
  - `utmOf` và `refHostOf` không phụ thuộc gì, dùng chung cho form và module đếm.
  - Module đếm không kéo `booking-logic.ts` (OpenAPI types, fx…) vào trang không có form, nên giữ được ngân sách AC8 (≤ 2 KB gzip).
  - `booking-logic.ts` re-export để không vỡ chỗ gọi cũ: chấp nhận được. Nên chuyển dần các chỗ import sang `source.ts` rồi bỏ re-export ở round sau.
- **Cờ build `VISIT_COUNTING = PRIVACY_PAGE_PUBLISHED && !BOOKING_FORM_PREVIEW`:** đúng chỗ.
  - Module đếm chỉ có trong build có trang thông báo kèm câu đếm. Như vậy bất biến "không đếm khi chưa có thông báo" đúng cả ở tầng build, không chỉ ở tầng máy chủ.
  - Alias `@track` thay ở thời điểm build, nên build không đếm không chứa một byte mã đếm nào (`check:dist` kiểm).
  - Việc bật hay tắt thật vẫn ở máy chủ (`LANDING_EVENTS`), đúng phân lớp. Không cần thêm biến môi trường để tắt module.
  - Gợi ý đặt tên: thẻ 09.

## 6. Điểm làm tốt (giữ lại)

- Máy chặn thay cho lời dặn trong runbook:
  - `landing-events.sh on` đối chiếu sha256 của trang đang phục vụ với dòng `privacy_notice_version` đã đăng, đọc bằng `ottimo_readonly` + dòng gác;
  - smoke hỏng thì tự về `off`;
  - `deploy-landing.sh` chặn `--rollback` khi đang `on`.
- Kiểm 3 chiều `regex.jq` = `track-regex.mjs` = Caddyfile. `check-caddy-landing.sh` chạy trên log Caddy **thật**. OPS chứng minh kiểm có tác dụng: 18 FAIL trên `main`.
- Script cộng ghi tạm rồi `mv`, có `flock`, có đọc lại tổng trước khi đánh dấu xong, kiểm tiêu đề CSV trước khi ghi đè, và không in nội dung dòng log.

## Lượt 2 – 08/12/2026 (delta `a6bd8839..065dcb9e`)

- Head `065dcb9e`: gồm FE-LP #207 @ `1cb41aa0` và `main` @ `3f8dfa92` (#208). Đọc: `git diff a6bd8839..065dcb9e`, OPS report §23.5.
- Đã chạy lại trên bản `git archive 065dcb9e` (macOS): `landing-events-daily.test.sh` 38/38, `landing-events-switch.test.sh` 21/21, `deploy-landing-route.test.sh` 12/12. `ops-check-journal.test.sh` tự bỏ qua trên bash 3.2 (CI chạy bash 5).
- Đã kiểm trong image runtime đã ghim (`caddy:2-alpine@sha256:d8542f48…`): busybox `find … ! -name events.log -mmin +10080 -print -delete` chạy đúng (bước 7 của script cộng và `ops-check landing_events` dựa vào lệnh này).

### Kết luận lượt 2

**ĐẠT.** Ba thẻ Major (01, 02, 08) đã đóng. Các thẻ Minor 03, 04, 05, 06, 11 đã đóng. Thẻ 07 đóng một phần; phần còn lại có mốc và không chặn gộp hay `on`. Thứ tự phát hành ở mục 3 giữ nguyên. Điều kiện "đóng 01, 02, 03 trước bước 4 của runbook 12.4" đã thỏa về phía ARC.

| Thẻ | Lượt 2 | Ghi chú ARC |
|---|---|---|
| 01 Major | **Closed** | Ngày đã done: không tệp nào còn chứa ngày đó thì giữ CSV ("raw lines gone"); đếm được ít hơn CSV thì từ chối, báo động, thoát 1; chỉ `--force` mới thay. Lượt timer không bao giờ đếm lại ngày đã done. Đúng đề xuất, test 3 ca. |
| 02 Major | **Closed** | Script chạy cả khi `off`: cộng các ngày còn trong tệp chưa cộng (không ghi ngày 0), xóa tệp đã cộng kể cả `events.log`; trần cứng 7 ngày theo mtime cả `on` lẫn `off` (trừ `events.log` khi `on`, đúng vì Caddy giữ tệp mở). AC5 vào `ops-check landing_events` (> 7 ngày; `off` mà còn tệp > 48 h). Runbook bước 3–4 đã sửa: timer phải giữ enabled tới khi `/data/events` rỗng. Giả định "`events.log` lúc `on` có thể giữ dòng > 7 ngày khi 7 ngày không có tín hiệu": **chấp nhận**, các dòng đó đã được cộng và Caddy xoay ở tín hiệu kế tiếp. |
| 03 Minor | **Closed** | Điều kiện (f) `test -d && test -w /data/events` trong `on` (kể cả `--check-only`), runbook có cách xóa volume rỗng. |
| 04 Minor | **Closed** | Xem nhận xét về cách làm bên dưới. |
| 05 Minor | **Closed** | (a) 7 fixture, gồm 3 tệp `*.err.json`; CI đòi jq và node cùng chuỗi, cùng từ chối. (b) `clean()` đòi `uri` toàn ASCII in được (32–126) trước `test($re)`, nên không còn phụ thuộc ngữ nghĩa `^`/`$` của Oniguruma. |
| 06 Minor | **Closed** | Dòng không đọc được giờ ra khỏi `bad_line`; báo động một lần cho mỗi tệp và số dòng (`landing-daily-nots.txt`, chỉ ở máy chủ), cờ `bad_line_nots` giữ qua lần đếm lại. Xem S-209-R2-02. |
| 07 Minor | **Partial – chấp nhận** | Đã làm: `dominant_pv` (trung vị 7 ngày của chính tổ hợp, thiếu = 0, `> 5 ×` và `≥ 50`, cần 7 ngày nền như `spike`) và AC5. **Còn mở:** `landing-events-weekly` + đếm `website_booking_request` theo ngày. Không ảnh hưởng an toàn hay quyền riêng tư. Mốc giữ như lượt 1: **trước thứ Hai đầu tiên sau khi `on`**. PO ghi vào backlog với mốc này; ORC theo dõi. Thẻ chuyển "Partial", không chặn gộp, không chặn `on`. |
| 08 Major | **Closed** | 4 bước mới trong job `infra-scripts` (`guest-demographics` ngay sau `test-ops-check.sh` để dùng postgres đã dựng), 4 test + `lib-devdb.sh` vào danh sách shellcheck. Chỉ thêm bước; không đổi quyền, secret, `release.yml`. INV OK 08/12 đã ghi. |
| 09, 10 | Để sau | Suggestion, giữ Open như lượt 1. |
| 11 Minor | **Closed** | (a) Runbook: lùi image trước, bundle sau; `ops-check landing_events` FAIL khi image chạy có `/e/1/` mà Caddyfile đang mount không có `path_regexp ^/e/1/` (đã kiểm: dòng 149 của `Caddyfile.landing` khớp mẫu grep). (b) Điều kiện trước gồm cả bundle staging. |

### Cách làm của thẻ 04: tệp trong image thay cho label

**Chấp nhận, và tốt hơn đề xuất label.**
- Không cần build-arg hay sửa `release.yml`, nên không đụng luồng phát hành đã được INV duyệt.
- So **từng byte** (`cmp -s`) thay vì so sha256 trong label: cùng độ chặt, ít một bước sinh giá trị.
- Chuỗi khớp giờ đủ ba mắt xích: allowlist trong image = bản trong bundle (`cmp`) → regex sinh từ bản bundle = `path_regexp` của Caddyfile đang mount (kiểm sẵn có). Lệch ở đâu cũng FAIL, "nothing switched".
- An toàn: tệp ở `/usr/share/ottimo/` (ngoài `/srv`, không phục vụ ra web), `0444`. Đọc bằng `docker run --rm --pull never --network none --cap-drop ALL --read-only --user 65534`, nên không có mạng, không ghi, không kéo image lạ. Nội dung là allowlist công khai, không có dữ liệu cá nhân.
- Fail-closed đúng chỗ: image có module đếm mà thiếu tệp (build trước thay đổi này) thì bị từ chối với lời nhắc build lại. Image không có module đếm thì bỏ qua kiểm như cũ. Hiện chưa có tag `landing-v*` nào chứa module đếm, nên không có image cũ nào bị chặn oan.

### Case 17 nới trong `ops-check-journal.test.sh`

**Chấp nhận.** Mẫu cũ đòi `journal` là phần tử **cuối** của danh sách full run, nên thêm `landing_events` vào sau thì case 17 đỏ dù `journal` vẫn được nối. Mẫu mới `sshkeys journal( [a-z_]+)*\)` vẫn giữ điều case 17 cần chứng minh: `journal` có trong full run (ngay sau `sshkeys`) và có nhánh `journal) check_journal`. Nó không làm yếu kiểm nào khác.
- Gợi ý nhỏ (S-209-R2-03): chưa có test nào khẳng định `landing_events` nằm trong full run. 9 ca mới trong `test-ops-check.sh` đều gọi `CHECK=landing_events` trực tiếp. Thêm một dòng grep kiểu case 17 cho `landing_events` vào `test-ops-check.sh`.

### Test API chập chờn `registration-flow.test.ts` "BUG-R2-036"

- **Không liên quan tới #209.** Delta không chạm `product/services/api/` (chỉ `product/package.json` + lockfile đến từ `main` #208, đã ARC duyệt). Test sửa lần cuối ở `3d213a2c` / `20f69f8d`.
- Test đặt đồng hồ giả (`fa.clock.set`) và dựa vào việc bước hằng giờ "throttled" (`at.skipped === true`) ở tick thứ hai. Lần hỏng một lần rồi qua khi chạy lại hợp với một trạng thái chia sẻ giữa các test (heartbeat/throttle của `RetentionService`, hoặc ảnh khác do test trước để lại làm `t01Images` khác dự kiến), không phải lỗi logic mới.
- Đề xuất: QA ghi một thẻ flaky (P3) kèm log của lần hỏng (job, assert nào đỏ). BE xem lại cách cô lập trạng thái throttle giữa các `it`. **Không chặn gộp #209.** Nếu lần hỏng lặp lại trên `main` sau khi gộp thì nâng P2.

### Ghi nhận mới (không chặn)

#### FB-R5-ARC-OPS-209-12
- Mức độ: Minor
- Vị trí: `landing-events-daily.sh` (`switch=$(envval LANDING_EVENTS)`), bước 6 và 7
- Vấn đề: Script quyết định "`on`/`off`" từ `.env`, không từ container đang chạy. Bình thường hai bên trùng nhau vì chỉ `landing-events.sh` sửa `.env` và luôn dựng lại container. Nhưng nếu ai đó sửa tay `.env` thành `off` mà chưa dựng lại container, thì lượt 00:15 sẽ xóa `events.log` trong lúc Caddy vẫn đang ghi. Các tín hiệu sau đó rơi vào một tệp đã unlink và mất. Không lộ dữ liệu cá nhân, chỉ mất số.
- Đề xuất sửa: đọc thêm `dc exec -T landing printenv LANDING_EVENTS` (như `status` đã làm). Chỉ coi là `off` khi **cả** `.env` lẫn container đều `off`; lệch thì xử lý như `on` (không xóa `events.log`) và log cảnh báo. Áp dụng tương tự cho `keep_live` trong `ops-check landing_events`.
- Mốc: trước lần `off` đầu tiên trên production. Không chặn gộp, không chặn `on`.
- Trạng thái: Open

#### S-209-R2-02 (Suggestion)
- Trạng thái báo động của dòng không đọc được giờ đi theo **tên tệp**. Khi `events.log` xoay thành `events-…-size.log`, cùng những dòng đó sẽ được báo thêm một lần dưới tên mới. Tức một sự cố báo 2 lần thay vì 7: chấp nhận được. Nếu muốn một lần, khóa theo số dòng tổng `nots` của mọi tệp thay vì từng tệp.
- Sau `off`, tệp có dòng không đọc được giờ không bị xóa ở bước 6 và ở lại tới trần 7 ngày. Trong khoảng đó `ops-check landing_events` FAIL "off-48h" mỗi 30 phút. Nên kiểm `notify` có chống lặp theo khóa `off-48h` (như các check khác), hoặc ghi vào runbook bước 3 rằng ca này tự hết sau tối đa 7 ngày.

#### S-209-R2-03 (Suggestion)
- Xem mục case 17 ở trên: thêm assert `landing_events` có trong full run.

### Việc còn mở sau lượt 2
- 07 phần còn lại (weekly + đếm `website_booking_request`): trước thứ Hai đầu tiên sau `on`; PO ghi backlog.
- 12 (Minor): trước lần `off` đầu tiên trên production.
- 09, 10, S-209-R2-02, S-209-R2-03: Suggestion.
- ADR-014 §6.4 (việc của ARC, mục 4): chưa làm, ARC làm trong round này.
- Flaky BUG-R2-036: QA ghi thẻ P3, không chặn.
