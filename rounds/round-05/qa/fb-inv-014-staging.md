# QA – Kiểm trên staging: bản `2a0aab41` (PR #208 react-router 7, FB-INV-014)

## K1. Desk click-through sau PR #208 – ARC review §4 (08/12, 13:55–14:25)

- Bản kiểm:
  - Desk staging = `main` @ `2a0aab41`, CI `47981430022`, job `deploy staging` xanh lúc 07:02Z.
  - Bundle Desk đang phục vụ có `__reactRouterVersion="7.18.7"`, đúng bản nâng của PR #208.
- Đầu vào: `rounds/round-05/reviews/ARC-on-be-pr-208.md` §4 và thẻ FB-R5-ARC-BE-01.
- Cách chạy:
  - Playwright (Chromium 1243), mỗi ca dùng một context mới, cache lạnh.
  - Mạng giả lập "Slow 4G" giống DevTools qua CDP: 1,44 Mbps xuống, 675 kbps lên, RTT 562,5 ms.
  - Đăng nhập qua form thật bằng `qa.owner` (mật khẩu + TOTP), `qa.fd` và `qa.hk`. Không in mật khẩu hay mã.
  - Đơn dùng để mở thẳng: OTM-00412 (dài hạn, đang ở). Phiếu tháng: một phiếu `paid`. Yêu cầu web: một yêu cầu `declined`.
  - Lượt này chỉ đọc: không tạo, không sửa dữ liệu, không cấp thiết bị tin cậy.

### K1.0 Kết luận: **ĐẠT** cả 6 bước – có thể promote; 1 lỗi mới P3 (BUG-R5-018); bước 1 thiếu 3 nhánh

- **Sáu bước: 6 đạt.**
  - 34 ca con: 30 đạt, 1 trượt (bấm lại cùng mục menu khi đang tải → BUG-R5-018), 3 không chạy được (bước 1, xem K1.1).
  - Không có lỗi console mới, không có 4xx/5xx lạ.
- **FB-R5-ARC-BE-01 – trả lời câu hỏi của ORC:**
  - **Có.** Với v7, trang lazy **không hiện Splash lần nào**. Bấm menu thì URL đổi ngay (khoảng 40 ms), nhưng trang cũ vẫn nằm nguyên tới khi chunk mới tải xong.
  - Thời gian chờ trên Slow 4G, lần mở đầu: **0,63–0,73 giây** với phần lớn trang; **Sơ đồ phòng 1,23 giây** (4 chunk); phím `R` vào Sơ đồ phòng 1,08 giây.
  - Mục menu chỉ được tô sáng **khi trang mới hiện**, không phải lúc bấm. Trong khoảng chờ, màn hình không có dấu hiệu gì cho biết đã bấm.
  - **Đánh giá QA:** chấp nhận được cho bản này, không cần rollback. Lý do: dữ liệu không sai, trang hiện đúng sau ≤ 1,3 giây, mỗi chunk chỉ tải một lần mỗi phiên.
  - Nhưng Sơ đồ phòng vượt ngưỡng ~1 giây ARC đặt, và người dùng hay bấm lại khi màn hình đứng. Lần bấm lại đó sinh ra BUG-R5-018. Đề nghị làm FB-R5-ARC-BE-01 ở round sau (chỉ báo đang tải hoặc preload chunk), và sửa BUG-R5-018 cùng lúc.
