# SEC review – OPS "FB-INV-014: tóm tắt tuần + đếm yêu cầu website theo ngày" (ARC 209-07 phần còn lại, QC P1)

- Người review: SEC | Ngày: 08/12/2026 | Round 5 – Bước Review.
- Đối tượng: nhánh `r5-landing-weekly` @ `59fd4479`, diff `origin/main...HEAD` (11 tệp). Báo cáo OPS mục 23.9 (`rounds/round-05/outputs/OPS/report.md`).
- Đối chiếu:
  - `rounds/round-05/fb-inv-014/DATA-spec.md` B2, B3, E2 việc 5–6, AC7;
  - `rounds/round-05/reviews/SEC-on-fb-inv-014-spec.md` (R5-05, mục 5 dòng 11);
  - `rounds/round-05/reviews/SEC-on-ops-pr-209.md` (OPS209-03, tên tệp xoay);
  - `rounds/round-03/reviews/SEC-on-web-analytics.md` (R3-S2 email chỉ số tổng, R3-07 chỉ production).
- Tệp này không chứa dữ liệu khách, địa chỉ email thật, IP hay số liệu production.

## 1. Kết luận

**ĐẠT.** Blocker: 0. Major: 0. Minor: 0. Suggestion: 4.

| Phần | Kết quả |
|---|---|
| Gộp nhánh `r5-landing-weekly` | **Được gộp.** |
| Cài timer `ottimo-landing-events-weekly@ottimo-prod.timer` trên production trước 14/12 | **Được**, theo README 12.4 "Tóm tắt tuần". Không cần INV cho phép từng lần như báo cáo nhân khẩu học: đầu ra chỉ là số tổng ẩn danh và một số đếm. |
| Giả định lọc `erased_on_request` + `spam` | **Chấp nhận** về quyền riêng tư và độ đúng (mục 3, S2). |
| ESC mới | Không có. |

## 2. SEC đã tự kiểm gì

- Đọc toàn bộ 5 tệp mã mới, 2 unit systemd, diff `ci.yml` và README 12.4.
- Chạy `bash product/infra/server/test/landing-events-weekly.test.sh` trên máy SEC (Docker, DB dev thật từ image production, 75 migration, có `node`): **48 ok, 0 failed**, không ca nào SKIP. Gồm ranh giới ngày VN ở DB, dòng gác `ro-bad` với phiên superuser, refusal staging và biến test trên `/opt/ottimo-prod`, đường gửi mail không có địa chỉ trong argv/stdin, `weekly-mail.mjs` với stub.
- Đối chiếu mã nguồn liên quan ngoài diff:
  - `integrations/notification/smtp.ts`: transport `logger: false`, `debug: false`, `disableFileAccess`, `disableUrlAccess`, TLS bắt buộc; `mapSmtpError` chỉ trả mã, không trả nguyên văn phản hồi máy chủ thư.
  - `integrations/common/env-credential-provider.ts`, `smtpConfigFromCredentials`: thông báo lỗi chỉ có tên biến, không có giá trị.
  - `services/api/.../website-requests.service.ts`: WR8 `erase` chỉ được từ `declined` hoặc `spam`; đặt `decline_reason_code = 'erased_on_request'`, xóa cột PII, giữ `created_at`.
  - `infra/docker-compose.prod.yml`: container (kể cả container `run` dùng một lần) ghi stdout/stderr vào journald 90 ngày, cùng gia cố `read_only`, `cap_drop: ALL`, `no-new-privileges`.
- `.github/`: chỉ `ci.yml` đổi, đúng 2 chỗ (thêm tệp test vào danh sách shellcheck; một step `run: bash …weekly.test.sh`). Không đổi `permissions`, `secrets`, trigger, gitleaks, `release.yml`.

SHA-256 tham khảo của bản SEC đã đọc (không phải ghim bắt buộc, xem mục 3 dòng "Ghim SHA"):
- `product/infra/server/bin/website-requests-daily.sh` @ `59fd4479`: `164b30eba050e9eb58cb327f9335b11030ede5e340091b9ae7d4cfab4e0558d6`
- `product/infra/server/website-requests-daily.sql` @ `59fd4479`: `d71e72ad4c637dc59371ca927938c267b8be5767ba95a4bf6df7f784bb33c160`

## 3. Đối chiếu từng điểm ORC hỏi

