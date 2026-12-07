# FB-INV-014 – Đặc tả DATA: đo truy cập ottimo.vn (C+) và báo cáo nhân khẩu học khách từ Desk

- Vai: DATA | Round 5 – Sản xuất (đặc tả) | Ngày: 08/12/2026 | Trạng thái: **Đặc tả – chờ SEC review trước khi FE-LP/OPS làm**
- Căn cứ: `04-investor-feedback/FB-INV-014.md`; ESC-034 = C (INV 26/10, decision-log 26/10); đề xuất `rounds/round-03/outputs/DATA/web-analytics-proposal.md` (2.3, 2.4, 3.3, 3.4); `rounds/round-03/reviews/SEC-on-web-analytics.md` (thẻ 01–08, S1, S2, mục 3a, 5, 6); `product/docs/adr/ADR-014-landing-site.md` mục 6.
- Mã đã đọc (hiện trạng LP-v2 trên `main`):
  - `product/apps/landing-web/src`: `components/HomePage.astro`, `components/home/*`, `Header.astro`, `StickyBar.astro`, `Footer.astro`, `LangSuggest.astro`, `RoomGallery.astro`;
  - `scripts/main.ts`, `scripts/booking-form.ts`, `scripts/booking-logic.ts` (`utmOf`, `refHostOf`);
  - `lib/langs.ts`, `lib/booking-request.ts`, `content/privacy.ts`, `content/site.json`, `content/en.ts`.
- Mã phía máy chủ: `subSourceOf` trong `product/services/api/src/modules/public-site/internal/website-request-rules.ts`; migration `0004`, `0011`, `0013`, `0030`, `0051`, `0055`, `0081`, `0086`.
- Tệp này **không** chứa số liệu production, dữ liệu khách hay IP máy chủ. Mọi con số trong ví dụ là `<n>`.

## 0. Hiện trạng khác với lúc đề xuất (26/10)

| Hạng mục | 26/10 (đề xuất) | Nay (LP-v2, landing-v2.1.0 trở đi) | Hệ quả cho đặc tả |
|---|---|---|---|
| Ngôn ngữ | en, vi | **en, vi, ko, zh, ru** (`LANGS`) | Đoạn `lang` có 5 giá trị |
| Bán gì | ngắn + dài ngày | **chỉ dài hạn**, thẻ phòng "From X / month" lấy từ Desk | Không có sự kiện tìm phòng theo đêm |
| Form "Plan your stay" | tắt, chờ luật sư | **đang chạy** trên production (form-token 200 từ 16/11) | `form_start` dùng được ngay. Số gửi thành công lấy từ Desk |
| Trang `/privacy/` | chưa đăng | **đã đăng 5 ngôn ngữ**, nhãn `2026-11-16`, ghi vào `privacy_notice_version` | Câu đếm vào `privacy.ts` ⇒ **nhãn mới** + `publish-privacy-notice.sh` (mục C3) |
| Nút chính | "Plan your stay" | Nhãn khóa `actions.requestToBook` = "Plan your stay" (EN) | Giữ tên sự kiện `plan` |
| Mục trang chủ | 6 | **8**: hero, why, rooms, amenities, location, book, faq, contact | Thêm `why` |

## A. Từ điển sự kiện C+ (bản chốt cho landing hiện tại)

Quyền định nghĩa sự kiện là của DATA (SKILL "Khi nào báo lên"). Đề nghị ORC ghi một dòng decision-log (mục 6).

### A1. Ngữ pháp đường dẫn

```
POST /e/1/<event>/<pos>/<lang>/<src>/<dev>
```

- `1` = phiên bản ngữ pháp. Đổi nghĩa một đoạn ⇒ `/e/2/…` (route cũ vẫn trả 404).
- Đúng **5 đoạn** sau `/e/1/`, mọi giá trị là hằng số trong danh sách cho phép (A3), chữ thường ASCII.
- Không query, không fragment, không thân (`Content-Length: 0`), không header tự thêm.
- Gửi bằng `navigator.sendBeacon(url)` **không đối số thứ hai**. Trình duyệt không có `sendBeacon` ⇒ `fetch(url, { method: 'POST', keepalive: true, credentials: 'omit', cache: 'no-store' })` không thân. Cả hai không có ⇒ không gửi.
- Không có ngày ở, số tháng, số khách, hạng phòng đã chọn trong form, nội dung ô nhập, URL đầy đủ, tên miền giới thiệu, giá trị UTM thô, `fbclid`/`gclid`, mốc thời gian, mã lượt tải, mã phiên, số ngẫu nhiên, độ phân giải màn hình, múi giờ, ngôn ngữ trình duyệt, User-Agent (SEC FB-04 (b), (c)).

### A2. Regex cho phép (route Caddy, RE2, neo hai đầu)

```
^/e/1/(pv|sec|plan|room|gallery|zalo|call|whatsapp|telegram|viber|email|facebook|map|addr|lang|faq|form_start)/(home|privacy|notfound|why|rooms|amenities|location|book|faq|contact|hero|header|menu|sticky|footer|suggest|standard-studio-city-view|standard-studio-garden-view|premium-one-bedroom-1|signature-two-bedrooms|q[1-9]|q1[0-2])/(en|vi|ko|zh|ru)/(google|facebook|zalo|instagram|qr|other|direct|self)/(m|d)$
```

- Regex chỉ kiểm từng đoạn. **Cặp** `event × pos` hợp lệ do bảng A3 quyết. Module FE-LP chỉ sinh cặp có trong bảng. Script cộng (B1) loại cặp ngoài bảng và đếm vào cờ `invalid_pair`.
- **Một nguồn duy nhất** (SEC FB-04 (e)): `product/apps/landing-web/src/lib/track-allowlist.json`. Bảng gồm `version: 1`, `events: { <event>: [<pos>…] }`, `langs`, `srcs`, `devs`.
  - Regex trên được **sinh** từ JSON này.
  - CI so regex sinh ra với regex trong `Caddyfile.landing`. Lệch ⇒ đỏ.
  - Script cộng của OPS đọc cùng JSON (chép vào image/bundle infra lúc build) để kiểm cặp.
- Slug hạng phòng trong JSON phải trùng `rooms.items[].slug` của `content/en.ts`, có test. Đổi slug ⇒ đổi JSON + Caddyfile cùng PR.
- Khác đề xuất 2.4: **bỏ `na`**. Module không bao giờ gửi vị trí không biết; thiếu cặp thì không gửi gì. Như vậy chặt hơn SEC FB-04 (b).

### A3. Danh sách sự kiện

Mọi sự kiện mang 3 chiều chung: `lang`, `src`, `dev` (A4). Cột "Chống trùng" xem thêm A5.