- **Lỗi mới: BUG-R5-018 (P3).** Trên Slow 4G, bấm lại cùng một mục menu trong lúc trang lazy đang tải thì mỗi lần bấm thêm một mục lịch sử trùng. Kết quả: phải bấm Back nhiều lần mới rời trang. Không có throttle thì không bị.
- **Ghi lại, không phải lỗi mới:**
  - Lỗi console CSP `font-src` cho 4 mặt chữ JetBrains Mono nhúng `data:` vẫn còn. Đây là BUG-R4-017 (V5-24), còn mở từ R4.
  - Phím `R` khi đang ở Sơ đồ phòng cũng thêm mục lịch sử trùng (`navigate()` luôn push). Có từ trước v7; gộp vào BUG-R5-018 để FE sửa một lần.
  - Đóng drawer đơn (Esc/Đóng) dùng `navigate('/reservations')`, tức push thêm một mục. Nên Back sau khi đóng sẽ mở lại drawer. Đây là thiết kế từ trước (`ReservationsPage.tsx:226`), không đổi ở v7. UXD/FE cân nhắc dùng `navigate(-1)` hoặc `replace`.

### K1.1 Bước 1 – Đăng nhập, chuyển hướng, `state.from`

| # | Ca | Kết quả | Bằng chứng ngắn |
|---|---|---|---|
| 1.1 | OWN chưa đăng nhập mở `/audit?tab=refund` | **Đạt** | Về `/login` (3,2 s). Đăng nhập mật khẩu → bước TOTP → về đúng `/audit?tab=refund` (7,8 s), mục "Nhật ký tiền" được tô sáng, tab "Hoàn tiền" đang chọn |
| 1.2 | FD chưa đăng nhập mở `/settings/users` (không có quyền) | **Đạt** | Đăng nhập (FD không có 2FA) → về trang chủ theo vai `/today`, không về trang bị cấm |
| 1.3 | HK chưa đăng nhập mở `/settings/users` | **Đạt** | Về `/housekeeping` (trang chủ HK) |
| 1.4 | Đổi mật khẩu bắt buộc (`/change-password`) giữ `state.from` | **Không chạy được** | Không có tài khoản staging nào đang `mustChangePassword`. QA thử tạo một tài khoản thử thì bị chặn quyền thao tác trên máy QA, nên không tạo |
| 1.5 | Bật 2FA bắt buộc (`/enroll-2fa`) giữ `state.from` | **Không chạy được** | OWN, MGR, FDL thử đều đã bật 2FA. Cần một tài khoản FDL/MGR mới chưa bật 2FA (cùng cách với 1.4) |
| 1.6 | Chọn cơ sở (`/select-property`) | **Không chạy được** | Staging chỉ có 1 cơ sở, nên mọi tài khoản tự chọn |

- Nếu cần phủ 1.4 và 1.5 trước production, ORC/INV có hai cách:
  - Cho phép QA tạo một tài khoản thử FDL `qa.l7.router` trên staging (OWN đặt mật khẩu tạm). QA kiểm đổi mật khẩu → `/enroll-2fa`, dừng trước khi quét mã, rồi OWN khóa tài khoản.
  - Hoặc ORC tự làm 3 bước đó.
- Đọc mã: `RequireAuth` và `LoginPage` truyền `state` đúng cho cả hai nhánh.
  - Riêng `/select-property` không mang `state.from` (`LoginPage.tsx:89`, `routes.tsx:108`). Điều này có từ trước v7, chỉ ảnh hưởng tài khoản nhiều cơ sở. Hiện OTTIMO chỉ có 1 cơ sở, nên chỉ ghi lại cho FE.

### K1.2 Bước 2 – Menu và trang lazy (OWN, Slow 4G, cache lạnh)

Lần tải đầu Desk tới `/overview`: 8,3 s. Sau đó bấm lần lượt 17 mục menu còn lại:

