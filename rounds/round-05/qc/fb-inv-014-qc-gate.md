# QC gate – FB-INV-014: đo truy cập ẩn danh ottimo.vn (C+) và báo cáo nhân khẩu học khách

## Lượt 1 – 08/12/2026

- Tác giả: QC | Round 5 – bước **QC** | Phát hành: kênh landing (`landing-v*`) trên `main` hiện tại.
- Ứng viên: `main` @ `54156032` (gồm #207, #208, #209, #211). Staging đang chạy app + landing `sha-2a0aab41764b`.
- Phạm vi:
  - (A) phát hành landing có module đếm;
  - (B) bật `LANDING_EVENTS=on` trên production;
  - (C) chạy `guest-demographics.sh` trên production.
  - Ngoài phạm vi: Desk (#208, react-router 7) – chỉ lên production cùng v1.0.8; xem mục 6.
- QC không commit. ORC ghi quyết định vào `01-decisions/decision-log.md`.

### 1. Quyết định

| Hạng mục | Quyết định |
|---|---|
| (A) Gắn tag `landing-v*` trên `main`, deploy production với `LANDING_EVENTS=off` | **ĐẠT CÓ ĐIỀU KIỆN** (điều kiện T1–T6) |
| (B) Bật đếm `on` trên production | **ĐẠT CÓ ĐIỀU KIỆN** (điều kiện T1–T6, rồi B1–B7; sau khi bật: S1–S8) |
| (C) Báo cáo nhân khẩu học trên production | **ĐẠT CÓ ĐIỀU KIỆN**: mỗi lần chạy cần INV OK trong chat (D1–D4) |

Lý do ngắn:
- 0 P0, 0 P1, 0 P2 thuộc FB-INV-014. Lỗi mới của đợt này chỉ có BUG-R5-018, BUG-R5-019, đều P3 và không thuộc landing.
- Mọi review đã đạt, không còn Blocker/Major mở:
  - SEC spec: ĐCĐK; điều kiện đã thỏa qua #207/#209.
  - SEC #207: ĐCĐK. FELP-01 đã thỏa vì #209 gộp #207 @ `1cb41aa0`.
  - SEC #209 và ARC #209: lượt 2 ĐẠT.
  - ARC #208: ĐẠT.
  - UXD #207: ĐẠT, còn 1 Minor không chặn.
  - CPY: bản chốt; INV chấp nhận rủi ro bản dịch KO/ZH/RU (ESC-053).
- QA staging K2: 9/9 đạt. Còn hở một chỗ: chưa kiểm CSP trong trình duyệt thật (S6 chạy bằng `curl`). Chỗ hở này chuyển thành điều kiện smoke S3.
- Hai việc mở có mốc rõ, không phải lỗi an toàn hay quyền riêng tư: ARC 209-07 (phần còn lại) và ARC 209-12.

### 2. Bảng kiểm

| # | Tiêu chí | Kết quả | Bằng chứng |
|---|---|---|---|
| 1 | Review đủ theo ma trận (SEC, ARC, UXD, CPY) | Đạt | `reviews/SEC-on-fb-inv-014-spec.md`, `SEC-on-fe-lp-pr-207.md`, `SEC-on-ops-pr-209.md` L2.6, `ARC-on-ops-pr-209.md` Lượt 2, `ARC-on-be-pr-208.md`, `UXD-on-fe-lp-pr-207.md`, `CPY-on-fb-inv-014-copy.md` |
| 2 | Không còn Blocker/Major mở | Đạt | ARC 209-01/02/08 Closed; SEC OPS209-01/02 Đóng; FELP-01 thỏa (thứ tự gộp #209 ⊃ #207) |
| 3 | Không còn P0/P1/P2 của FB-INV-014 | Đạt | `qa/bug-list.md`: mới chỉ có BUG-R5-018, BUG-R5-019 (P3, Desk/CI). BUG-R5-003/004 (P1) đã đóng 16/11 |
| 4 | QA staging landing | Đạt, có giới hạn | `qa/fb-inv-014-staging.md` K2.1: S1–S9 9/9. Giới hạn: S5–S9 do **ORC** chạy trên máy chủ, QA không SSH (xem mục 5). S6 chạy bằng `curl`, chưa kiểm CSP trong trình duyệt |
| 5 | Bản tag = bản staging đã kiểm | Đạt (QC tự kiểm) | `git diff 2a0aab41 54156032 -- product/`: chỉ đổi mode `100644 → 100755` của `deploy-landing.sh`, `edge.sh` (#211). Mã landing không đổi |
| 6 | Bit thực thi trong git | Đạt (QC tự kiểm) | `git ls-files -s`: `deploy-landing.sh`, `edge.sh`, `landing-events.sh`, `landing-events-daily.sh`, `guest-demographics.sh` đều `100755` |
| 7 | Chữ thông báo không đổi sau khi SEC duyệt | Đạt (QC tự kiểm) | `git diff 7d4d7acb 54156032 -- product/apps/landing-web/src/content/privacy.ts`: rỗng. Nhãn `2026-12-08` còn hiệu lực |
| 8 | Ghim SHA báo cáo nhân khẩu học | Đạt (QC tự kiểm) | `shasum -a 256` trên `main`: SQL `1ef0a605…4b5962`, wrapper `bd55b0ea…c3ef`, trùng `product/infra/server/guest-demographics.sha256` và SEC L2.4 |
| 9 | CSP landing cho phép beacon cùng origin, không cần sửa | Đạt (đọc cấu hình) | `Caddyfile.landing:193`: `connect-src 'self'`, `script-src 'self'`; SEC #207 mục 2 |
| 10 | Runbook đủ bước bật/quay lui | Đạt | `product/infra/server/README.md` 12.4 (điều kiện trước, 6 bước, quay lui 5 bước), 12.5 |
| 11 | CI xanh trên commit sẽ tag | **Chưa** | Lượt CI `48010719687` của `54156032` đang `queued` lúc QC kiểm. Ba lượt trước trên `main` bị `cancelled`. `release.yml` tự chặn nếu commit chưa có CI xanh → điều kiện T1 |
| 12 | INV OK production | Đạt | Decision-log 08/12: INV cho ORC chạy trên production "sau khi QA và QC đạt" |
| 13 | Desk #208 cho v1.0.8 | Xem mục 6 | |

### 3. Điều kiện

#### 3.1 Trước khi gắn tag (A) – ORC/OPS

- **T1. CI xanh trên commit sẽ tag.** Lượt CI push vào `main` phải xanh, gồm job `infra-scripts` với 4 test mới. Nếu `main` có thêm commit sau `54156032`, chạy `git diff 2a0aab41 <commit tag> -- product/apps/landing-web product/infra`. Chỉ được khác mode bit (#211) hoặc tệp tài liệu. Khác hơn thế thì báo QC kiểm lại.
- **T2. Sao lưu production trước khi đổi gì** (luật INV 08/12):
  - chạy `backup.sh` production, kiểm có bản mới, có sha256;
  - sao lưu bundle `infra/` cũ vào `/root/ottimo-prod-bundles/infra-<giờ>`;
  - sao lưu `.env` vào `state/env.before-events.*`.
- **T3. Làm mới bundle `infra/` production** theo README 12.3 bước 1:
  - `git archive` từ đúng commit sẽ tag; `rsync --checksum --exclude 'server/test/'`;
  - `chmod -R go-w`, rồi `chmod 0755 server/bin/* postgres/init/02-roles.sh`;
  - kiểm bằng `diff -rq`. Phải thấy `deploy-landing.sh` và `edge.sh` là `0755` (lỗi đã gặp trên staging, §23.7);
  - không chạy `bootstrap-vps.sh`.
- **T4.** `.env` production có đúng dòng `LANDING_EVENTS=off`. Ghi bằng khuôn E2 (`cat >`, giữ `ottimo 0600`). `APP_ENV=production`.
- **T5.** Cài unit `ottimo-landing-events@.{service,timer}`, `daemon-reload`, **chưa enable**.
- **T6.** `deploy-landing.sh <tag> --check-only` trên production báo route `/e/1/` = allowlist, exit 0. Không đạt thì dừng, không tag.

#### 3.2 Bật đếm (B) – cùng một phiên, giờ vắng khách

- **B1. Deploy landing** bằng tag `landing-v*` (INV duyệt môi trường `production` trên GitHub), lúc này vẫn `off`.
  - Nếu `landing-events.sh on --check-only` từ chối ở (f) vì volume do image cũ tạo: khi `off` và volume rỗng thì xóa volume, deploy lại cùng tag (ARC 209-03).
  - Từ lúc deploy tới hết B2, form web không nhận yêu cầu. Trang tự chuyển sang khối Zalo/gọi. Vì vậy B1–B2 phải liền nhau.
- **B2. Đăng nhãn `2026-12-08`:**
  - chạy thử `publish-privacy-notice.sh --version 2026-12-08 --property DLT`, rồi chạy `--apply`;
  - phải ra `OK: version 2026-12-08 published (en vi ko zh ru)`.
- **B3.** `landing-events.sh on --property DLT --check-only` đạt đủ (a)–(f).
- **B4. Bật:** `landing-events.sh on --property DLT`.
  - Smoke trong lệnh phải đạt: 204, tệp events tăng 1 dòng, stdout không có `/e/`.
  - Giờ POST thử phải có trong `state/landing-events.log`. DATA trừ 1 lượt `pv,home,en,direct,d` của ngày đó.
- **B5. Bật timer:** `systemctl enable --now ottimo-landing-events@ottimo-prod.timer`. Từ đây timer **luôn bật**, kể cả sau `off`, cho tới khi `status` báo `events files: none`.
- **B6. Ghi báo cáo OPS §23.8.** Chỉ ghi số, ngày, mã thoát. Không ghi tên tệp xoay, IP hay địa chỉ máy chủ.
- **B7. Dừng và quay lui** nếu B2–B5 có bước nào hỏng:
  - `landing-events.sh off` trước, rồi mới `--rollback`;
  - giữ timer tới khi `/data/events` rỗng.

#### 3.3 Smoke ngay sau khi bật (S) – trong cùng phiên

- **S1.** `landing-events.sh status`: `.env` = on, container = on, timer enabled.
- **S2.** Từ máy ngoài, mở `https://ottimo.vn/` và `/vi/` bằng trình duyệt thường, không bật GPC:
  - `events.log` tăng (xem bằng `status`);
  - `journalctl CONTAINER_TAG=<landing> --since -10min | grep -c '"/e/1/'` = 0.
- **S3. Kiểm CSP trong trình duyệt thật** (bù chỗ hở S6 của K2): DevTools Network/Console trên trang chủ en.
  - POST `/e/1/...` trả 204, không thân, không `Set-Cookie`, không cookie gửi đi;
  - **0 lỗi CSP**, 0 request ra domain khác;
  - Application: cookie, localStorage, sessionStorage đều rỗng.
  - Bất kỳ ý nào trượt thì chạy `off` ngay và báo QC/SEC.
- **S4.** Bật GPC (hoặc gửi header `Sec-GPC: 1`): trang vẫn chạy, không có dòng mới trong tệp events.
- **S5.** Form web nhận yêu cầu lại bình thường sau B2: gửi 1 yêu cầu thử, đánh dấu rõ là thử, rồi từ chối trong Desk.
- **S6. Sáng hôm sau:**
  - `journalctl -u ottimo-landing-events@ottimo-prod --since today` có dòng của ngày đó, không có `bad_line`;
  - `landing-daily.csv` có dòng ngày đó.
- **S7. Sau 8 ngày:** tệp cũ nhất ≤ 7 ngày; `ops-check.sh landing_events` ok.
- **S8.** Bản sao lưu đêm đầu tiên sau khi bật có `landing-daily-<stamp>.tar.age` và **không** có log thô.

#### 3.4 Sau khi bật – có mốc

- **P1. ARC 209-07, phần còn lại:** `landing-events-weekly` (DATA B3) và đếm `website_booking_request` theo ngày.
  - Mốc: **trước thứ Hai đầu tiên sau khi `on`**. Bật trong 08–13/12 thì mốc là 14/12.
  - Phải qua review ARC + SEC và chạy được trên production trước mốc.
  - Trễ mốc thì ORC ghi lý do vào decision-log. Trong lúc chờ, OPS chỉ đọc số tổng từ CSV.
- **P2. ARC 209-12** (script cộng đọc on/off từ cả container): **trước lần `off` theo kế hoạch đầu tiên** trên production.
  - Trong lúc chờ: **cấm sửa tay `.env`**; chỉ dùng `landing-events.sh`.
  - Tắt khẩn cấp vì quyền riêng tư bằng `landing-events.sh off` vẫn được làm bất cứ lúc nào, không phải chờ P2.
- **P3. Tag sau này:** mọi tag `landing-v*` mới, khi đang `on`, phải qua deploy guard (câu đếm + chân trang). Đổi chữ thông báo thì SEC cấp nhãn mới.
- **P4.** Câu "thống kê tổng hợp" cho thông báo khách lưu trú đi cùng lần đổi thông báo tới, kèm câu hỏi luật sư (ESC-053 = A). PO giữ trong backlog.

#### 3.5 Báo cáo nhân khẩu học (C)

- **D1.** Mỗi lần chạy production cần **INV OK trong chat** cho lần đó: khoảng tháng và `basis`. Quyền chung của INV ngày 08/12 không thay cho lời OK từng lần.
- **D2.** Chạy bằng wrapper đã ghim, không chạy SQL tay. Wrapper từ chối thì dừng, không sửa tại chỗ. Đổi bất kỳ byte nào của SQL hoặc wrapper thì SEC phải review và ghim lại.
- **D3.** Kết quả chỉ trình INV. Repo chỉ ghi: đã chạy, ngày, khoảng tháng, `basis`, mã thoát. Không dán đầu ra vào báo cáo, PR hay commit.
- **D4.** Nhóm tuổi chỉ tính cho khách có P05 và loại người dưới 16 tuổi (ESC-053 = A, đã có trong SQL `1ef0a605`).

### 4. Hạng mục trượt / còn mở và vai chịu trách nhiệm

| Mục | Mức | Vai | Chặn? |
|---|---|---|---|
| CI `54156032` chưa xanh | – | ORC/OPS | Chặn tag (T1) |
| ARC 209-07 phần còn lại (weekly, `website_booking_request`) | Minor | OPS + DATA | Không chặn `on`; mốc thứ Hai đầu tiên (P1) |
| ARC 209-12 | Minor | OPS | Không chặn `on`; chặn lần `off` theo kế hoạch đầu tiên (P2) |
| ARC 209-09/10, SEC OPS209-S1..S4 | Suggestion | OPS/FE-LP/DATA | Không |
| UXD #207 Minor (khoảng dòng chân trang trên di động) | Minor | FE-LP | Không |
| BUG-R5-018 | P3 | FE | Không (Desk) |
| BUG-R5-019 | P3 | BE | Không; có thể làm CI đỏ giả ở T1 – chạy lại job, không bỏ qua |

### 5. QC không kiểm được

- Các kết quả trên máy chủ (S1–S9 của K2.1, §23.7) do **ORC** chạy và ghi; QA không SSH. QC chỉ đối chiếu phần repo (mục 2, dòng 5–9).
  - Để giữ tính độc lập trên production: ORC dán nguyên dòng trạng thái và mã thoát của T6, B2, B3, B4, S1, S6 vào báo cáo OPS §23.8.
  - QC đọc lại §23.8 để đóng điều kiện; không cần lượt QC mới nếu mọi dòng đạt.
- QC không mở trình duyệt trên staging, vì không có mật khẩu xem trước. CSP thật chỉ được kiểm ở S3.
- QC không chạy lại các bộ test shell và Caddy; dựa vào số của OPS, ARC, SEC (ba bên chạy độc lập, kết quả khớp nhau).

### 6. Ghi chú cho Desk v1.0.8 (#208, react-router 7)

- K1 **đủ cho phần nâng router**:
  - đạt cả 6 bước của ARC §4 (tiêu chí "đạt cả 6 thì promote");
  - 30/34 ca con đạt, 1 trượt là BUG-R5-018 (P3, có từ trước một phần);
  - không có lỗi console hay 4xx/5xx mới.
- **Chưa đủ, phải làm trong lượt staging của v1.0.8:**
  - ca 1.4 (đổi mật khẩu bắt buộc giữ `state.from`) và 1.5 (bật 2FA bắt buộc). Hai luồng này ai thêm nhân viên mới cũng đi qua, và hỏng thì nhân viên mới không vào được Desk;
  - cách làm đã có ở K1.1: tài khoản thử FDL trên staging, OWN đặt mật khẩu tạm, dừng trước khi quét mã, rồi khóa tài khoản;
  - ca 1.6 bỏ qua được, vì chỉ có 1 cơ sở.
- BUG-R5-018 và FB-R5-ARC-BE-01 (Sơ đồ phòng 1,23 s trên Slow 4G, không có dấu hiệu đang tải): không chặn v1.0.8. Nên sửa cùng lúc trong round sau.
- v1.0.8 vẫn cần QC gate riêng. K1 chỉ là một đầu vào.

### 7. Rủi ro chủ đầu tư cần biết

- Từ lúc deploy landing tới khi đăng nhãn (B1–B2, vài phút), form web tạm thời không nhận yêu cầu; khách thấy khối Zalo/gọi. Nên làm vào giờ vắng.
- Số đếm là tổng theo ngày, không phải "người": một người mở nhiều trang thì đếm nhiều lượt. Trình duyệt bật GPC và bot không được đếm. Tuần đầu có cờ `baseline_short`, nên chưa so sánh được.
- Bản dịch KO/ZH/RU của câu thông báo chưa có người bản xứ đọc; INV đã chấp nhận rủi ro này (ESC-053).
