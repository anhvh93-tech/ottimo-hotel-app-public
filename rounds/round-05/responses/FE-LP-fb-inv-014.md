# FE-LP – FB-INV-014: đếm lượt truy cập ẩn danh C+ trên ottimo.vn (landing)

- Round 5 · Bước: Sản xuất · Vai: FE (landing) · Ngày: 08/12/2026
- Căn cứ: `04-investor-feedback/FB-INV-014.md`; `rounds/round-05/fb-inv-014/DATA-spec.md` mục A, C, E1 (bản trên `main` sau lượt DATA sửa 08/12); `rounds/round-05/reviews/SEC-on-fb-inv-014-spec.md` (thẻ FE-LP + mục 5); `rounds/round-05/reviews/CPY-on-fb-inv-014-copy.md` mục 1; decision-log 08/12 (INV chấp nhận chữ KO/ZH/RU của CPY, không đợi người bản xứ).
- Nhánh `r5-fb-inv-014-fe-lp`. Không chứa số liệu production, dữ liệu khách hay IP.

## 1. Đã làm

1. **Một nguồn danh sách** `product/apps/landing-web/src/lib/track-allowlist.json`: `version: 1`, `events` (17 tên trong 15 nhóm, cặp `event × pos` đúng bảng A3), `positions` (thứ tự regex), `langs`, `srcs`, `devs`. Không có `na`.
2. **Sinh regex** `scripts/track-regex.mjs`: in ra đúng từng ký tự regex A2 của đặc tả (có test). Chế độ `--check <Caddyfile>` cho OPS gắn vào `check-caddy-landing.sh`: thoát 1 khi Caddyfile không có regex `^/e/1/…$` hoặc có regex khác.
3. **Module đếm** `src/scripts/track.ts` (nạp bằng `components/Track.astro`):
   - đường dẫn chỉ gồm 5 hằng số trong JSON, cặp ngoài bảng thì không gửi gì;
   - `sendBeacon(url)` không đối số thứ hai, dự phòng `fetch` `POST` + `keepalive` + `credentials: 'omit'` + `cache: 'no-store'`, không thân; không có cả hai thì không gửi;
   - `pv` một lần mỗi lượt tải, chờ trang hiện lần đầu (tab mở nền, prerender); `sec` qua `IntersectionObserver` (≥ 35 % khung nhìn hoặc ≥ 50 % chính mục), bắt đầu sau `pv`; `faq` theo thứ tự câu (`toggle`, kể cả mở bằng link `#faq-…`); `gallery`, `form_start` một lần; các lượt bấm qua một bộ nghe `click` ủy quyền (pha capture) đọc `closest('[data-track]')`, `a[data-room]`, `[data-gallery-open]`; bấm lặp cùng `event:pos` trong 1 giây = 1;
   - `lang` = `<html lang>` (`zh-Hans` → `zh`); `dev` = `matchMedia('(max-width: 767.98px)')` đo một lần; `src` = `sourceGroupOf(search, referrer, ownHost)` khớp từng nhánh `subSourceOf` của API, thêm `self` cho tên miền OTTIMO (gốc, `www.`, tên miền con);
   - không gửi khi `navigator.globalPrivacyControl === true` hoặc `navigator.webdriver === true`; không có tham số, biến môi trường hay khóa `window.*` nào khác;
   - không cookie, không `localStorage`/`sessionStorage`/IndexedDB.
4. `utmOf`/`refHostOf` chuyển sang `src/scripts/source.ts` (nhỏ, dùng chung), `booking-logic.ts` re-export. Nhờ vậy module đếm không kéo logic form vào trang không có form.
5. **`data-track`** trên Hero, Header (nút viền ≥ 768 px, `#book` trong menu di động, danh sách ngôn ngữ), StickyBar, Location (Maps, chép địa chỉ, link "ask"), Book (khối Zalo/gọi), BookingForm (Zalo/gọi trong form và màn cảm ơn), Contact (Zalo, hotline, email, Facebook, WhatsApp/Telegram/Viber), Footer (Zalo, Facebook, Email), LangSuggest. `<body data-track-page>` = `home` / `privacy` / `notfound`.
6. **Câu C1** cuối mục Cookies của `content/privacy.ts`, 5 ngôn ngữ: EN/VI nguyên văn SEC, KO/ZH theo bản chốt CPY, RU bản chốt CPY với "идентифицировать вас" (SEC cho phép không cần đọc lại). **Nhãn mới `2026-12-08`** cho cả 5 ngôn ngữ. `CHAT_DETAILS_MIN_NOTICE_VERSION` không đổi.
7. **Dòng chân trang** `footer.counting` 5 ngôn ngữ (bản chốt CPY), trong `f-base` cạnh link thông báo, chữ Cream trên nền Ink như dòng `f-base` hiện có (không thêm màu, không biểu tượng, không emoji). Dòng tự xuống hàng trên màn hẹp; không rút gọn.
8. `robots.txt` bản production thêm `Disallow: /e/`.
9. Font KO/ZH cắt lại (`sync:fonts:cjk`) cho ký tự mới của C1 và dòng chân trang; script cắt font đọc thêm bản `dist-booking-live` vì dòng chân trang chỉ có ở bản đếm.