| Mục | URL đổi | Splash | Trang mới hiện (= lúc mục được tô sáng) | Chunk tải lần đầu |
|---|---|---|---|---|
| Cần duyệt | 35 ms | không | 629 ms | ApprovalsPage |
| Hôm nay | 52 ms | không | 52 ms | (đã có) |
| **Sơ đồ phòng** | 66 ms | không | **1.228 ms** | RackPage, StayDialogs, GuestPicker, LongStayDialogs |
| Đơn đặt phòng | 46 ms | không | 725 ms | ReservationsPage, DocsPanel |
| Phiếu tháng dài hạn | 40 ms | không | 672 ms | StatementsPage |
| Chốt công tơ | 37 ms | không | 662 ms | MetersPage |
| Buồng phòng | 40 ms | không | 634 ms | HousekeepingPage |
| Bảo trì | 37 ms | không | 674 ms | MaintenancePage |
| Khách hàng | 48 ms | không | 48 ms | (không lazy) |
| Báo giá & giữ chỗ | 43 ms | không | 677 ms | QuotesPage, QuoteDialog |
| Yêu cầu từ website | 50 ms | không | 690 ms | WebRequestsPage |
| Nhật ký tiền | 54 ms | không | 653 ms | MoneyPage |
| Minibar | 38 ms | không | 626 ms | MinibarPage |
| Danh mục căn, Tham số, Người dùng, Thiết bị | 43–68 ms | không | 43–68 ms | (không lazy) |

- Trong khoảng chờ: trang cũ (tiêu đề và nội dung cũ) nằm nguyên. URL trên thanh địa chỉ đã là trang mới. Mục menu cũ vẫn tô sáng.
- Lần mở thứ hai cùng trang: tức thì (chunk đã có).
- Bấm sang mục khác khi trang trước chưa tải xong (Đơn đặt phòng rồi Buồng phòng sau 300 ms): cuối cùng hiện đúng Buồng phòng, không nhảy về trang trước. **Đạt.**
- Bấm mục khác rồi Back ngay (200 ms): về đúng trang trước. **Đạt.**
- Bấm **cùng** mục 3 lần trong lúc chờ (Sơ đồ phòng, cách 250 ms): `history.length` tăng 3 thay vì 1; phải Back 3 lần mới về Tổng quan. Không throttle thì chỉ tăng 1. → **BUG-R5-018.**

### K1.3 Bước 3 – Mở thẳng URL và F5 (OWN, Slow 4G)

| URL | Mở thẳng | F5 | Ghi chú |
|---|---|---|---|
| `/reservations/<id>` | **Đạt**: Đơn đặt phòng + drawer OTM-00412 | **Đạt**: như cũ | |
| `/reservations/<id>/check-in` | **Đạt**: trang Nhận phòng, báo "Máy này chưa được cấp quyền…" | **Đạt** | Đúng: máy QA chưa được cấp. Đơn đang ở nên `check-in-preview` trả 409, đúng nghiệp vụ |
| `/reservations/<id>/check-out` | **Đạt**: trang Trả phòng · Căn 202 | **Đạt** | |
| `/website-requests/<id>` | **Đạt**: danh sách + drawer yêu cầu | **Đạt** | |
| `/print/statements/<id>` | **Đạt**: trang in không có khung Desk, "Monthly statement / Phiếu thanh toán tháng" | **Đạt** | |
| `/registration?view=needs_update` | **Đạt**: bản chỉ đọc cho máy chưa cấp (danh sách đơn, không giấy tờ) | **Đạt** | Bộ lọc `view` chỉ có ở bản đầy đủ, nên không kiểm được trên máy chưa cấp |
| `/audit?tab=refund` | **Đạt**: tab "Hoàn tiền" `aria-pressed=true` | **Đạt**: vẫn "Hoàn tiền" | `/audit` không tham số → "Nhật ký thao tác tiền" |
| `/reservations/<id>?open=folio` | **Đạt**: drawer mở, focus vào "Folio · OTM-00412", tham số bị xóa bằng `replace` | **Đạt**: F5 trên URL đã sạch, folio không tự mở lại | |

Thời gian mở thẳng trên Slow 4G: 3,0–8,4 s; lần đầu chậm nhất vì phải tải entry chunk.

### K1.4 Bước 4 – Nút Back

