# SEC review – OPS PR #209 "FB-INV-014: Caddy event logging, daily aggregation, demographics wrapper (C+)"

- Người review: SEC | Ngày: 08/12/2026 | Round 5 – Bước Review.
- Đối tượng: PR #209 @ `a6bd8839` (nhánh `r5-fb-inv-014-ops`, đã gồm #207). Báo cáo OPS mục 23 (`rounds/round-05/outputs/OPS/report.md`).
- Đối chiếu:
  - `rounds/round-03/reviews/SEC-on-web-analytics.md` (mục 3a, thẻ 01, 02, 06–08);
  - `rounds/round-05/reviews/SEC-on-fb-inv-014-spec.md` (thẻ R5-02, R5-05, R5-06, mục 5 các dòng của OPS);
  - `rounds/round-05/reviews/SEC-on-fe-lp-pr-207.md` (thẻ FELP-01, FELP-S3).
- Tệp này không chứa dữ liệu khách, IP hay số liệu production.

## 1. Kết luận

**ĐẠT CÓ ĐIỀU KIỆN.** Blocker: 0. Major: 2. Minor: 2. Suggestion: 3.

| Phần | Kết quả |
|---|---|
| Gộp PR #209 (cùng hoặc trước #207) | **Được gộp.** Route `/e/` và deploy guard của FELP-01 có trong PR, nên sau khi gộp có thể gắn tag `landing-v*` (với `LANDING_EVENTS=off`). |
| Bật `LANDING_EVENTS=on` trên production (runbook 12.4 bước 4) | **Chưa được** tới khi đóng 2 thẻ Major 01, 02 (log thô phải luôn có hạn 7 ngày, kể cả sau khi `off`). |
| Báo cáo nhân khẩu học (wrapper + SQL) | **Đạt. SEC đã ghim SHA-256** (mục 4). Đóng R5-01, R5-02, R5-03 phía SQL/wrapper. Mỗi lần chạy production vẫn cần INV cho phép trong chat. |
| ESC mới | Không có. |

## 2. SEC đã tự kiểm gì

- Chạy `infra/ci/check-caddy-landing.sh` ở head `a6bd8839` trên máy SEC, ảnh caddy đang ghim (Caddy v2.11.7): **128 ok, 0 FAIL**. Ca này dùng Caddy thật, nên các điểm về tuyến log ở dưới là đã chạy thật, không chỉ đọc cấu hình.
- Chạy test của OPS: `guest-demographics.test.sh` 30/30 (DB dev thật, 75 migration), `landing-events-daily.test.sh` 22/22, `landing-events-switch.test.sh` 18/18, `deploy-landing-route.test.sh` 10/10. `backup-privacy-log.test.sh` tự bỏ qua trên macOS (cần GNU date). SEC đọc diff ca 5 thay cho việc chạy.
- **Thử xoay tệp thật:** cùng Caddyfile, chỉ hạ `roll_size` xuống 1 MiB. Bắn 7.000 tín hiệu hợp lệ: 7.000 × 204. Kết quả:
  - tệp xoay tên `events-2026-12-07T18-36-41.160-size.log.gz` (nén gzip, **có đuôi `-size`**);
  - dòng log thật: `{"level","ts":"2026-12-07T18Z","logger":"http.log.access.events","msg","request":{"proto","method","host","uri"},"bytes_read","size","status"}`. Không IP, cổng, header, TLS, duration. `ts` theo giờ UTC.
  - Phát hiện này dẫn tới thẻ 02.

## 3. Đối chiếu từng điểm ORC hỏi