| Điểm | Kết quả | Ghi chú |
|---|---|---|
| DB: role, READ ONLY, `psql -X` | **Đạt** | `PGOPTIONS "-c default_transaction_read_only=on -c role=ottimo_readonly"`, `psql -X -q -v ON_ERROR_STOP=1`. SQL tự mở `BEGIN TRANSACTION READ ONLY` + `ROLLBACK`, `statement_timeout 30s`, `lock_timeout 5s`. Cùng khuôn wrapper nhân khẩu học SEC đã chấp nhận. |
| Dòng gác | **Đạt** | Hai dòng đầu bắt buộc đúng `ro-ok` (`current_user = ottimo_readonly`, `transaction_read_only = on`, `rolbypassrls AND NOT rolsuper`) và `priv-ok` (`has_table_privilege` SELECT trên `website_booking_request`, `property`). Sai ⇒ không in gì. Test W7 chứng minh phiên superuser ra `ro-bad`. |
| Chỉ `count(*)` | **Đạt** | SQL chỉ chọn `to_char(ngày)` và `count(*)`; không cột nào của dòng `website_booking_request`. Lớp chặn cuối: mọi dòng phải khớp `^20\d{2}-\d{2}-\d{2}\|(0\|[1-9]\d{0,6})$` và số dòng = số ngày, sai một dòng ⇒ giữ lại toàn bộ. Nếu sau này ai đó sửa SQL lỡ chọn một cột thì wrapper vẫn chặn. stderr của psql gộp vào biến và không bao giờ in. Script tuần còn cộng dồn thành **một** số cho cả tuần trước khi đưa vào văn bản. |
| Tham số `psql -v` | **Đạt** | Kiểm regex trước (`^[A-Z0-9]{2,8}$`, ngày thật, `to ≥ from`, ≤ 62 ngày). Truyền vào `sh -c` dưới dạng tham số vị trí `$1…$3` (không ghép chuỗi lệnh), vào psql bằng `-v`, dùng `:'var'` (psql tự đặt nháy). SQL kiểm lại lần hai (đúng một cơ sở, ngày, ≤ 62 ngày) bằng chia 0 trong `\gset`, không in gì. Không có đường injection shell hay SQL. Postgres ghim `log_statement=none`, `log_parameter_max_length=0` nên tham số không vào log (mà cũng không phải dữ liệu khách). |
| Ghim SHA | **Không cần** | Khác báo cáo nhân khẩu học (đọc chiều dữ liệu khách), truy vấn này chỉ đếm, và lớp chặn dạng dòng đủ giữ bất biến "chỉ có số". SHA ở mục 2 chỉ để tham khảo. |
| Hook test `PN_TEST_DC`, `LE_TEST_DC`, `LE_TEST_TODAY` | **Đạt** | Cả hai script từ chối (thoát 2) khi `OTTIMO_HOME` có tên `ottimo-prod` hoặc `.ottimo-home` = `production`. Unit đặt cứng `OTTIMO_HOME=/opt/ottimo-prod`, không đặt biến test nào. Test R5 chứng minh. Các hook chỉ thay đường chạy `docker compose` hoặc ngày hôm nay: chỉ ảnh hưởng độ đúng, không mở đường đọc dữ liệu. Người đặt được biến môi trường cho user `ottimo` đã có quyền docker (tương đương root), nên không phải ranh giới bảo mật. Có một điểm làm chặt hơn: S1. |
| Lọc smoke: `erased_on_request` + `spam` | **Chấp nhận** | Quyền riêng tư: lọc chỉ làm số **nhỏ đi**, không đọc thêm cột nào; dòng đã xóa vẫn chỉ đóng góp vào một số đếm nếu có tính. Không có hướng nào làm lộ dữ liệu. Độ đúng: WR8 chỉ xóa được từ `declined`/`spam`, nên dòng bị loại luôn là yêu cầu đã bị từ chối hoặc rác, không bao giờ là yêu cầu đã chuyển thành đặt phòng. Sai số tối đa là vài yêu cầu thật bị từ chối rồi khách xin xóa, rất hiếm với 10 căn. `spam` không phải "yêu cầu nhận" theo nghĩa B3. Đề nghị DATA ghi định nghĩa: S2. |
| Gửi mail: người nhận | **Đạt** | `to = EMAIL_FROM` đọc trong container worker; không đến từ argv hay stdin, không in ra (test E3, M2). Đúng R3-S2: hộp thư chung trên tên miền OTTIMO, SMTP relay và secret sẵn có (`EMAIL_SMTP_PASSWORD_FILE` ở `/run/secrets`). |
| Gửi mail: argv, stdin, log | **Đạt** | argv của `docker compose run` chỉ chứa mã nguồn `weekly-mail.mjs` (có trong repo, không có bí mật). Nội dung qua stdin dạng JSON, giới hạn 64 KiB, không bao giờ in lại. Chương trình in đúng một dòng `weekly-mail: sent \| failed (<mã>)`. Script lọc lại bằng regex chặt trước khi đưa vào log. Container `--rm`. Dòng này vào journald (driver của compose), nhưng chỉ có mã. stderr phía client bị bỏ (`2>/dev/null`), nhưng stderr của container vẫn vào journald. Đường lỗi khởi tạo chỉ có tên biến, không có giá trị: S4. |
| Biến môi trường, secret | **Đạt** | Container dùng một lần nhận đúng env và secret của service `worker` như `mail-test.mjs` hiện có. Mật khẩu SMTP đọc từ tệp qua `resolveFileSecrets`, không qua argv. Không thêm biến `.env` mới. Transport tắt `logger` và `debug`, nên không ghi hội thoại SMTP. |
| HTML và header | **Đạt** | Dữ liệu từ CSV đã được kiểm `^[a-z0-9,_-]+$` và đúng 7 cột trước khi vào jq. Mọi dòng HTML vẫn qua `esc` (`& < > "`), tiêu đề cũng thế. Nhãn trong HTML là hằng số. `subject` bị từ chối nếu có `\r`/`\n` (chặn chèn header). Không có `@font-face`, ảnh, liên kết hay URL ngoài, nên email không gọi về máy chủ nào khi mở. |
| Chặn `events-<số>` và `@` | **Đạt** | Kiểm trên toàn bộ JSON (`subject`, `text`, `html`) trước khi in hoặc gửi; trúng ⇒ giữ lại, cảnh báo. Đường smoke chỉ trích **mốc UTC** từ `state/landing-events.log` bằng regex neo hai đầu, không mang dòng log nào vào văn bản. Đóng nốt yêu cầu OPS209-03 cho script tuần. |
| Không lưu bản đã gửi | **Đạt** | Văn bản chỉ nằm trong biến shell; smoke đưa vào jq qua `<(…)` (fd, không tệp). Không ghi `state/`, không tệp tạm. README dặn không dán email hay log vào repo; báo cáo OPS chỉ ghi "đã gửi, ngày, mã thoát". |
| Quyền tệp | **Đạt** | Không tạo tệp. Chỉ đọc 3 tệp tổng (`0600`/`0640` của script ngày) và `landing-events.log`. Unit cài `0644` vào `/etc/systemd/system` như các unit khác. |
| systemd | **Đạt** | `User=ottimo`, `UMask=0077`, `PrivateTmp`, `NoNewPrivileges`, `Nice=10`, `Type=oneshot`; giống hệt unit ngày đã qua review. Timer `Mon 08:00 Asia/Ho_Chi_Minh`, `Persistent=true`. SEC kiểm công thức tuần: chạy bù thứ Ba vẫn ra đúng tuần thứ Hai–Chủ nhật vừa qua; tuần chưa hết thì từ chối. Có thể gia cố thêm: S3. |
| Chỉ production (R3-07) | **Đạt** | Từ chối khi `APP_ENV` khác `production` (test R4). Đếm Desk chạy tay được ở mọi stack, nhưng chỉ ra số. |
| Lỗi DB vẫn gửi | **Đạt** | Dòng 6 ghi "không đọc được", dòng 9 nêu lại, rồi thoát 1 + `ottimo-alert`. Không lộ gì: lý do lỗi không vào văn bản. |