| # | Ca | Kết quả |
|---|---|---|
| 4.1 | Màn hẹp 390 px, mở thẳng `/settings/parameters`, `/long-stay/meters`, `/reservations/<id>/check-out` (`location.key = default`), bấm Back trong app | **Đạt**: cả 3 về `/overview` (trang chủ OWN) |
| 4.2 | Màn hẹp, `/overview` → bấm link "Giấy tờ & khai báo" → Back trong app (`navigate(-1)`) | **Đạt**: về `/overview`. Forward/Back của trình duyệt sau đó cũng đúng |
| 4.3 | Màn rộng: Tổng quan → Đơn đặt phòng → mở OTM-00412 → Back trình duyệt | **Đạt**: drawer đóng, URL `/reservations`. Forward mở lại drawer; Back 2 lần về Tổng quan |
| 4.4 | Màn hẹp, đang mở drawer: nút Back trên thanh tiêu đề bị lớp phủ drawer che | Ghi lại: đúng thiết kế modal, đóng drawer trước |

### K1.5 Bước 5 – Phím `R` và `useSearchParams`

| # | Ca | Kết quả |
|---|---|---|
| 5.1 | OWN ở `/overview`, gõ `r` | **Đạt**: vào `/rack`, trang hiện sau 1,08 s (Slow 4G, chunk lạnh), thêm 1 mục lịch sử |
| 5.2 | Gõ `rr` trong ô tìm của Đơn đặt phòng | **Đạt**: không chuyển trang, ô nhận chữ "rr" |
| 5.3 | `Shift+R` → `/rack`; `Alt+R` → không làm gì | **Đạt** đúng điều kiện trong `AppShell.tsx` |
| 5.4 | FD gõ `r` ở `/today` | **Đạt**: vào `/rack` |
| 5.5 | Gõ `R` khi đang ở `/rack` | Ghi lại: mỗi lần gõ thêm 1 mục lịch sử trùng, Back vẫn ở `/rack`. Có từ trước v7, gộp vào BUG-R5-018 |
| 5.6 | Drawer: `?open=folio` mở folio, tham số xóa bằng `replace` | **Đạt** (K1.3). Mở drawer: +1 mục lịch sử; Back đóng drawer |
| 5.7 | Đóng drawer bằng Esc | Ghi lại: URL `/reservations`, nhưng push thêm 1 mục, nên Back mở lại drawer (xem K1.0) |

### K1.6 Bước 6 – Đường dẫn lạ và màn không có quyền

| Vai | URL | Kết quả |
|---|---|---|
| OWN | `/abc`, `/abc/def?x=1`, `/settings/xyz` | **Đạt**: về `/overview` |
| OWN | `/no-access` | **Đạt**: trang "Không có quyền" |
| FD | `/abc` | **Đạt**: về `/today` |
| FD | `/settings/users`, `/settings/parameters`, `/approvals` | **Đạt**: hiện "Không có quyền" ngay tại URL đó (không gọi API, không 403) |
| FD | `/long-stay/statements` | **Đạt**: mở được (FD có quyền S16) |
| HK | `/abc` | **Đạt**: về `/housekeeping` |
| HK | `/reservations`, `/audit?tab=refund` | **Đạt**: "Không có quyền" tại chỗ |
| HK | `/rack` | **Đạt**: mở được, đúng menu HK |

Ghi chú: ARC §4 viết "màn không có quyền → `/no-access`". Thực tế mã (BUG-R2-010) hiện trang "Không có quyền" **tại URL gốc**. Route `/no-access` chỉ dùng khi tài khoản không có vai nào. Hành vi này đúng thiết kế, không đổi ở v7.

### K1.7 Lỗi CI chập chờn (ORC giao ghi)

- `registration-flow.test.ts` › "BUG-R2-036 / BR-609-01: a refused image left by a failed immediate purge goes at confirmed + 24 h on ANY tick".
  - Trượt một lần ở lượt 1 của CI `47971002278` (PR FB-INV-014, `065dcb9e`), job `format · lint · audit · test · build`.
  - Lượt 2 đạt.