| Điểm | Kết quả | Ghi chú |
|---|---|---|
| `log_name main` / `events` (R3-01, FELP-S3) | **Đạt** | Site chính có `log main` + `log_name main` trước mọi route. `log_name events` chỉ nằm trong `handle @event`, đúng một lần (deploy guard đếm). CI chứng minh bằng Caddy thật: tín hiệu hợp lệ chỉ vào tệp, không có dòng `/e/` nào trên stdout; `GET /` và trang 404 vẫn ở stdout với logger `http.log.access.main`, IP /24. Logger `default` toàn cục không nhận bản sao dòng events (stdout không có `/e/`). |
| Bộ lọc logger events (R3-02) | **Đạt** | Xóa `remote_ip`, `client_ip`, `remote_port`, `headers`, `tls`, `resp_headers`, `duration`, `user_id`; cắt query; `time_format "2006-01-02T15Z07:00"` cho `ts` tới giờ, UTC (mặc định của Caddy). Tệp `0600`, thư mục `0700` uid 10001. Không ra stdout. CI kiểm tập khóa cho phép trên dòng thật. |
| Thời hạn 7 ngày (R3-06) | **Không đạt đủ** | Khi đang `on`: `roll_interval 24h`, `roll_keep_for 168h`, `roll_size 10MiB`, `roll_keep 10` đúng mẫu. Nhưng: (a) sau `off` không còn gì xóa log thô (thẻ 01); (b) script cộng không bao giờ xóa được tệp xoay thật vì sai mẫu tên (thẻ 02). |
| Lọc request (R3-05, R5-06) | **Đạt** | `POST`; `path_regexp` neo hai đầu = regex sinh từ allowlist (CI so 3 bản từng ký tự); `orig_uri` thô phải khớp `^/e/1(/[a-z0-9_-]{1,40}){5}$` ⇒ không query, không `?` trơn, không `%`, không đoạn chấm; `Content-Length` rỗng hoặc 0, HTTP/1.x bắt buộc có (chặn chunked); `Sec-Fetch-Site` rỗng/`same-origin`; `Origin` rỗng/`https://<LANDING_HOST>`. Sai ⇒ `respond 404` + `log_skip`, không qua `handle_errors`. CI có đủ ca `%2F`, `%70`, `..`, query, cross-site, Origin lạ, có thân, chunked. HTTP/2 không `Content-Length` vẫn có thể kèm thân, nhưng thân không được đọc hay ghi; chấp nhận. |
| GPC, header (R3-08) | **Đạt** | `Sec-GPC: 1` ⇒ 204 + `log_skip`. 204/404 đều `no-store`, đủ header bảo mật, không `Set-Cookie` (CI). |
| Công tắc `LANDING_EVENTS` (R3-07, R5-05) | **Đạt** | Mặc định `off` trong compose và cả hai `env*.example`. `off` = 204, không logger thứ hai, không tạo tệp (CI). Giá trị lạ ⇒ Caddy không adapt, và cả `deploy-landing.sh` lẫn `landing-events.sh` chặn trước. `on` chỉ khi `APP_ENV=production`. |
| Chặn bật khi chưa đăng nhãn (R5-05) | **Đạt** | `landing-events.sh on` kiểm trên container **đang chạy**: 5 trang privacy, mỗi trang đúng một thẻ nhãn, cùng nhãn V; câu C1 en/vi; dòng chân trang en. Rồi đọc DB bằng `ottimo_readonly` + dòng gác: dòng hiện hành của cả 5 ngôn ngữ có đúng nhãn V **và** đúng sha256 của trang đang phục vụ. Vì câu C1 chỉ có từ nhãn `2026-12-08`, kiểm này tương đương "nhãn `2026-12-08` (hoặc mới hơn) đã đăng". Smoke hỏng ⇒ tự về `off`; giờ POST thử được ghi. Quay lui: `--rollback` bị từ chối khi đang `on`. Xem thêm S1, S3. |
| Deploy guard (FELP-01, FELP-S3) | **Đạt** | Image có tệp JS chứa `/e/1/` ⇒ Caddyfile **đang mount** phải có regex `^/e/1/…$` trùng `regex.jq(allowlist)`, có 2 snippet, dòng `import`, đúng một `log_name events`. Chạy cả với `--rollback` và `--check-only`. Đọc image bằng `--network none --cap-drop ALL --read-only --user 65534`. `track.test.ts` đã đổi `it.skipIf` thành `it` + `expect(...length).toBeGreaterThan(0)`. Test 10/10. |
| Sao lưu | **Đạt** | Log thô **không** vào bản sao lưu: volume `landing-events` không nằm trong `backup.sh`. Chỉ thêm `landing-daily-<stamp>.tar.age` gồm đúng 3 tệp tổng (CSV số, cờ, danh sách ngày đã cộng), mã hóa `age`, có sha256, theo luật giữ hiện có. Test ca 5 kiểm không lọt tệp tạm. |
| Wrapper nhân khẩu học (R5-02) | **Đạt** | Kiểm tham số bằng regex trước (mã cơ sở, tháng, ≤ 24 tháng, một `basis`). Hai phiên, cả hai `PGOPTIONS -c default_transaction_read_only=on -c role=ottimo_readonly`, `psql -X -q -v ON_ERROR_STOP=1`, tham số qua `-v` (psql tự đặt nháy). Dòng gác `psql_ro` ở cả hai phiên + `has_table_privilege` 5 bảng. Lỗi SQL ⇒ không in đầu ra psql (stderr gộp vào biến, không in). Mọi dòng phải khớp `tháng|basis đã hỏi|chiều đã biết|giá trị [A-Za-z0-9_:<+.-]{1,48}|số hoặc <3`, sai một dòng ⇒ giữ lại toàn bộ. Chỉ stdout: không tệp tạm, không `logger`, không `state/`. Ghim SHA: bắt buộc trên production, có tệp thì luôn so. `PN_TEST_DC` bị từ chối trên production. |
| SQL nhân khẩu học (R5-01, R5-03) | **Đạt** | Bản DATA `7ff88b32` (không đổi trong PR). Gộp `other_small` đúng đoạn SEC đề xuất; một `basis` mỗi lần chạy; `website_source` chỉ khi `direct:website` hiện riêng; nhóm tuổi chỉ khi `crm_consent = 'granted'`; loại người < 16 tuổi ở mọi chiều; dòng gác "đúng một cơ sở + tham số" bằng chia 0 trong `\gset` (không in gì). `crm_consent` là `NOT NULL` (migration 0004) nên `<> 'granted'` không lọt NULL. `direct_sub_source` bị CHECK giới hạn hằng số (0086). |