| # | `event` | `pos` hợp lệ | Bắn khi | Chống trùng | Chỉ số |
|---|---|---|---|---|---|
| 1 | `pv` | `home` · `privacy` · `notfound` | Trang tải xong và **lần đầu hiển thị** (`visibilityState = visible`; trang prerender chờ `prerenderingchange`) | 1 lần/lượt tải tài liệu; khôi phục từ bfcache (`pageshow.persisted`) **không** đếm lại | W-01, W-02 |
| 2 | `sec` | `why` · `rooms` · `amenities` · `location` · `book` · `faq` · `contact` | `IntersectionObserver` trên `section#<id>`: mục chiếm ≥ 35 % chiều cao khung nhìn **hoặc** ≥ 50 % chiều cao chính nó. Tới bằng menu/neo (`#book`) cũng tính. Hero không đếm (đã là `pv`) | 1 lần/mục/lượt tải | W-03 |
| 3 | `plan` | `hero` · `header` · `menu` · `sticky` · `location` | Bấm link "Plan your stay" / "Ask us" dẫn tới `#book`: hero (`#hero-actions`), header (nút viền ≥ 768 px), menu di động, thanh đáy, link "ask" ở Location | Mỗi lần bấm; bỏ lần bấm lặp cùng `event:pos` trong 1 giây | W-05 |
| 4 | `room` | 4 slug hạng phòng | Bấm "Ask about this room" trên thẻ phòng (`a[data-room]`) | như 3 | W-05 (theo hạng) |
| 5 | `gallery` | 4 slug hạng phòng | Mở trình xem ảnh của hạng (`[data-gallery-open]`) | 1 lần/hạng/lượt tải | W-04 |
| 6 | `zalo` | `hero` · `header` · `sticky` · `book` · `contact` · `footer` | Bấm link `zalo.me` (gồm khối Zalo/gọi của mục Book khi form chưa sẵn sàng) | như 3 | W-06 |
| 7 | `call` | `book` · `contact` | Bấm link `tel:` | như 3 | W-06 |
| 8 | `whatsapp` · `telegram` · `viber` | `contact` | Bấm nút kênh trong mục Contact | như 3 | W-06 |
| 9 | `email` | `contact` · `footer` | Bấm `mailto:` | như 3 | W-06 |
| 10 | `facebook` | `contact` · `footer` | Bấm link fanpage | như 3 | W-07 |
| 11 | `map` | `location` | Bấm "Google Maps" | như 3 | W-07 |
| 12 | `addr` | `location` | Bấm "Copy address" (đếm lần bấm, không đọc kết quả sao chép) | như 3 | W-07 |
| 13 | `lang` | `header` · `suggest` | Bấm một ngôn ngữ trong danh sách ở header, hoặc link của thanh gợi ý ngôn ngữ (`data-set-lang`). Ngôn ngữ **đích** không gửi; nó hiện ở `pv` của trang sau (`src = self`) | như 3 | W-12 |
| 14 | `faq` | `q1` … `q12` | Mở một câu hỏi FAQ (sự kiện `toggle` → `open = true`). `qN` = thứ tự câu trong `t.faq.items` (cùng thứ tự ở 5 ngôn ngữ). Mở từ link `#faq-…` cũng tính | 1 lần/câu/lượt tải | W-13 |
| 15 | `form_start` | `book` | `focusin` **đầu tiên** vào form yêu cầu (cùng chỗ `booking-form.ts` đang lấy form token). Không đọc giá trị ô nào | 1 lần/lượt tải | W-08 |

Không đếm ở trình duyệt:
- **gửi form thành công**: lấy từ Desk (`website_booking_request`, chỉ đếm số dòng theo ngày), vì trình duyệt không biết chắc máy chủ đã nhận;
- lỗi form, lý do lỗi;
- giá trên thẻ phòng đã hiện hay chưa;
- tỉ giá;
- điều khiển slideshow hero;
- cuộn ảnh trong trình xem.

Cách gắn (FE-LP):
- Thuộc tính `data-track="<event>:<pos>"` trên đúng phần tử bấm.
- Một bộ nghe `click` ủy quyền trên `document` đọc `closest('[data-track]')`.
- `room`, `gallery` lấy `pos` từ `data-room` / `data-gallery-open` đã có, chỉ chấp nhận slug có trong JSON.
- Test phủ: trong `dist`, mọi `<a>` có `href` bắt đầu bằng `https://zalo.me`, `tel:`, `mailto:`, `https://wa.me`, `https://t.me`, `viber:`, link Maps, link Facebook, và mọi link tới `#book` có `data-track` hợp lệ.

### A4. Chiều dữ liệu

**`lang`** – ngôn ngữ **của trang**: `primaryLang(document.documentElement.lang)`, ví dụ `zh-Hans` → `zh`. Không đọc `navigator.language`. Giá trị: `en` · `vi` · `ko` · `zh` · `ru`.

**`dev`** – chỉ từ bề rộng khung nhìn, đo **một lần** lúc tải trang:
- `matchMedia('(max-width: 767.98px)').matches` ⇒ `m`, ngược lại `d`;
- cùng mốc 768 px của CSS (thanh đáy, header);
- không User-Agent, không `screen.*`, không tỉ lệ điểm ảnh. Máy tính bảng dọc thành `m`, ngang thành `d`. Chấp nhận, ghi rõ trong báo cáo.

**`src`** – nhóm nguồn, tính **một lần** lúc tải trang. Mọi sự kiện của lượt tải đó dùng cùng giá trị. Quy tắc DOM `landing-positioning.md` 6.2 (UTM thắng tên miền giới thiệu; không có cả hai ⇒ `direct`), chi tiết hóa **khớp từng nhánh** với `subSourceOf` phía máy chủ, để số web so được với `reservation.direct_sub_source`:

| Thứ tự | Điều kiện (không phân biệt hoa thường) | `src` |
|---|---|---|
| 1 | `utm_medium = qr` | `qr` |
| 2 | `utm_source` ∈ {facebook, fb, m.facebook.com, l.facebook.com} | `facebook` |
| 2 | `utm_source` ∈ {instagram, ig} | `instagram` |
| 2 | `utm_source = google` | `google` |
| 2 | `utm_source = zalo` | `zalo` |
| 2 | `utm_source` khác, không rỗng | `other` |
| 3 | Không UTM; host giới thiệu (`refHostOf`) là tên miền OTTIMO (gốc hoặc `www.`) | **`self`** |
| 3 | Không UTM; host thuộc facebook.com, fb.com, fb.me, messenger.com | `facebook` |
| 3 | Không UTM; host thuộc instagram.com | `instagram` |
| 3 | Không UTM; host khớp `(^\|\.)google\.[a-z.]{2,}$` | `google` |
| 3 | Không UTM; host thuộc zalo.me, zalo.vn | `zalo` |
| 3 | Không UTM; host khác | `other` |
| 4 | Không UTM, không host giới thiệu | `direct` |