- Ghi thành **BUG-R5-019 (P3)**, chi tiết ở `bug-list.md`.

### K1.8 Ảnh (scratchpad, không commit)

- `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s1-qa.owner.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s1-qa.fd.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s1-qa.hk.png` – trang sau đăng nhập.
- `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s2-owner-S03.png` (và các `s2-owner-*.png` khác) – từng trang sau khi bấm menu.
- `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s3-owner-*.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s3-drawer-folio.png` – mở thẳng URL. Tên khách là tên giả.
- `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s4-narrow.png` – Back trên màn hẹp.
- `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s6-state-fd.json.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg014/shots/s6-state-hk.json.png` – "Không có quyền".

## K2. FB-INV-014 – landing staging, OPS §23.6 S1–S9 (08/12) – **chưa chạy, chờ ORC**

- Bản: landing `sha-2a0aab41764b` trên staging từ 14:05. Bộ `infra/` staging đã làm mới. Không có dòng `LANDING_EVENTS`, nên mặc định `off`.
- Nhãn thông báo `2026-12-08` chưa đăng trên staging. **Không ca nào cần đăng nhãn** (§23.6: staging luôn `off`).
- **Chặn 1 – mật khẩu xem trước (basic auth) của `staging.ottimo.vn`.**
  - Từ máy QA, mọi đường đều trả 401 `Basic realm="restricted"`: `/`, `/privacy/`, và `POST /e/1/pv/home/en/direct/d` (không có auth).
  - Mật khẩu chỉ root đọc được trên máy chủ. Thư mục `~/.ottimo/staging/` của máy QA không có tệp này.
  - S5, S6, S7 cần mật khẩu đó.
  - Cách gỡ: ORC đặt mật khẩu vào `~/.ottimo/staging/landing_preview_basic_auth.txt` (dạng `user:pass`, quyền 600, không vào repo/chat) rồi báo QA. QA chạy S5–S7 bằng Playwright có header `Authorization`, không in mật khẩu.
- **Chặn 2 – S1–S4, S8, S9 và nửa máy chủ của S5 cần lệnh trên VPS.** QA không SSH.

Lệnh đề nghị ORC chạy trên VPS staging. Chỉ dán lại dòng trạng thái và mã thoát, không chép tên tệp xoay, IP hay địa chỉ máy chủ:

```
# S1 – route_check với tag đang chạy
cd / && sudo -u ottimo /opt/ottimo/infra/server/bin/deploy-landing.sh sha-2a0aab41764b --check-only; echo "exit=$?"
# S2 – công tắc
sudo -u ottimo /opt/ottimo/infra/server/bin/landing-events.sh status; echo "exit=$?"
# S3 – bật thử bị từ chối vì không phải production (không đổi gì)
sudo -u ottimo /opt/ottimo/infra/server/bin/landing-events.sh on --property DLT --check-only; echo "exit=$?"
# S4 – ops-check riêng mục và lượt đầy đủ
sudo -u ottimo /opt/ottimo/infra/server/bin/ops-check.sh landing_events; echo "exit=$?"
sudo -u ottimo /opt/ottimo/infra/server/bin/ops-check.sh; echo "exit=$?"
# S5 (nửa máy chủ) – chạy SAU khi QA POST thử qua edge; chỉ in số đếm
sudo -u ottimo /opt/ottimo/infra/server/bin/dc exec -T landing sh -c 'ls -A /data/events | wc -l'
sudo -u ottimo /opt/ottimo/infra/server/bin/dc logs --since 30m landing 2>&1 | grep -c '/e/1/'
# S8 – script cộng ngày phải từ chối staging (kỳ vọng exit=2), đếm state trước/sau
ls -A /opt/ottimo/state/landing-events 2>/dev/null | wc -l
sudo -u ottimo /opt/ottimo/infra/server/bin/landing-events-daily.sh; echo "exit=$?"
ls -A /opt/ottimo/state/landing-events 2>/dev/null | wc -l
# S9 – unit đã cài, timer chưa bật
systemctl list-unit-files 'ottimo-landing-events@*'
systemctl is-enabled ottimo-landing-events@ottimo.timer   # tên instance staging; nếu khác, dùng tên ở dòng trên
```