## 4. SHA-256 SEC ghim (R5-02, mục 5 dòng 17)

SEC đã đọc toàn bộ hai tệp ở các phiên bản dưới đây và chấp nhận chúng:

| Tệp | Phiên bản | SHA-256 |
|---|---|---|
| `product/infra/server/guest-demographics-monthly.sql` | `main` @ `7ff88b32` (giống hệt ở `a6bd8839`) | `1ef0a605a4247f5b7f7baefd4b6b989257563347852d82a28e9035c20e4b5962` |
| `product/infra/server/bin/guest-demographics.sh` | PR #209 @ `a6bd8839` | `bd55b0ea24a2f3c6cc0cbbabc40815d6edda727a2cf35ca132e5e13ac8d5c3ef` |

- SEC đã ghi tệp `product/infra/server/guest-demographics.sha256` theo đúng định dạng `sha256sum` mà wrapper đọc (2 dòng chú thích `#` + 2 dòng hash). SEC đã chạy thử: wrapper nhận tệp ghim và đi tiếp tới bước DB.
- Tệp ghim nằm trong checkout chung. ORC commit nó **cùng với hoặc sau** wrapper của PR #209. Nếu commit lên `main` trước khi PR gộp thì không sao: chưa có wrapper đọc nó.
- Sửa bất kỳ byte nào của hai tệp (kể cả S2 dưới đây) ⇒ wrapper từ chối, SEC phải review lại và ghim lại.

## 5. Thẻ feedback