- Thêm `self` so với đề xuất: khi khách đổi ngôn ngữ hay mở `/privacy/` từ chân trang, trang mới có tên miền giới thiệu là chính OTTIMO.
  - Nếu xếp vào `direct`, các lượt đó thổi phồng `direct`.
  - `self` **không** là nguồn khách. Báo cáo tách "lượt vào" (`src ≠ self`) khỏi "lượt xem".
- Hàm làm ở landing: `sourceGroupOf(search, referrer, ownHost)` trong `scripts/track.ts`, dùng `utmOf`/`refHostOf` có sẵn.
  - Không import mã api.
  - Có **bảng ca thử chung**: FE-LP chép nguyên các ca của test `subSourceOf` (đổi `null` thành `self`/`direct`), để hai bên không lệch.
- `direct` nghĩa là "**không biết** từ đâu tới" (gõ địa chỉ, đánh dấu trang, QR không UTM, ứng dụng không gửi Referer), **không** phải "khách tự tìm".
- Chỉ gửi **tên nhóm**. Không gửi host, không gửi UTM thô (SEC FB-04 (c)).

### A5. Chống trùng, chống đếm rác

Phía trình duyệt (FE-LP):
1. Trạng thái chống trùng chỉ nằm **trong bộ nhớ của lượt tải**: `Set` các khóa đã gửi, mốc lần bấm cuối theo `event:pos`. Không cookie, không `localStorage`/`sessionStorage`/IndexedDB (SEC FB-04 (a)). Tải lại trang = lượt tải mới = đếm lại. Đó là "lượt", không phải "người".
2. Không gửi gì khi:
   - `navigator.globalPrivacyControl === true`;
   - `navigator.webdriver === true` (trình duyệt tự động, gồm E2E của đội và công cụ kiểm production; E2E muốn kiểm việc gửi thì ghi đè thuộc tính này bằng `addInitScript`);
   - trang là bản xem trước form (`BOOKING_FORM_PREVIEW`): module không được đóng gói vào build đó.
3. Không JavaScript ⇒ không đếm. Đa số bot đơn giản bị loại theo cách này.
4. Mất tín hiệu khi mạng rớt: chấp nhận, không thử gửi lại.

Phía máy chủ (OPS, theo SEC FB-05):
- Chỉ nhận `POST`, regex A2, không query, thân rỗng, `Sec-Fetch-Site` (nếu có) = `same-origin`, `Origin` (nếu có) = `https://{$LANDING_HOST}`.
- `Sec-GPC: 1` ⇒ 204 + `log_skip`. Sai ⇒ `log_skip` + 404.
- Máy chủ **không** chống trùng: không có định danh nào để làm việc đó, và đó là cố ý.

Phía script cộng (B1): cờ bất thường thay cho giới hạn tần suất. Xem B1 bước 5.

### A6. Những gì KHÔNG thu

- Cookie, lưu trữ trình duyệt cho đo lường, dấu vân tay trình duyệt, mã phiên, mã người xem, IP (kể cả /24) trong log đếm, User-Agent, Referer, header bất kỳ.
- Nội dung ô nhập, ngày vào ở, số tháng, số khách, hạng phòng đã chọn trong form, kết quả gửi form ở trình duyệt.
- URL đầy đủ, query, UTM thô, `fbclid`/`gclid`, tên miền giới thiệu.
- Ghi màn hình, bản đồ nhiệt, thao tác chuột/phím, thời gian ở trên trang, độ sâu cuộn theo pixel.
- Pixel quảng cáo, GA4, Google Signals, bất kỳ script hay dịch vụ bên thứ ba nào. CSP giữ `connect-src 'self'` (SEC C-1).
- Tuổi, giới tính, quốc tịch **của người xem web**. INV xem số tổng hợp ở Facebook Page Insights / Zalo OA (FB-INV-014). Đội không đưa dữ liệu nào từ đó vào repo.
- Số người duy nhất, hành trình từng người. Mọi tỉ lệ là **trên lượt xem**.

### A7. Trả lời các thẻ SEC (review 26/10)

| Thẻ | Mức | Thuộc | DATA trả lời / trạng thái |
|---|---|---|---|
| FB-R3-SEC-DATA-01 (định tuyến logger) | Major | **OPS** | Không đổi thiết kế. Giao OPS (E2). Open tới khi `check-caddy-landing.sh` có 3 kiểm. |
| FB-R3-SEC-DATA-02 (xóa trường, `ts` tới giờ, ghi file) | Major | **OPS** | Không đổi. Script cộng (B1) **chỉ** đọc `ts`, `request.method`, `request.uri`, `status`; dòng thiếu hoặc thừa khóa cấm ⇒ bỏ dòng, ghi cờ `bad_line`. Giao OPS. |
| FB-R3-SEC-DATA-03 (câu thông báo + dòng chân trang) | Major | **DATA (chữ)** + **FE-LP** (đưa vào mã) + **SEC/OPS** (nhãn mới) | **DATA: Done** – chữ 5 ngôn ngữ ở mục C. Hiện trạng đã đổi: `/privacy/` đã đăng, nên câu vào `privacy.ts` cần **nhãn thông báo mới** (C3). Dòng chân trang vẫn làm, thêm minh bạch. Phần FE-LP/OPS còn Open. |
| FB-R3-SEC-DATA-04 (bất biến module đếm) | Major | **FE-LP** (DATA định nghĩa) | **DATA: Done** – bất biến (a)–(f) đã thành định nghĩa ở A1, A4, A5, và thành tiêu chí FE-LP ở E1. Chặt hơn: bỏ `na`, thêm chặn `navigator.webdriver`. Open tới khi FE-LP gộp. |
| FB-R3-SEC-DATA-05 (lọc + cờ bất thường) | Major | **OPS** (lọc) + **DATA** (luật cờ) | **DATA: Done** – luật cờ ở B1 bước 5. Chỉnh nhỏ so với SEC: luật "một tổ hợp > 50 %" chỉ áp cho sự kiện **khác `pv`** và khi ngày có ≥ 30 sự kiện như vậy. Lý do: ở 100–400 lượt/ngày, `pv/home/<lang chính>/direct/m` có thể chiếm > 50 % một cách bình thường; luật gốc sẽ báo động giả mỗi ngày. Bơm `pv` vẫn bị luật 1 (> 20 × trung vị) bắt. **SEC xác nhận chỉnh này.** Phần lọc phía máy chủ thuộc OPS, Open. |
| FB-R3-SEC-DATA-06 (roll, xóa sau khi cộng) | Minor | **OPS** | DATA định nghĩa "cộng xong một ngày" ở B1 bước 6. Giao OPS. |
| FB-R3-SEC-DATA-07 (`LANDING_EVENTS=off` ngoài production) | Minor | **OPS** | Không đổi. Giao OPS. |
| FB-R3-SEC-DATA-08 (`no-store`, header, không `Set-Cookie`) | Minor | **OPS** | Không đổi. Giao OPS. |
| FB-R3-SEC-DATA-S1 (UTC → ngày VN) | Suggestion | **DATA** | **Done** – B1 bước 2: script đổi `ts` (UTC, tới giờ) sang `+07:00` rồi cộng theo ngày VN. Chạy 00:15 VN. Không cài `tzdata` vào ảnh. |
| FB-R3-SEC-DATA-S2 (email chỉ số tổng) | Suggestion | **DATA** (nội dung) + **OPS** (gửi) | **Done** – B3: tóm tắt tuần chỉ có bảng số tổng + nhận xét; không đính kèm log thô; CSV (nếu đính kèm) đúng 7 cột; gửi hộp thư chung trên tên miền OTTIMO; thông tin SMTP lấy từ secret có sẵn trên máy chủ. |