## 2. Bật/tắt và thứ tự phát hành

- Module và dòng chân trang chỉ được đóng gói khi build **có trang thông báo** (trong đó có câu C1): `VISIT_COUNTING = PRIVACY_PAGE_PUBLISHED && !BOOKING_FORM_PREVIEW` (`lib/booking-request.ts`, alias `@track`). Hệ quả:
  - bản production (form thật, `LANDING_BOOKING_FORM=true`) và `dist-booking-live`: có module + dòng chân trang;
  - `dist` mặc định (form tắt, không có trang thông báo) và `dist-booking-preview`: không có module, không có dòng chân trang (`checkTracking` kiểm).
- Công tắc thật là phía máy chủ: `LANDING_EVENTS` trong `Caddyfile.landing` (OPS, mặc định `off` ⇒ 204, không ghi log). FE **không** thêm công tắc trong bundle, vì SEC R5-07 cấm mọi khóa bật/tắt ngoài GPC và `webdriver`.
- Thứ tự off → publish → on của DATA-spec C3 vì vậy chạy được: image mới lên với `off`, trình duyệt gửi nhưng Caddy không ghi; `publish-privacy-notice.sh --apply` nhãn `2026-12-08`; rồi mới `on`. Từ lúc deploy tới lúc publish, form không nhận yêu cầu (nhãn chưa có ở máy chủ) – đã chấp nhận như lượt 16/11.

## 3. Tiêu chí nghiệm thu E1

| AC | Kết quả | Bằng chứng |
|---|---|---|
| AC1 regex + cặp | Đạt phần FE | `track.test.ts`: regex sinh = regex A2 từng ký tự; mọi cặp × lang × src × dev khớp regex; cặp/giá trị lạ trả `null`. So với `Caddyfile.landing`: test `skipIf` cho tới khi OPS thêm route, sau đó so từng ký tự. |
| AC2 không cookie/storage | Đạt | unit (jsdom) + E2E TC-LP-041 (`context.cookies()` rỗng, `localStorage`/`sessionStorage` rỗng). |
| AC3 cùng origin, POST, không query, thân rỗng, CSP | Đạt | E2E TC-LP-041 (method, search, origin, `postData`, `content-length`, 204, 0 vi phạm CSP, 0 request ra ngoài). `security-headers.json` không đổi. |
| AC4 GPC / webdriver | Đạt | unit + E2E TC-LP-040 (context mặc định webdriver = true ⇒ 0 request; GPC ⇒ 0 request). |
| AC5 chống trùng | Đạt | unit (once/tap, tab nền, bfcache) + E2E TC-LP-041 (tải lại = đếm lại), 042 (cuộn 2 lần = 7 `sec`), 043, 044 (bấm đúp = 1). |
| AC6 src/lang/dev | Đạt | unit `sourceGroupOf` 32 ca (11 ca của test `subSourceOf` + 21 ca thêm), E2E TC-LP-041 (`/zh/` → `zh`), 044 (`m`), 045 (`self`), 046 (`facebook`, không gửi UTM). |
| AC7 `check:dist` | Đạt | `checkTracking`: mọi link Zalo/tel/mailto/WhatsApp/Telegram/Viber/Maps/Facebook và link tới `#book` có `data-track` hợp lệ (thẻ phòng: `data-room`); dòng `footer.counting` trên mọi trang bản đếm; không module ở bản duyệt; `dist.test.ts`: C1 đúng một lần trên mỗi trang privacy, nhãn mới. |
| AC8 ngân sách | Đạt | Module (chunk riêng) 1 981 B gzip ≤ 2 048. Chunk `source.ts` dùng chung 284 B. `checkBudgets` vẫn đạt. |
| AC9 không JS | Đạt | Không đổi gì cho nojs; E2E cũ không JS vẫn xanh. |

## 4. Thẻ SEC và checklist mục 5 (phần FE-LP)

| Thẻ / dòng | Trạng thái FE-LP | Ghi chú |
|---|---|---|
| FB-R3-SEC-DATA-03 | Done (phần FE) | C1 + `footer.counting` 5 ngôn ngữ + nhãn `2026-12-08` trong mã. Đăng nhãn (`--apply`) là việc OPS, sau dòng decision-log SEC duyệt. |
| FB-R3-SEC-DATA-04 | Done | Bất biến (a)–(f) ở mục 1.3; test unit + E2E. |
| FB-R5-SEC-DATA-04 | Done (phần FE) | Chép từ bảng CPY; `content/counting.fixture.ts` giữ chữ chuẩn, test so từng ký tự (copy và trang đã build). |
| FB-R5-SEC-DATA-07 | Done | Không công tắc nào trong `track.ts`. `checkTracking` cấm trong mọi JS: `addInitScript`, `__TRACK`, `__track`, `trackDebug`, `TRACK_FORCE`, `forceTrack`, `LANDING_EVENTS`, `globalPrivacyControl=!1`, `webdriver=!1`. Ghi đè `webdriver` chỉ có trong `counting.landing.spec.ts`. |
| Mục 5 dòng 3 | Phần FE xong | Còn OPS/ORC: decision-log SEC duyệt nhãn, `publish-privacy-notice.sh --apply`, lệnh bật `on` tự kiểm (R5-05). |
| Mục 5 dòng 4 | Xong | |
| Mục 5 dòng 9 | Phần FE xong | Script sinh + `--check` + test slug JSON = `en.ts` (cả 5 ngôn ngữ). Phần so trong CI của OPS: chờ route Caddy. |