### FB-R5-SEC-OPS209-01
- Mức độ: Major
- Vị trí: `product/infra/server/bin/landing-events-daily.sh` (dòng `[ "$(envval LANDING_EVENTS)" = "on" ] || { … exit 0; }`); `bin/landing-events.sh off`; `README.md` 12.4 "Quay lui" bước 3–4; báo cáo OPS 23.4 (AC5 chưa làm)
- Vấn đề:
  - Việc xóa log thô dựa vào 2 thứ: logger `events` của Caddy (`roll_keep_for`, chỉ chạy khi xoay tệp) và script cộng ngày.
  - Sau `landing-events.sh off`, Caddy không còn logger `events` (snippet `off`), và script cộng thấy `off` thì thoát 0 ngay. Volume `landing-events` vẫn được mount và giữ nguyên `events.log` cùng các tệp xoay.
  - ⇒ Từ lúc `off`, **không còn gì xóa log thô**. Tệp nằm đó vô thời hạn, tới khi có người bật lại. Runbook bước 4 ("Log thô còn lại tự hết hạn sau tối đa 7 ngày") vì vậy không đúng.
  - Không có kiểm "không có log thô > 7 ngày" trong `ops-check.sh` (AC5), nên không ai biết.
- Vì sao quan trọng: thời hạn ≤ 7 ngày cho log thô là điều kiện SEC đặt từ R3 (thẻ 06, mục 5 dòng 6). Log thô là dữ liệu chi tiết nhất của việc đếm (từng tín hiệu, theo giờ). `off` lại chính là bước quay lui chuẩn, nên tình huống này sẽ xảy ra.
- Đề xuất sửa (OPS):
  1. `landing-events-daily.sh`: khi `LANDING_EVENTS` không phải `on` mà volume vẫn còn tệp, **không thoát ngay**. Cộng các ngày chưa cộng còn trong tệp (như khi `on`), rồi xóa theo bước 6. Chỉ thoát 0 sớm khi thư mục rỗng.
  2. Thêm trần cứng mỗi lần chạy, cả khi `on` lẫn `off`: trong container, xóa mọi tệp `events*` có mtime cũ hơn 7 ngày (`find /data/events -type f -name 'events*' -mmin +10080 -delete`). Khi `off`, `events.log` không còn được ghi, nên mtime là lần ghi cuối, và trần này áp được cho cả tệp sống.
  3. `landing-events.sh off`: in nhắc "timer phải giữ enabled tới khi `/data/events` rỗng". Runbook 12.4 "Quay lui" bước 3: **không** tắt timer khi volume còn tệp. Sửa bước 4 cho đúng.
  4. `ops-check.sh` (AC5): báo lỗi khi có tệp trong `/data/events` cũ hơn 7 ngày (theo mtime), hoặc khi `LANDING_EVENTS=off` mà volume còn tệp quá 48 giờ.
  5. Test: `off` + tệp cũ 8 ngày ⇒ bị xóa; `off` + ngày chưa cộng ⇒ được cộng rồi mới xóa.
- Trạng thái: Open (phải đóng trước runbook 12.4 bước 4 "on")

### FB-R5-SEC-OPS209-02
- Mức độ: Major
- Vị trí: `landing-events-daily.sh` bước 6, mẫu tên `^events-[0-9]{4}-…\.[0-9]{3}\.log(\.gz)?$`; `test/landing-events-daily.test.sh` dòng 85–97 (tên tệp giả)
- Vấn đề:
  - Caddy v2.11.7 trong ảnh đang ghim đặt tên tệp xoay có thêm lý do xoay: SEC chạy thật ra `events-2026-12-07T18-36-41.160-size.log.gz`. Xoay theo `roll_interval` sẽ có đuôi tương tự (nhiều khả năng `-time`).
  - Mẫu tên của script không có đuôi đó ⇒ bước 6 **không bao giờ xóa** tệp xoay thật nào. Việc xóa sớm sau khi cộng (R3-06, B1 bước 6) không chạy. Chỉ còn `roll_keep_for`, mà trần này lại không có hiệu lực khi `off` (thẻ 01).
  - Test xanh vì dựng tệp bằng tên giả không có đuôi, không phải tên Caddy thật sinh ra.
  - Phần đọc không bị ảnh hưởng: glob `events-*.log.gz` vẫn khớp, nên số đếm vẫn đúng.