## 4. Thẻ feedback

### FB-R5-SEC-OPSW-S1
- Mức độ: Suggestion
- Vị trí: `bin/landing-events-weekly.sh` và `bin/website-requests-daily.sh`, khối `real_prod`
- Vấn đề: việc nhận ra production dựa vào `OTTIMO_HOME`, mà biến này lấy từ môi trường nếu có. Chạy `/opt/ottimo-prod/infra/server/bin/…` với `OTTIMO_HOME` trỏ chỗ khác thì hook test không bị chặn.
- Vì sao quan trọng: không phải lỗ hổng (người làm được thế đã có quyền docker). Chỉ là chống dùng nhầm.
- Đề xuất: đặt `real_prod=1` thêm khi đường dẫn của chính script (`$here`) nằm dưới `/opt/ottimo-prod/`. Áp cho cả các script cùng khuôn (`guest-demographics.sh`) ở lần sửa kế, **không** sửa riêng wrapper đã ghim SHA chỉ vì việc này.
- Trạng thái: Open (không chặn)

### FB-R5-SEC-OPSW-S2
- Mức độ: Suggestion
- Vị trí: `website-requests-daily.sql` (bộ lọc); `product/docs/metrics-definitions.md`
- Vấn đề: "Yêu cầu nhận trong Desk" giờ có nghĩa là "không tính `spam` và yêu cầu đã xóa theo yêu cầu (WR8)". Định nghĩa này mới nằm trong chú thích SQL và báo cáo OPS.
- Vì sao quan trọng: người đọc số sau này (DATA, INV) cần biết vì sao số có thể thấp hơn danh sách trong Desk một chút.
- Đề xuất (DATA): ghi định nghĩa vào `metrics-definitions.md` cùng lúc W-12, W-13. Không đổi SQL.
- Trạng thái: Open (không chặn)