## 5. Test đã chạy (máy local, Node 22)

- `pnpm --filter @ottimo/landing-web build && pnpm --filter @ottimo/landing-web test` (build preview + live + vitest): 15 tệp, 402 đạt, 1 bỏ qua (so Caddyfile, chờ OPS).
- `pnpm --filter @ottimo/landing-web typecheck`: 0 lỗi.
- `node scripts/check-dist.mjs --dir dist-booking-live`: mọi mục `ok`, gồm `tracking`.
- Playwright landing (`CI=1`, cổng riêng): 173 đạt, gồm 9 ca mới TC-LP-040…046.
- Prettier, ESLint trên tệp đã sửa: sạch.

## 6. Giả định

- [GIẢ ĐỊNH] Nhãn thông báo mới là `2026-12-08` (ngày SEC duyệt chữ, theo gợi ý DATA C3). Đổi ngày thì chỉ sửa `VERSION` trong `privacy.ts` và 2 chỗ trong E2E.
- [GIẢ ĐỊNH] Module chỉ có trong build có trang thông báo (mục 2). Bản `dist` mặc định không đếm. Đề nghị ORC ghi decision-log.
- [GIẢ ĐỊNH] "Module ≤ 2 KB gzip" tính trên chunk riêng của module (1 981 B). Chunk `source.ts` (284 B) dùng chung với form.
- [GIẢ ĐỊNH] `form_start` dùng bộ nghe `focusin` riêng trên `#bk-form` (`once`), cùng sự kiện và cùng thời điểm với bộ nghe lấy form token của `booking-form.ts`, để hai module không phụ thuộc nhau.
- [GIẢ ĐỊNH] Không có `IntersectionObserver` thì không đếm `sec` (không có phương án dự phòng).
- Ghi nhận cho DATA: `sourceGroupOf` giữ đúng regex của API `(^|\.)google\.[a-z.]{2,}$`, nên host như `google.<tên-miền-lạ>` cũng thành `google`. Đây là để hai bên khớp nhau, không phải bộ lọc.

## 7. Cần từ OPS / DATA / ORC

- **OPS** (E2 việc 1, 3):
  - Thêm route `/e/` vào `product/infra/caddy/Caddyfile.landing` với regex **dán từ** `node product/apps/landing-web/scripts/track-regex.mjs`.
  - Gắn `node apps/landing-web/scripts/track-regex.mjs --check infra/caddy/Caddyfile.landing` vào `check-caddy-landing.sh`. Từ lúc route có mặt, test landing `Caddyfile.landing regex = generated regex` tự chạy (không còn bỏ qua).
  - Script cộng đọc cùng `track-allowlist.json` (khóa `events`; khóa `positions` chỉ để sinh regex).
  - **Không gắn tag `landing-v*` khi PR này đã gộp mà route Caddy chưa có**: trình duyệt sẽ POST `/e/…` vào route cũ (404) và log chung ghi các dòng đó.
- **DATA**: cập nhật `metrics-definitions.md` (W-12, W-13) như đặc tả; thứ tự FAQ đã có test 5 ngôn ngữ.
- **ORC**: dòng decision-log SEC duyệt nhãn `2026-12-08` trước khi OPS chạy `--apply`; UXD xác nhận vị trí và độ tương phản dòng chân trang (đang dùng đúng style `f-base` hiện có, Cream trên Ink).
- **SEC**: đọc diff FE-LP trước tag `landing-v*` (mục 5).

## 8. ESC mới

Không có.

## 9. Sửa theo review #207 (08/12)

| Mục | Sửa |
|---|---|
| UXD 207-01 | `.f-base`: `gap: var(--s2) var(--s5)` – khi xuống dòng trên điện thoại, dòng đếm lượt tách khỏi dòng ©. |
| UXD 207-02 | `.f-count { text-wrap: pretty; }`. |
| SEC S1 | Sửa chú thích `VISIT_COUNTING` (`src/lib/booking-request.ts`): thuộc tính `data-track` có trong mọi bản build. Chỉ module đếm và dòng `footer.counting` đi theo bản có trang quyền riêng tư. |
| SEC S2 | `checkTracking` (`scripts/dist-checks.mjs`): file module được miễn phải có đúng 1 `sendBeacon(`, nhiều nhất 1 `fetch(`, và không có chuỗi URL tuyệt đối hoặc `//`. Đã thử chèn thêm một beacon ra ngoài và check báo lỗi. |

Câu C1 và dòng chân trang giữ nguyên, nhãn `2026-12-08` không đổi. Kết quả chạy lại:
- unit + dist: 402 pass, 1 skip;
- Playwright landing: 173 pass.