Checklist SEC mục 5 giữ nguyên, sửa **dòng 3**: "Câu đếm trong `privacy.ts` 5 ngôn ngữ + **nhãn thông báo mới đã đăng bằng `publish-privacy-notice.sh --apply`** + dòng chân trang 5 ngôn ngữ, đều có **trước khi** `LANDING_EVENTS=on`".

## B. Cộng theo ngày và tóm tắt tuần

### B1. Script cộng `landing-events-daily` (OPS viết, DATA nghiệm số)

Mỗi ngày 00:15 giờ VN (17:15 UTC), qua systemd timer trên **stack production** (SEC FB-07), script làm:

1. Đọc mọi file trong volume `landing-events` (file đang ghi và các file đã xoay) có dòng của **ngày VN hôm qua**, tức `ts` từ `D-1T17Z` tới `DT16Z` theo UTC.
2. Với mỗi dòng JSON:
   - kiểm khóa: chỉ cho phép `level`, `ts`, `logger`, `msg`, `request{proto, method, host, uri}`, `bytes_read`, `size`, `status`. Có khóa cấm (`remote_ip`, `client_ip`, `remote_port`, `headers`, `tls`, `duration`) ⇒ **không** đếm dòng đó, ghi cờ `bad_line`, báo OPS;
   - `status = 204`, `method = POST`, `uri` khớp regex A2;
   - `ts` khớp `^\d{4}-\d{2}-\d{2}T\d{2}Z$` → cộng 7 giờ → ngày VN.
3. Tách `uri` thành 5 đoạn và kiểm cặp `event × pos` theo `track-allowlist.json`. Ngoài bảng ⇒ đếm vào cờ `invalid_pair`, không vào CSV.
4. Cộng thành dòng `date,event,pos,lang,src,dev,count`. Bỏ tổ hợp có `count = 0`. Ghi theo kiểu **thay cả ngày**: xóa các dòng cũ của ngày đó rồi ghi lại, nên chạy lại vẫn an toàn.
5. **Cờ bất thường** (SEC FB-05, DATA chỉnh), ghi vào `landing-daily-flags.csv`:
   - `spike`: tổng sự kiện của ngày > 20 × trung vị tổng 7 ngày trước. Cần ≥ 7 ngày có dữ liệu; chưa đủ ⇒ `baseline_short`, không gắn `spike`;
   - `dominant`: một tổ hợp 5 đoạn **khác `pv`** chiếm > 50 % số sự kiện khác `pv` của ngày, **và** ngày có ≥ 30 sự kiện khác `pv`;
   - `invalid_pair` (> 0), `bad_line` (> 0): ghi số đếm.
6. "Cộng xong một ngày" = bước 4 ghi xong **và** đọc lại CSV thấy tổng của ngày đó bằng số dòng hợp lệ đã đếm. Khi đó mới xóa các file đã xoay chứa **trọn** ngày đó (SEC FB-06). Không xóa file đang ghi. `roll_keep_for 168h` là mức trần khi script lỗi.

### B2. Định dạng CSV

`landing-daily.csv` – đúng 7 cột, UTF-8, có dòng tiêu đề, phân cách dấu phẩy, không ngoặc kép (mọi giá trị là hằng số ASCII):

```
date,event,pos,lang,src,dev,count
2026-12-15,pv,home,ru,direct,m,<n>
2026-12-15,sec,rooms,ru,direct,m,<n>
2026-12-15,zalo,sticky,vi,facebook,m,<n>
```

| Cột | Kiểu | Ràng buộc |
|---|---|---|
| `date` | `YYYY-MM-DD` | ngày theo giờ Việt Nam |
| `event`, `pos`, `lang`, `src`, `dev` | chuỗi | thuộc `track-allowlist.json` (cặp `event × pos` hợp lệ) |
| `count` | số nguyên ≥ 1 | số tín hiệu hợp lệ |

`landing-daily-flags.csv`: `date,flag,value,baseline` (ví dụ `2026-12-15,spike,<n>,<n>`). Chỉ có số, không có dòng log.

Lưu trữ:
- Cả hai CSV nằm trong volume `landing-events` (thư mục `daily/`, quyền `0600`/`0640` cho người chạy script), trên VPS ở Việt Nam, đi theo bản sao lưu hằng ngày. **Không** vào repo.
- Giữ không thời hạn: chỉ là số tổng, không phải dữ liệu cá nhân.
- **Log thô `/e/`: tối đa 7 ngày** (`roll_interval 24h`, `roll_keep_for 168h`, `roll_size 10MiB`, `roll_keep 10`; xóa sớm hơn sau khi cộng xong – B1 bước 6). Log thô **không** vào bản sao lưu (OPS loại thư mục log thô khỏi `backup.sh`).

### B3. Tóm tắt tuần (ORC trình INV)

- Script `landing-events-weekly` (OPS) chạy sáng thứ Hai 08:00 VN, đọc CSV, tính tuần **thứ Hai–Chủ nhật** vừa qua so với tuần trước.
- Đầu ra là văn bản thuần, gửi hộp thư chung OTTIMO qua SMTP relay có sẵn (SEC S2). ORC dán nguyên văn khi trình INV.
- Ngày có cờ `spike`/`dominant` **không** tính vào so sánh và được nêu tên.
- Đầu ra **không** commit vào repo.
- Email theo Brand Guidelines: chữ Ink trên nền Ivory, tiêu đề Lora, nội dung Be Vietnam Pro, một đường kẻ Light Oak, không emoji, không chữ in hoa để nhấn.