### FB-R5-SEC-OPSW-S3
- Mức độ: Suggestion
- Vị trí: `systemd/ottimo-landing-events-weekly@.service` (và unit ngày)
- Vấn đề: script tuần không ghi tệp nào, nhưng unit chưa khóa hệ thống tệp.
- Vì sao quan trọng: thêm một lớp phòng thủ, rẻ.
- Đề xuất (OPS, round sau, cho cả hai unit cùng lúc): thử `ProtectSystem=strict`, `ProtectHome=read-only`, `ProtectKernelTunables=yes`, `RestrictSUIDSGID=yes`. Kiểm trên staging rằng docker CLI và `logger` vẫn chạy. Unit ngày cần thêm `ReadWritePaths=` cho `state/`.
- Trạng thái: Open (không chặn)

### FB-R5-SEC-OPSW-S4
- Mức độ: Suggestion
- Vị trí: `landing-events/weekly-mail.mjs`, đoạn trước `try` (đọc credential, dựng transport)
- Vấn đề: lỗi ở đoạn này thành unhandled rejection, Node in stack trace ra stderr của container, mà stderr đó vào journald 90 ngày. SEC đã kiểm: thông báo lỗi chỉ có tên biến, không có giá trị hay địa chỉ. Hiện tại không lộ gì.
- Vì sao quan trọng: giữ bất biến "container chỉ in một dòng đã biết" kể cả khi thư viện đổi thông báo lỗi sau này.
- Đề xuất: bọc đoạn khởi tạo trong `try { … } catch (err) { out(\`failed (${mapSmtpError(err).code})\`, 1) }` hoặc `out('failed (setup)', 1)`.
- Trạng thái: Open (không chặn)

## 5. Điều kiện vận hành (không phải thẻ)

1. Làm mới bundle `infra/` production như README 13.1 **sau khi** gộp nhánh. Cài và bật timer tuần trước thứ Hai 14/12.
2. Chạy kiểm `--week 2026-11-30 --print` (toàn số 0) ngay sau khi cài; từ 14/12 kiểm `--week 2026-12-07 --print`. Đầu ra `--print` chỉ trình INV qua chat; không commit, không lưu Drive.
3. Báo cáo OPS/QC chỉ ghi "đã gửi, ngày, mã thoát". Không dán email, dòng journal hay địa chỉ hộp thư vào repo.

## 6. Dòng decision-log SEC đề nghị ORC ghi khi commit

- 08/12 – SEC review OPS tóm tắt tuần + đếm yêu cầu website (`r5-landing-weekly` @ `59fd4479`): **Đạt** (0 Blocker, 0 Major, 0 Minor, 4 Suggestion). Chấp nhận lọc `spam` + `erased_on_request` cho "Yêu cầu nhận trong Desk". Đếm Desk không cần ghim SHA (chỉ `count(*)`, lớp chặn dạng dòng). Đóng R3-S2, mục 5 dòng 11 của review đặc tả, và yêu cầu OPS209-03 cho script tuần.

## 7. Điểm làm tốt nên giữ

- Chặn hai lớp cho "chỉ có số": SQL chỉ `count(*)` **và** wrapper giữ lại toàn bộ khi một dòng sai dạng; script tuần còn kiểm lại CSV và quét `events-<số>`/`@` trên cả bản HTML.
- Người nhận không bao giờ rời container worker. Không thêm biến `.env`, không thêm secret.
- Lỗi DB không chặn số web của sáng thứ Hai, nhưng vẫn báo động riêng. Đường lỗi rõ, có test cho từng ca.
- Test chạy DB thật dựng từ image production, gồm ranh giới 16:59:59Z / 17:00:00Z ở cả hai đầu tuần.