Kỳ vọng (theo §23.6):

| # | Kỳ vọng |
|---|---|
| S1 | Đạt; route `^/e/1/` khớp, allowlist trùng byte |
| S2 | switch `off` trong `.env` và container; "events files: none" |
| S3 | Từ chối "production-only"; không đổi gì |
| S4 | ok; không cảnh báo `off` > 48 h |
| S5 | QA: 204. ORC: `/data/events` = 0 tệp, `grep -c` = 0 |
| S6 | QA (trình duyệt có auth): POST `/e/1/...` → 204, không cookie, không header định danh, không lỗi CSP |
| S7 | QA: footer en và câu đếm C1 ở `/privacy/`, `/vi/privacy/` đúng bản SEC; 5 trang privacy cùng `ottimo-notice-version` |
| S8 | exit 2, số tệp state không đổi |
| S9 | `disabled` |

Có kết quả của ORC và tệp mật khẩu xem trước thì QA điền mục K2.1 và chạy S5 (phần QA), S6, S7 ngay.

### K2.1 Kết quả S1–S9 (08/12 ~14:25–14:40, ORC chạy trên máy chủ theo quyền INV cho 08/12; QA không SSH)

Các ca S5–S7 phía trình duyệt được ORC chạy bằng `curl` trên chính máy chủ, đi qua edge thật (`--resolve` về máy chủ), có basic auth. Mật khẩu xem trước được đọc trong lệnh và không in ra.

| # | Kết quả | Ghi chú |
|---|---|---|
| S1 | **Đạt** | `--check-only` exit 0. "events route … = allowlist". Nhãn privacy `2026-12-08` báo "not published yet", đúng với §23.6 |
| S2 | **Đạt** | `.env` không có dòng `LANDING_EVENTS` (tức off); container off; "events files: none"; timer disabled |
| S3 | **Đạt** | `on --check-only` bị từ chối: "counting is switched on only on the production stack", exit 1, không đổi gì |
| S4 | **Đạt** | `ops-check landing_events` ok, exit 0. Lượt đầy đủ còn 2 FAIL có từ trước, không liên quan: `sshkeys` (W0) và `journal` (chạy tay không có nhóm journal) |
| S5 | **Đạt** | POST hợp lệ trả 204. `/data/events` có 0 tệp. Log `main` có 2 dòng `/e/1/`, cả hai là POST **không có auth → 401** (do lớp basic auth của staging chặn trước route). Production không có basic auth nên không có dòng loại này |
| S6 | **Đạt** | 204, không có `Set-Cookie`. Khi off, mọi `/e/*` trả 204 kể cả đường sai hay GET. Đây là thiết kế, xem đầu `Caddyfile.landing` |
| S7 | **Đạt** | Cả 5 trang privacy có `ottimo-notice-version` = `2026-12-08` và có câu C1. Footer có ở `/`, `/vi/`, `/ru/`. Mỗi trang chủ có 33 `data-track` |
| S8 | **Đạt** | Script cộng ngày bị từ chối: "counted on the production stack only", exit 2. Số tệp state trước và sau đều là 0 |
| S9 | **Đạt** | Unit đã cài; `ottimo-landing-events@{ottimo,staging}.timer` đều disabled |

**K2 đạt 9/9.** Không có lỗi mới. Phần phía trình duyệt của S6 (lỗi CSP khi chạy trong trình duyệt thật) chưa kiểm trên staging, vì QA không có mật khẩu xem trước. Sẽ kiểm trên production ngay sau khi bật (runbook 12.4 smoke).