Khuôn (tiếng Việt, vì người đọc là INV; số thật thay `<n>`):

```
OTTIMO – ottimo.vn, tuần <dd/mm>–<dd/mm>  (so với tuần trước)

1. Lượt vào trang (không tính lượt chuyển trang nội bộ)   <n>   (<±x %>)
   Lượt xem trang (tính cả đổi ngôn ngữ, trang privacy)    <n>
2. Nguồn (lượt vào):   google <n> · facebook <n> · zalo <n> · instagram <n> · qr <n> · khác <n> · không rõ <n>
3. Ngôn ngữ trang:     EN <n> · VI <n> · KO <n> · ZH <n> · RU <n>      Thiết bị: di động <x %> · máy tính <x %>
4. Kéo tới mục (trên 100 lượt xem trang chủ):
   Why <n> · Rooms <n> · Amenities <n> · Location <n> · Plan your stay <n> · FAQ <n> · Contact <n>
5. Hạng phòng – mở ảnh / hỏi phòng:
   City Studio <n>/<n> · Garden Studio <n>/<n> · Premium One-Bedroom <n>/<n> · Signature Two-Bedroom <n>/<n>
6. Bấm "Plan your stay" <n> (trên 100 lượt xem: <n>) – hero <n> · header <n> · menu <n> · thanh đáy <n> · location <n>
   Bắt đầu điền form <n> · Yêu cầu nhận trong Desk <n>
7. Liên hệ: Zalo <n> · gọi <n> · WhatsApp <n> · Telegram <n> · Viber <n> · email <n>   (trên 100 lượt xem: <n>)
8. Khác: Maps <n> · chép địa chỉ <n> · Facebook <n> · đổi ngôn ngữ <n> · 3 câu FAQ mở nhiều nhất: <câu> <n>, …
9. Ghi chú dữ liệu: <ngày có dấu hiệu bất thường, chưa tính> · <số ngày thiếu dữ liệu>

Nhận xét (tối đa 5 dòng): <DATA hoặc ORC viết>
Tìm kiếm Google: xem Search Console (lượt hiển thị, lượt nhấp, từ khóa).
"Lượt" không phải "người": một người tải lại trang được đếm hai lần.
```

- Dòng 6 "Yêu cầu nhận trong Desk" là **số đếm** `website_booking_request` theo ngày tạo, lấy bằng truy vấn đếm chỉ đọc. Không lấy tên, mã hay nội dung.
- 4 tuần đầu: không đặt mục tiêu. Sau 4 tuần, DATA đề xuất mục tiêu ⇒ ESC theo SKILL.
- Định nghĩa W-12 (đổi ngôn ngữ) và W-13 (FAQ) bổ sung vào bảng W của đề xuất 26/10. Cập nhật `product/docs/metrics-definitions.md` cùng lúc FE-LP gộp (việc DATA, 0,1 ngày).

## C. Dòng chân trang và câu trong thông báo xử lý dữ liệu

### C1. Câu trong `privacy.ts`, mục Cookies

Câu được thêm **ngay sau** câu hiện có "This website sets no cookies…" của từng ngôn ngữ, trước câu về lựa chọn ngôn ngữ hoặc sau nó, tùy cấu trúc đoạn. Có thể là phần tử mới của mảng `p`.

| Ngôn ngữ | Câu | Nguồn |
|---|---|---|
| EN | To see how the website is used, we count page views and taps as daily totals only – without cookies, IP addresses or anything that identifies you. | **Nguyên văn** SEC mục 6 (Phụ lục A) |
| VI | Để biết website được xem thế nào, OTTIMO chỉ đếm tổng lượt xem và lượt bấm theo ngày – không dùng cookie, không lưu địa chỉ IP hay bất cứ thông tin nào nhận diện bạn. | **Nguyên văn** SEC mục 6 (Phụ lục B) |
| KO | 웹사이트 이용 현황을 파악하기 위해 페이지 조회와 클릭을 일별 합계로만 집계합니다. 쿠키, IP 주소 또는 고객님을 식별할 수 있는 정보는 사용하지 않습니다. | Bản nháp DATA – **CPY biên tập, SEC duyệt** |
| ZH | 为了解网站的使用情况，我们仅按每日总数统计页面浏览和点击次数，不使用 Cookie，不记录 IP 地址，也不使用任何可识别您身份的信息。 | Bản nháp DATA – **CPY biên tập, SEC duyệt** |
| RU | Чтобы понимать, как используется сайт, мы считаем просмотры страниц и нажатия только в виде общих итогов за день — без файлов cookie, IP-адресов и любых данных, по которым можно вас узнать. | Bản nháp DATA – **CPY biên tập, SEC duyệt** |

- Bản KO/ZH/RU giữ đủ 3 ý SEC yêu cầu: chỉ số tổng theo ngày; không cookie; không IP hay định danh.
- Xưng hô theo đoạn Cookie hiện có của từng ngôn ngữ: KO "고객님", ZH "您", RU "вы" viết thường.
- Câu "taps" ở EN giữ nguyên văn đã duyệt. Trên máy tính đó là "click", nhưng đổi chữ thì phải SEC đọc lại.

### C2. Dòng chân trang

Đặt trong `f-base`, cạnh link "Privacy notice", chữ Stone/Ivory theo nền Ink của footer. Một dòng, không biểu tượng, không emoji. Khóa mới `footer.counting`:

| Ngôn ngữ | Chữ |
|---|---|
| EN | No cookies. Visits are counted as daily totals only. |
| VI | Không dùng cookie. Lượt truy cập chỉ được đếm thành tổng theo ngày. |
| KO | 쿠키를 사용하지 않습니다. 방문은 일별 합계로만 집계합니다. |
| ZH | 本网站不使用 Cookie，访问量仅按每日总数统计。 |
| RU | Без файлов cookie. Посещения учитываются только как общие итоги за день. |

- Brand Guidelines: ngắn, điềm tĩnh, tiếng Anh dẫn, không emoji.
- KO/ZH/RU: CPY biên tập. UXD xác nhận vị trí và độ tương phản (AA trên Ink).
- Dòng này **không** thay câu trong thông báo. SEC FB-03 chỉ bắt buộc nó khi `/privacy/` chưa đăng; nay vẫn nên có vì người xem thấy ngay mà không phải mở trang thông báo.