- Vì sao quan trọng: điều kiện gộp mục 5 dòng 6 ("xóa file đã xoay sau khi cộng xong") nhìn thì đạt nhưng thực tế không chạy, và không có cảnh báo nào.
- Đề xuất sửa (OPS):
  - Mẫu tên chấp nhận đuôi lý do: `^events-[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}-[0-9]{2}-[0-9]{2}\.[0-9]{3}(-[a-z]+)?\.log(\.gz)?$`.
  - Test dùng tên thật (`…-size.log.gz`, `…-time.log.gz`).
  - Thêm một ca trong `check-caddy-landing.sh`: chạy một bản Caddyfile chỉ đổi `roll_size 1MiB`, bắn khoảng 5.000 tín hiệu (`curl --parallel`, chưa tới 1 giây trên máy SEC), rồi chứng minh 2 điều trên tệp xoay **thật**: `aggregate.jq` đếm đủ, và mẫu tên của script khớp. Nhờ vậy, lần nâng digest Caddy sau mà đổi cách đặt tên thì CI đỏ.
- Trạng thái: Open (phải đóng trước runbook 12.4 bước 4 "on")

### FB-R5-SEC-OPS209-03
- Mức độ: Minor
- Vị trí: tệp `/data/events/*` (tên tệp xoay, mtime của `events.log`)
- Vấn đề:
  - Nội dung dòng chỉ có giờ. Nhưng tên tệp xoay mang mốc tới phần nghìn giây của lúc xoay, tức lúc ghi một tín hiệu cụ thể. mtime của `events.log` mang mốc lần ghi cuối.
  - Ghép mốc này với log `main` (IP /24, mốc phần nghìn giây của `GET` trang) có thể nối **một** tín hiệu mỗi lần xoay với một dải /24.
- Vì sao quan trọng: cùng loại rủi ro còn lại SEC đã chấp nhận ở review đặc tả mục 2.2, nhưng chi tiết hơn "tới giờ" một chút, cho đúng 1 dòng mỗi lần xoay.
- Đề xuất: **SEC chấp nhận rủi ro còn lại.** Lý do: chỉ 1 dòng/lần xoay; tệp `0600` trong volume của container; ≤ 7 ngày (sau khi đóng 01, 02); không vào bản sao lưu; chỉ OPS đọc được. Yêu cầu duy nhất: `landing-events.sh status` và báo cáo OPS không in tên tệp xoay kèm giờ ra chat hay repo. Chỉ in số tệp, dung lượng và **ngày** của tệp cũ nhất. Runbook 12.4 bước 6 hiện ghi "`status` liệt kê tên tệp có mốc giờ": sửa theo.
- Trạng thái: Open

### FB-R5-SEC-OPS209-04
- Mức độ: Minor
- Vị trí: báo cáo OPS 23.4 ("4 test mới chưa có bước trong `ci.yml`")
- Vấn đề: `deploy-landing-route.test.sh` (deploy guard của FELP-01), `landing-events-switch.test.sh` (máy chặn của R5-05), `landing-events-daily.test.sh` và `guest-demographics.test.sh` chỉ chạy trên máy OPS. Sau này có người sửa `deploy-landing.sh` hay wrapper làm hỏng guard thì CI vẫn xanh.
- Vì sao quan trọng: SEC đã yêu cầu "chặn bằng máy, không chỉ bằng runbook". Máy chặn mà không có test trong CI thì có thể hỏng âm thầm.
- Đề xuất: ORC xin INV OK sửa `ci.yml` cùng lượt trình kế tiếp (OPS nói sửa CI cần INV OK), rồi OPS thêm 4 bước. Trong lúc chờ: mọi PR chạm `deploy-landing.sh`, `landing-events*.sh`, `guest-demographics*` phải dán kết quả 4 test vào PR. SEC không duyệt PR thiếu phần này.
- Trạng thái: Open