### C3. Có cần `privacy_notice_version` mới không? **Có.**

- Thêm câu C1 làm đổi chữ và byte của 5 trang `/privacy/`. Quy tắc `privacy.ts`: "Never reuse a label for different text" ⇒ **nhãn mới** `VERSION` (ví dụ `2026-12-<dd>`, ngày SEC duyệt chữ), **một nhãn cho cả 5 ngôn ngữ** (lockstep).
- **Không** đổi `CHAT_DETAILS_MIN_NOTICE_VERSION` (`CONST_ROWS ≥ 1` trên production).
- Trước khi đăng: decision-log có dòng SEC duyệt chữ mới (yêu cầu GCHAT-03 trong `privacy.ts`).
- Form gửi `consentVersion = VERSION`. Từ lúc deploy image mới tới lúc `publish-privacy-notice.sh --apply` xong, form không nhận yêu cầu (máy chủ chưa có nhãn mới). Trang chuyển sang khối Zalo/gọi. OPS chạy publish **ngay sau** deploy, như lượt 16/11.
- Thứ tự phát hành bắt buộc, để `/e/` không bao giờ chạy trước khi thông báo có câu đếm (SEC FB-03):
  1. Build landing có module đếm + câu C1 + dòng C2 + nhãn mới.
  2. Staging: `LANDING_EVENTS=off`. QA, rồi INV OK.
  3. Production `deploy-landing.sh` với `LANDING_EVENTS=off`.
  4. `publish-privacy-notice.sh --version <nhãn mới>`, chạy thử rồi `--apply`. Phải supersede `2026-11-16` đủ 5 ngôn ngữ.
  5. Đặt `LANDING_EVENTS=on`, khởi động lại riêng container landing.
  6. Kiểm: một `POST /e/1/pv/home/en/direct/d` → 204, có trong file events, không có trên stdout.

## D. Báo cáo nhân khẩu học khách từ Desk (chỉ số tổng)

### D1. Trường có trong schema

| Cần | Có? | Bảng.cột | Ghi chú |
|---|---|---|---|
| Quốc tịch | Có | `guest.nationality_code` (ISO alpha-2, chữ rõ) | Còn `guest_document.nationality_code` (chữ rõ) nhưng là dữ liệu khai báo lưu trú. **Không dùng** cho thống kê nếu SEC chưa cho phép. |
| Ngày sinh | Có, thưa | `guest.date_of_birth` (chữ rõ) | Hồ sơ nguồn `document` chỉ giữ ngày sinh khi có đồng ý P05 (CHECK 0055). Hồ sơ bị ẩn danh thì về NULL (0081). `guest_document.date_of_birth_enc` mã hóa ⇒ **không** đọc. Dự kiến nhiều `unknown`. |
| Giới tính | Có | `guest.gender` (male/female/other) | **Không đưa vào báo cáo**: không nằm trong 4 chiều FB-INV-014; giảm thiểu dữ liệu. INV muốn thì ORC hỏi khi trình kết quả. Thêm một chiều là việc 5 phút, SEC đọc lại. |
| Ngắn / dài ngày | Có | `reservation.stay_type` (short/long) | |
| Kênh đặt | Có | `channel.channel_group` (direct/agent/ota/internal) + `channel.code` | |
| Nguồn trực tiếp | Có | `reservation.direct_source` (website, zalo_phone, walk_in, returning, sales_staff) + `direct_sub_source` (facebook, instagram, google, zalo, qr, other) | `direct_sub_source` chỉ có khi `direct_source = website`. Nối được với `src` của bộ đếm web theo tháng. |
| Ngày đến | Có | `reservation.arrival_date`, `departure_date` | |
| Người trong đơn | Có | `reservation.booker_guest_id` + `reservation_guest` (role `companion` có `guest_id`; `child` mã hóa) | Trẻ em không đếm. |

### D2. Truy vấn

Tệp: **`product/infra/server/guest-demographics-monthly.sql`**. Cùng chỗ các SQL chỉ đọc hiện có (`us155-smoke-counts.sql`, `backup-counts.sql`); repo không có thư mục `sql/`.

- `BEGIN TRANSACTION READ ONLY` … `ROLLBACK`, `statement_timeout 60s`, `lock_timeout 5s`, `ON_ERROR_STOP`.
- Tham số `psql -v`: `property` (mã cơ sở), `from_month`, `to_month` (`YYYY-MM`).
- Đếm ai: người lớn của lượt ở thật (đơn `in_house`/`checked_out`) – người đặt + người đi cùng. Hồ sơ gộp quy về hồ sơ còn lại.
- Hai cơ sở mỗi tháng:
  - `arrival`: khách **đến** trong tháng;
  - `in_house`: khách **có ở** ít nhất một đêm trong tháng. Với 10 căn ở dài hạn, cơ sở này có ý nghĩa hơn, vì số khách mới đến mỗi tháng rất nhỏ.
- Một người đếm một lần/tháng/cơ sở. Nhiều lượt ở trong tháng ⇒ lấy thuộc tính của lượt đến muộn nhất.
- Chiều **một chiều**, không bảng chéo: `total`, `nationality_group`, `age_band`, `stay_type`, `channel_group`, `channel`, `website_source`.
- Nhóm quốc tịch: `VN`, `RU`, `KR`, `CN` (khớp ngôn ngữ landing), `eeca_other` (Đông Âu – Trung Á khác), `asia_other`, `europe`, `americas`, `oceania`, `other`, `unknown`.
- Nhóm tuổi: `<25`, `25-34`, `35-44`, `45-54`, `55-64`, `65+`, `unknown`. Tuổi tròn năm tại ngày đầu tháng (`in_house`) hoặc ngày đến (`arrival`). **Không** in tuổi hay ngày sinh.
- Đầu ra: `month | basis | dimension | value | guests`.

**Ngưỡng ô nhỏ k = 3:**
- ô < 3 khách in `<3`;
- nếu một chiều có **đúng một** ô < 3, ô nhỏ kế tiếp cũng in `<3` (chặn phép trừ "tổng − các ô còn lại");
- tháng có tổng < 3 chỉ in dòng `total = <3`, không in phân rã.

Không có trong đầu ra: tên, mã khách, mã đơn, mã OTA, liên hệ, số giấy tờ, ngày sinh, tuổi chính xác, giới tính, tiền (doanh thu, giá, cọc, hoa hồng).

Rủi ro còn lại:
- So hai tháng liền nhau (`in_house` tháng t và t+1) vẫn có thể đoán "có một khách quốc tịch X vừa đến/đi".
- Giảm thiểu: kết quả **chỉ INV xem**; không gửi qua kênh chat nhóm; không lưu vào repo, Drive dùng chung hay email.
- Nếu INV cần lưu, ORC đề nghị lưu ở chỗ riêng của INV.

**Chưa chạy thử**: máy DATA không có Postgres/Docker lúc viết. OPS/QA chạy trên DB dev với dữ liệu mẫu DS-E trước (E2, E3).

Cách chạy và cách trình:
- OPS viết wrapper `bin/guest-demographics.sh --property <code> --from YYYY-MM --to YYYY-MM`, theo mẫu `us155-smoke-counts.sh`:
  - kiểm tham số bằng regex, tối đa 24 tháng;
  - truyền bằng `psql -v`, không ghép chuỗi;
  - in ra terminal, **không** ghi vào `state/`, log hay bản sao lưu.
- SEC đọc SQL + wrapper **trước lần chạy production đầu tiên**. Câu hỏi cho SEC: dùng `guest.nationality_code` và `guest.date_of_birth` cho thống kê tổng hợp nội bộ có khớp mục đích trong thông báo cho khách lưu trú không.
- ORC trình kết quả cho INV trong chat dạng bảng, không ghi vào tệp nào của repo.

## E. Chia việc FE-LP và OPS

Phát hành: kênh landing riêng (`landing-v*`), không đụng Desk. Staging và production đều cần INV OK (FB-INV-014).

### E1. FE-LP – module đếm, chữ, nhãn thông báo

Việc:
1. `src/lib/track-allowlist.json` (A2, A3) và script sinh regex `scripts/track-regex.mjs`.
2. `src/scripts/track.ts`:
   - `sourceGroupOf`, `deviceOf`, `send`, chống trùng trong bộ nhớ;
   - bắn `pv`, `sec`, `faq`, `gallery`, `form_start`, click ủy quyền;
   - nạp từ `main.ts`; `form_start` móc vào bộ nghe `focusin` sẵn có trong `booking-form.ts`.
3. `data-track` trên Hero, Header (desktop + menu di động + danh sách ngôn ngữ), StickyBar, Rooms, Location, Book (khối Zalo/gọi), Contact, Footer, LangSuggest.
4. Câu C1 vào `privacy.ts` 5 ngôn ngữ (KO/ZH/RU sau CPY). `VERSION` mới; `CHAT_DETAILS_MIN_NOTICE_VERSION` không đổi.
5. Khóa `footer.counting` 5 ngôn ngữ + hiển thị trong `Footer.astro`.
6. `robots.txt`: thêm `Disallow: /e/`.

Tiêu chí nghiệm thu:
- AC1: mọi URL module sinh ra khớp regex A2 **và** cặp có trong JSON. Regex sinh từ JSON trùng từng ký tự với regex trong `Caddyfile.landing` (CI).
- AC2: không cookie, không khóa mới trong `localStorage`/`sessionStorage`/IndexedDB sau khi tải, cuộn, bấm mọi nút. Khóa ngôn ngữ đã có không đổi hành vi.
- AC3: request `/e/` chỉ tới cùng origin, `POST`, không query, `Content-Length` 0; 0 request tới tên miền ngoài; 0 vi phạm CSP; `security-headers.json` không đổi.
- AC4: GPC bật ⇒ 0 request `/e/`. `navigator.webdriver` true ⇒ 0 request.
- AC5: `pv` đúng 1 lần mỗi lượt tải (kể cả khi mở tab nền rồi mới xem; quay lại từ bfcache không thêm). `sec`/`faq`/`gallery`/`form_start` tối đa 1 lần mỗi khóa. Bấm đúp trong 1 giây = 1.
- AC6: `src` đúng bảng A4 với bộ ca chung của `subSourceOf` + ca `self`; `lang` theo `<html lang>` (`zh-Hans` → `zh`); `dev` theo mốc 768 px.
- AC7: `check:dist` – mọi link liên hệ, Maps, Facebook và mọi link tới `#book` trên trang chủ 5 ngôn ngữ có `data-track` hợp lệ; dòng `footer.counting` có trên mọi trang khi module đếm có trong bundle; 5 trang privacy có đúng một nhãn mới và câu C1; build `booking-preview` không chứa module đếm.
- AC8: JS lần tải đầu trang chủ vẫn ≤ 15 KB gzip (ADR-014 mục 9) khi form không hiện. Module đếm ≤ 2 KB gzip.
- AC9: trang vẫn chạy đủ khi không có JavaScript (không có gì đổi với nojs).

Test:
- unit (vitest): `sourceGroupOf` (≥ 20 ca), `deviceOf`, sinh URL, cặp JSON, chống trùng, GPC/webdriver, slug JSON = slug `en.ts`;
- dist: AC7;
- E2E Playwright trên `astro preview` với header thật, ghi đè `navigator.webdriver = false` bằng `addInitScript`:
  - tải `/`, `/ru/`, `/zh/` ⇒ đúng một `pv` mỗi trang, đúng `lang`;
  - cuộn hết trang ⇒ 7 `sec`;
  - mở ảnh một hạng ⇒ `gallery/<slug>`;
  - bấm Zalo ở thanh đáy (khung 390 px) ⇒ `zalo/sticky/…/m`;
  - đổi ngôn ngữ ⇒ `lang/header` rồi `pv/home/<lang mới>/self`;
  - `?utm_source=facebook` ⇒ `src = facebook`;
  - GPC ⇒ 0 request;
  - không cookie, không storage, 0 lỗi CSP.

Ước công: **1,5 ngày agent** (+0,25 CPY cho KO/ZH/RU của C1, C2).

### E2. OPS – Caddy, log, cộng, tóm tắt, wrapper nhân khẩu học

Việc:
1. `Caddyfile.landing` theo SEC mục 3a:
   - `log main` (giữ bộ lọc hiện tại) + `log events` ghi file;
   - `log_name main` cấp site, `log_name events` chỉ trong route hợp lệ;
   - matcher theo A2 + điều kiện FB-05;
   - `Sec-GPC` ⇒ 204 + `log_skip`; sai ⇒ `log_skip` + 404;
   - `Cache-Control: no-store`, `import landing_headers`;
   - biến `LANDING_EVENTS` (mặc định `off` ⇒ 204 + `log_skip`).