### FB-R5-SEC-OPS209-S1
- Mức độ: Suggestion
- Vị trí: `landing-events.sh` kiểm (b); `deploy-landing.sh` `events_check`
- Vấn đề: chỉ tìm câu C1 trên trang en và vi. Trang ko/zh/ru được kiểm gián tiếp qua (d) (đúng byte đã đăng) và qua test `dist` của FE-LP.
- Đề xuất (OPS, lượt sau): tìm thêm chuỗi C1 KO/ZH/RU, lấy nguyên văn từ `counting.fixture.ts` của FE-LP. Không cần làm trước khi bật.
- Trạng thái: Open

### FB-R5-SEC-OPS209-S2
- Mức độ: Suggestion
- Vị trí: `guest-demographics-monthly.sql`, CASE `age_band`
- Vấn đề: `g.crm_consent <> 'granted'` chỉ an toàn vì cột là `NOT NULL`. Nếu sau này cột được phép NULL, hồ sơ NULL sẽ được tính tuổi.
- Đề xuất (DATA): ở lần sửa SQL kế tiếp, viết `g.crm_consent IS DISTINCT FROM 'granted'`. **Không** sửa riêng chỉ vì việc này, vì sửa SQL thì phải ghim lại SHA.
- Trạng thái: Open

### FB-R5-SEC-OPS209-S3
- Mức độ: Suggestion
- Vị trí: `deploy-landing.sh` `events_check`; `.env` (sửa tay `LANDING_EVENTS=on`)
- Vấn đề:
  - Khi đang `on`, deploy image mới chỉ kiểm image có câu đếm, không kiểm (d) "nhãn đang phục vụ = nhãn đã đăng".
  - Ai sửa tay `.env` thành `on` rồi chạy `deploy-landing.sh` thì đi vòng qua kiểm (d).
  - Cả hai trường hợp, trang vẫn có câu C1, nên chiều sai vẫn là chiều an toàn.
- Đề xuất (OPS, lượt sau): sau khi deploy xong mà đang `on`, gọi `landing-events.sh on --check-only`. Thất bại thì cảnh báo `ottimo-alert`, không tự tắt.
- Trạng thái: Open

## 6. Dòng decision-log SEC đề nghị ORC ghi khi commit