2. Volume `landing-events` gắn rw vào `/data/events`, container vẫn `read_only`, file `0600`; `roll_interval 24h`, `roll_keep_for 168h`, `roll_size 10MiB`, `roll_keep 10`. Loại log thô khỏi `backup.sh`; giữ `daily/*.csv` trong bản sao lưu.
3. `infra/ci/check-caddy-landing.sh` thêm các kiểm:
   - 3 kiểm định tuyến log (FB-01);
   - khóa cấm và dạng `ts` (FB-02);
   - 404 cho: query, `GET`, thân khác rỗng, `Sec-Fetch-Site: cross-site`, `Origin` lạ, giá trị ngoài danh sách;
   - 204 + không ghi cho `Sec-GPC: 1` và cho `LANDING_EVENTS=off`;
   - `no-store`, đủ header bảo mật, không `Set-Cookie` (FB-08);
   - regex Caddy = regex sinh từ `track-allowlist.json`.
4. Script `landing-events-daily` (B1, B2) + systemd timer 00:15 VN, chỉ trên production; chạy bằng người dùng quyền tối thiểu; chạy lại cùng ngày cho cùng kết quả.
5. Script `landing-events-weekly` (B3) + timer thứ Hai 08:00 VN; gửi hộp thư chung bằng secret SMTP sẵn có; có chế độ `--print` để ORC lấy văn bản.
6. Đếm `website_booking_request` theo ngày tạo, chỉ đọc, chỉ số (cho dòng 6 của B3).
7. Wrapper `bin/guest-demographics.sh` (D2) + test với `PN_TEST_DC` như các wrapper khác; từ chối khi thiếu hay sai tham số.
8. Runbook phát hành theo C3 bước 1–6.

Tiêu chí nghiệm thu:
- AC1: checklist SEC mục 5 dòng 1, 2, 5–8 đạt bằng `check-caddy-landing.sh` trong CI.
- AC2: trang thường vẫn ghi stdout với IP /24 như cũ (log `main` không đổi so với trước).
- AC3: file events chỉ có khóa cho phép; `ts` tới giờ; không IP, cổng, header, TLS, `duration`.
- AC4: script cộng với bộ log mẫu (do QA dựng) ra đúng CSV mẫu từng dòng, gồm:
  - ranh giới ngày VN (dòng `16Z` thuộc ngày VN sau, dòng `17Z` cũng vậy);
  - `invalid_pair`, `bad_line`, `spike`, `dominant`, `baseline_short`;
  - chạy lại không nhân đôi.
- AC5: sau khi cộng xong, file đã xoay chứa trọn ngày đó bị xóa. Không có file log thô nào cũ hơn 7 ngày (kiểm trong `ops-check.sh`).
- AC6: staging `LANDING_EVENTS=off` ⇒ không có file events, không có timer.
- AC7: tóm tắt tuần đúng khuôn B3, không đính kèm log thô, ngày có cờ bị loại khỏi so sánh.
- AC8: `guest-demographics.sh` chạy trên DB dev (DS-E) ra đúng 5 cột; không cột nào ngoài danh sách; ô < 3 in `<3`; luật ô nhỏ thứ hai hoạt động; giao dịch là READ ONLY và kết thúc bằng ROLLBACK.

Test:
- `check-caddy-landing.sh` (CI);
- test shell cho 2 script cộng/tóm tắt với log mẫu;
- `test/guest-demographics.test.sh` với dữ liệu mẫu có đủ các ca:
  - tháng tổng < 3;
  - chiều có đúng một ô < 3;
  - hồ sơ đã gộp;
  - người đi cùng bị gỡ (`removed_at`);
  - trẻ em;
  - đơn `cancelled`/`no_show`;
  - một khách ở hai lượt trong tháng.

Ước công: **2 ngày agent** (Caddy + kiểm 0,75; script cộng + cờ + xóa 0,5; tóm tắt tuần 0,25; wrapper nhân khẩu học + test 0,25; runbook 0,25).

### E3. Vai khác (để ORC lập kế hoạch)

| Vai | Việc | Ngày agent |
|---|---|---|
| SEC | Review đặc tả này (chỉnh luật `dominant`, câu KO/ZH/RU, SQL D2 + câu hỏi mục đích); duyệt nhãn thông báo mới (dòng decision-log); review diff FE-LP + OPS trước tag `landing-v*` | 0,5–0,75 |
| CPY | Biên tập KO/ZH/RU của C1, C2 | 0,25 |
| UXD | Vị trí, độ tương phản dòng chân trang | 0,1 |
| QA | Log mẫu + CSV mẫu cho OPS AC4; E2E landing; kiểm staging; smoke production theo C3 bước 6 | 0,75 |
| DATA | Cập nhật `metrics-definitions.md` (W-12, W-13); đối chiếu CSV với log thô 2 tuần đầu; viết nhận xét 4 tuần đầu; đề xuất mục tiêu sau 4 tuần | 0,5 (rải trong 4 tuần) |
| INV/OWN | Bản ghi DNS TXT cho Search Console ở Mắt Bão (giữ nguyên MX/TXT hiện có); gắn link UTM theo DOM 6.3 cho fanpage, Google Business Profile, Zalo OA, QR | 15–30 phút |

Tổng phần đội: khoảng **5,5–6 ngày agent**, chạy song song FE-LP ‖ OPS sau khi SEC duyệt đặc tả.

## 6. Quyết định DATA tự chốt (đề nghị ORC ghi decision-log)

- Từ điển sự kiện C+ phiên bản 1: 15 sự kiện, ngữ pháp `/e/1/…`, bảng cặp A3, regex A2.
- So với đề xuất 26/10:
  - thêm `self`, `why`, `room`, `addr`, `faq`, `notfound`;
  - 5 ngôn ngữ;
  - bỏ `na`;
  - chặn `navigator.webdriver`.
- Luật cờ `dominant` chỉ cho sự kiện khác `pv` khi ngày có ≥ 30 sự kiện như vậy (SEC xác nhận).
- Báo cáo nhân khẩu học: ngưỡng k = 3, có chặn ô thứ hai; chỉ chiều một chiều; không giới tính.

## 7. Giả định

- [GIẢ ĐỊNH] `reservation.booker_guest_id` là người ở thật trong đa số đơn. Đơn công ty đặt hộ sẽ đếm người đặt. DOM xác nhận nếu cần.
- [GIẢ ĐỊNH] Gộp hồ sơ chỉ một tầng (`merged_into_id` trỏ thẳng tới hồ sơ còn lại).
- [GIẢ ĐỊNH] Thứ tự câu FAQ giống nhau ở 5 ngôn ngữ, như cấu trúc `copy.test.ts` hiện kiểm cho hạng phòng. FE-LP thêm test cho FAQ nếu chưa có.
- [GIẢ ĐỊNH] Lượng truy cập vẫn trong khoảng ADR-014 mục 8 (chưa có số thật). Ngưỡng cờ có thể chỉnh sau 4 tuần.
- [GIẢ ĐỊNH] Trang privacy và 404 dùng chung `Base.astro`, nên nạp cùng `main.ts`.