- 08/12 – SEC review OPS PR #209 @ `a6bd8839`: **Đạt có điều kiện** (0 Blocker, 2 Major, 2 Minor, 3 Suggestion).
  - Được gộp (cùng hoặc trước #207) và gắn tag `landing-v*` với `LANDING_EVENTS=off`. **Chưa được** chạy `landing-events.sh on` trên production tới khi đóng OPS209-01, 02 (thời hạn 7 ngày của log thô, kể cả sau `off`; xóa tệp xoay thật).
  - SEC chấp nhận rủi ro còn lại OPS209-03 (mốc thời gian trong tên tệp xoay/mtime, 1 dòng mỗi lần xoay).
  - **SEC ghim SHA-256** cho báo cáo nhân khẩu học: SQL `1ef0a605…4b5962` (`7ff88b32`), wrapper `bd55b0ea…c3ef` (PR #209 @ `a6bd8839`), trong `product/infra/server/guest-demographics.sha256`. Mỗi lần chạy production cần INV cho phép trong chat. Đầu ra chỉ trình INV, repo chỉ ghi "đã chạy, ngày, khoảng tháng, basis, EXIT".

## 7. Điểm làm tốt nên giữ

- Mọi điều kiện của SEC đều có máy chặn và có test chạy trên Caddy thật / Postgres thật, không chỉ test đọc cấu hình. Ca `orig_uri` cho `%`/`..` và ca "Go giấu Transfer-Encoding" là chỗ dễ bỏ sót; OPS đã tự tìm ra.
- Lệnh `on` đối chiếu sha256 trang đang phục vụ với dòng đã đăng trong DB. Chặt hơn yêu cầu R5-05 (SEC chỉ đòi so nhãn).
- Deploy guard đọc image bằng container không mạng, không quyền. Nó dùng `regex.jq`, có CI chứng minh trùng `track-regex.mjs`, nên máy chủ không cần node.
- Wrapper giữ lại toàn bộ đầu ra khi có một dòng sai dạng. Đây là lớp chặn cuối, phòng trường hợp SQL sau này lỡ in một cột định danh.

## Lượt 2 – 08/12/2026 (delta `a6bd8839..065dcb9e`)

- Đối tượng: PR #209 @ `065dcb9e` (đã gộp #207 @ `1cb41aa0` và `main` @ `3f8dfa92`). Phản hồi OPS: báo cáo OPS mục 23.4–23.5.
- SEC chạy lại trên bản `065dcb9e` (worktree tạm, máy SEC, macOS): `landing-events-daily.test.sh` 38/38, `landing-events-switch.test.sh` 21/21, `deploy-landing-route.test.sh` 12/12, `check-caddy-landing.sh` 131 ok / 0 FAIL (gồm 7 fixture allowlist và ca xoay tệp thật: 1 tệp xoay khớp `ROLLED_RE`, `aggregate.jq` đếm 6.000/6.000, 0 dòng lỗi).

### L2.1 Thẻ của lượt 1

| Thẻ | Kết quả | Căn cứ |
|---|---|---|
| OPS209-01 (Major) log thô sau `off` | **Đóng** | `landing-events-daily.sh` không còn thoát sớm khi `off`: cộng các ngày còn trong tệp mà chưa "done" (không ghi ngày 0), xóa tệp đã cộng, kể cả `events.log` khi `off`. Bước 7: trần cứng `find … -name 'events*' -mmin +10080 -delete` mỗi lần chạy, cả `on` lẫn `off` (khi `on` chỉ trừ `events.log` đang mở). `ops-check.sh landing_events` (AC5): FAIL khi có tệp > 7 ngày, hoặc `off` mà còn tệp > 48 giờ. `landing-events.sh off` nhắc giữ timer. Unit/timer và runbook 12.4 "Quay lui" bước 3–4 đã sửa đúng. Test có ca `off` + ngày chưa cộng, `off` + tệp 8 ngày (cả tệp có dòng không đọc được giờ). |
| OPS209-02 (Major) tên tệp xoay thật | **Đóng** | `ROLLED_RE` nhận đuôi `(-[a-z]+)?`; test dùng tên `-size.log`, `-time.log.gz`. `check-caddy-landing.sh` mục 9 đọc `ROLLED_RE` từ chính script và so với tệp Caddy (digest đang ghim) xoay thật, nên lần nâng digest đổi cách đặt tên sẽ làm CI đỏ. Ghi chú: ca thật chỉ sinh đuôi `-size`; đuôi `-time` mới chứng minh bằng tên giả. Mẫu nhận mọi đuôi chữ thường nên SEC chấp nhận. |
| OPS209-03 (Minor) tên tệp có mốc giờ | **Đóng** | `status`/`off` chỉ in số tệp, dung lượng, **ngày** của tệp cũ nhất (`events_summary`). Script cộng ngày, `ops-check` và ca CI xoay thật chỉ in số. Test `noname` kiểm đầu ra không có `events-20…`. Runbook bước 6 đã sửa. Rủi ro còn lại vẫn được SEC chấp nhận như lượt 1. |
| OPS209-04 (Minor) test trong CI | **Đóng** | Xem L2.2. |
| S1, S3 (Suggestion) | Để sau | OPS ghi ở 23.4. Không chặn. |
| S2 (Suggestion, DATA) | Để sau | Đúng dặn: không sửa SQL chỉ vì việc này. |

### L2.2 `ci.yml` (INV OK sửa ngày 08/12)

- Diff chỉ gồm: 4 bước `run: bash product/infra/server/test/…` mới trong job `infra-scripts` (`guest-demographics`, `landing-events-daily`, `landing-events-switch`, `deploy-landing-route`) và 5 tệp thêm vào danh sách shellcheck.
- **Không** đổi `permissions`, `secrets`, `env`, trigger, timeout, `release.yml`, cấu hình hay bước gitleaks. Trong khoảng `a6bd8839..065dcb9e` không có tệp `.github/` nào khác đổi.
- `guest-demographics.test.sh` dùng `lib-devdb.sh`: Postgres dùng-xong-bỏ, mật khẩu sinh lúc chạy, không đọc secret của repo.
- **Đạt.**

### L2.3 FE-LP `1cb41aa0` (thẻ SEC FELP-S1, S2)

- S1: chú thích `VISIT_COUNTING` (`src/lib/booking-request.ts`) nay ghi đúng: `data-track` có trong mọi bản build; chỉ module đếm và dòng `footer.counting` đi theo bản có trang quyền riêng tư. **Đóng.**
- S2: `checkTracking` (`scripts/dist-checks.mjs`) đòi tệp được miễn có đúng 1 `sendBeacon(`, nhiều nhất 1 `fetch(`, không có chuỗi URL tuyệt đối hay `//` đứng đầu chuỗi. FE-LP báo đã thử chèn beacon thứ hai và check báo lỗi; unit + dist 402 pass, Playwright 173 pass. **Đóng.**
- Câu C1, dòng chân trang và nhãn `2026-12-08` không đổi, nên duyệt chữ ngày 08/12 vẫn còn hiệu lực.

### L2.4 Ghim SHA-256 báo cáo nhân khẩu học

- Ở `065dcb9e`: `guest-demographics-monthly.sql` = `1ef0a605…4b5962`, `bin/guest-demographics.sh` = `bd55b0ea…c3ef`. Trùng ghim. `guest-demographics.sha256` trùng cả hai.
- Hai tệp không đổi trong khoảng delta. **Ghim vẫn hiệu lực.**

### L2.5 Phát hiện mới

#### FB-R5-SEC-OPS209-S4
- Mức độ: Suggestion
- Vị trí: `landing-events-daily.sh` bước 7 (`! -name events.log` khi `on`); `ops-check.sh landing_events` (`keep_live`)
- Vấn đề: khi `on` mà 7 ngày liền không có tín hiệu nào, Caddy không xoay `events.log`, nên tệp có thể giữ dòng cũ hơn 7 ngày. `ops-check` cũng bỏ qua `events.log` khi `on`, nên không báo. OPS đã ghi đây là giả định ở 23.5.
- Vì sao chấp nhận: cần cả tuần không có lượt xem nào; các dòng đó đã được cộng mỗi ngày; tệp `0600` trong volume, không vào backup.
- Đề xuất (OPS, lượt sau): khi `on`, nếu `events.log` có mtime > 7 ngày và mọi ngày trong tệp đã "done", làm rỗng tệp (`: > events.log`). Caddy mở tệp ở chế độ append nên vẫn ghi tiếp đúng. Không cần làm trước khi bật.
- Trạng thái: Open

### L2.6 Kết luận lượt 2

- **Đạt** (0 Blocker, 0 Major, 0 Minor mở; Suggestion mở: S1, S2, S3, S4).
- **`landing-events.sh on` trên production: được phép**, sau khi QA trên staging đạt (staging luôn `off`) và đủ điều kiện trước của runbook 12.4. Cụ thể: INV OK production; bundle `infra/` của staging và production đã làm mới; nhãn `2026-12-08` đã đăng bằng `publish-privacy-notice.sh --apply`; volume do image mới tạo (điều kiện f).
- Từ bước 5, timer `ottimo-landing-events@ottimo-prod.timer` phải **luôn enabled**, kể cả sau `off`, cho tới khi `status` báo `events files: none`.
- Mỗi lần chạy báo cáo nhân khẩu học trên production vẫn cần INV cho phép trong chat. Sửa bất kỳ byte nào của SQL hoặc wrapper thì SEC phải review và ghim lại.

Dòng decision-log SEC đề nghị ORC ghi:
- 08/12 – SEC review lượt 2 OPS PR #209 @ `065dcb9e`: **Đạt**. Đóng OPS209-01..04, FELP-S1/S2. Ghim SHA `1ef0a605…` / `bd55b0ea…` còn hiệu lực. `ci.yml` chỉ thêm bước. Cho phép `landing-events.sh on` trên production sau QA staging và các điều kiện runbook 12.4; timer cộng ngày luôn bật tới khi `/data/events` rỗng.
