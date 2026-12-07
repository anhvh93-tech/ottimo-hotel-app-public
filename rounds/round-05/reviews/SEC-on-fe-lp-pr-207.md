# SEC review – FE-LP PR #207 "FB-INV-014: landing anonymous visit counting (C+)"

- Người review: SEC | Ngày: 08/12/2026 | Round 5 – Bước Review.
- Đối tượng: PR #207, nhánh `r5-fb-inv-014-fe-lp`, head `7d4d7acb`. Đọc qua `gh pr diff 207` và `git show 7d4d7acb:<tệp>`. Chạy `scripts/track-regex.mjs` trên một worktree tách riêng ở head này.
- Đối chiếu:
  - `rounds/round-05/reviews/SEC-on-fb-inv-014-spec.md`: mục 2.3, mục 5 (dòng 3, 4, 9), thẻ R5-04 và R5-07;
  - `rounds/round-03/reviews/SEC-on-web-analytics.md`: thẻ R3-03, R3-04, mục 6 (Phụ lục A/B);
  - `rounds/round-05/fb-inv-014/DATA-spec.md`: A1–A5, dòng 43 (regex A2);
  - `rounds/round-05/reviews/CPY-on-fb-inv-014-copy.md` mục 1;
  - decision-log 08/12 (SEC duyệt chữ C1; INV chấp nhận rủi ro bản dịch KO/ZH/RU, RU "идентифицировать вас");
  - `product/infra/caddy/Caddyfile.landing` trên `main` (chưa có route `/e/`);
  - báo cáo FE `rounds/round-05/responses/FE-LP-fb-inv-014.md`.
- CI trên `main` đang đỏ vì `pnpm audit`, không liên quan PR này. SEC dựa vào kết quả chạy local FE báo: 402 unit đạt, 1 bỏ qua; `astro check` 0 lỗi; `check:dist` đạt; Playwright 173 đạt. SEC không chạy lại toàn bộ bộ test. Phần SEC tự kiểm bằng máy là regex (so từng byte) và chữ (so từng ký tự).
- Tệp này không chứa số liệu production, dữ liệu khách hay IP.

## 1. Kết luận

**ĐẠT CÓ ĐIỀU KIỆN.** Blocker: 0. Major: 1. Minor: 0. Suggestion: 3.

- **Mã FE-LP đạt cả 10 điểm ORC yêu cầu kiểm** (mục 2). SEC không yêu cầu FE sửa gì trước khi gộp.
- Thẻ Major 01 không nằm trong mã của PR. Nó nằm ở thứ tự phát hành: image landing có module đếm không được lên production khi `Caddyfile.landing` trên máy chủ chưa có route `/e/`. Thẻ này chặn **gắn tag `landing-v*`**, không chặn **gộp PR**. Điều kiện: ORC không gắn tag trước khi OPS đóng thẻ.
- Thẻ đã đóng ở phần FE-LP:
  - FB-R3-SEC-DATA-04 (bất biến module đếm);
  - FB-R5-SEC-DATA-04 (chép đúng bản chốt CPY);
  - FB-R5-SEC-DATA-07 (không có công tắc test trong bundle).
- FB-R3-SEC-DATA-03: phần FE xong. Phần còn lại là việc ORC và OPS: ghi decision-log dòng nhãn (mục 4), chạy `--apply`, làm lệnh bật `on` tự kiểm theo R5-05.

## 2. Kết quả theo 10 điểm kiểm

| # | Điểm kiểm | Kết quả | Căn cứ |
|---|---|---|---|
| 1 | Không cookie, không lưu trữ trình duyệt | **Đạt** | `track.ts` chỉ dùng `Set`/`Map` trong bộ nhớ của lượt tải, không gọi `document.cookie`, `localStorage`, `sessionStorage` hay IndexedDB. `checkThirdParty` vẫn cấm `document.cookie` trong mọi JS. Unit test "sets no cookie and writes no browser storage". E2E TC-LP-041 kiểm `context.cookies()` rỗng, hai kho rỗng, request không có header `cookie`. Cookie của API là host-only, không có `Domain` (test `identity.test.ts`), nên `sendBeacon` (luôn gửi kèm credentials) không mang cookie nào tới `/e/`. |
| 2 | CSP không đổi | **Đạt** | PR không sửa `security-headers.json`, `headers.mjs` hay `Caddyfile.landing`. CSP vẫn là `connect-src 'self'`, `script-src 'self'`. Module là tệp `/_astro/*.js` ngoài, không thêm inline. E2E kiểm 0 vi phạm CSP và 0 request ra ngoài. |
| 3 | POST rỗng, cùng origin | **Đạt** | `beacon()` gọi `sendBeacon(path)` không đối số thứ hai. Nếu không có `sendBeacon` thì gọi `fetch(path, {method:'POST', keepalive, credentials:'omit', cache:'no-store'})`, không thân. Không có cả hai thì không gửi. Đường dẫn là tương đối. Không query, không header tự thêm. E2E kiểm `method`, `search = ''`, `origin`, `postData` rỗng, `content-length` 0, status 204. |
| 4 | Bỏ qua khi GPC và `webdriver` | **Đạt** | `blocked()` trả `true` khi `globalPrivacyControl === true` hoặc `webdriver === true`. Khi đó `startTracking` trả về trước khi gắn bất kỳ bộ nghe nào. E2E TC-LP-040: context mặc định (`webdriver` = true) gửi 0 request; GPC gửi 0 request. Phần đọc header `Sec-GPC` phía máy chủ là việc OPS (mục 5 dòng 5). |
| 5 | Allowlist và bộ sinh regex khớp A2 | **Đạt, khớp từng byte** | SEC chạy `node scripts/track-regex.mjs` tại `7d4d7acb` rồi so với dòng 43 của `DATA-spec.md`: **giống hệt**. JSON có 17 tên `event`, đúng các cặp của bảng A3, không có `na`. `positions` là hợp các danh sách, đã có test. Bộ sinh từ chối mọi giá trị ngoài `^[a-z0-9_-]+$`, nên không chèn được ký tự đặc biệt của regex. Module chỉ gửi khi `isPair` và 3 chiều còn lại đều nằm trong danh sách; `isPair` bỏ qua khóa prototype, có test. `--check` báo lỗi khi Caddyfile không có regex hoặc có regex khác. |
| 6 | Chặn công tắc test | **Đạt** | `track.ts` không có tham số, biến môi trường hay khóa `window.*` nào bật/tắt việc gửi, ngoài GPC và `webdriver`. Tham số `win` chỉ để test, còn production gọi `startTracking()` không đối số. `checkTracking` cấm 9 chuỗi trong **mọi** tệp JS của mọi bản build: `addInitScript`, `__TRACK`, `__track`, `trackDebug`, `TRACK_FORCE`, `forceTrack`, `LANDING_EVENTS`, `globalPrivacyControl=!1`, `webdriver=!1`. Lệnh ghi đè `webdriver` chỉ có trong `counting.landing.spec.ts`. |
| 7 | Câu C1 và dòng chân trang, 5 ngôn ngữ | **Đạt, khớp từng ký tự** | SEC so bằng script: EN/VI của C1 trùng nguyên văn Phụ lục A/B (review R3 mục 6). KO/ZH trùng bản chốt CPY. RU trùng bản chốt CPY, chỉ đổi đuôi câu thành "идентифицировать вас", đúng lựa chọn SEC đã cho phép mà không cần đọc lại. 5 câu C1 nằm cuối mục Cookies của `privacy.ts`. 5 dòng `footer.counting` trùng bảng C2 của CPY. Ngoài các câu này, PR không đổi chữ nào khác trong `privacy.ts`; phần `intro` giữ nguyên theo S3. `counting.fixture.ts` và test `dist` giữ chữ chuẩn: C1 có đúng 1 lần trên mỗi trang privacy, dòng chân trang có trên mọi trang. |
| 8 | Nhãn `2026-12-08`; `CHAT_DETAILS_MIN_NOTICE_VERSION` không đổi | **Đạt** | `VERSION = '2026-12-08'` dùng chung cho 5 ngôn ngữ. `chat-message.ts` vẫn là `'2026-11-04'`, PR không chạm phía API. E2E form dùng nhãn mới làm `consentVersion`. |
| 9 | Chỉ phát hành cùng bản có trang thông báo | **Đạt** | `VISIT_COUNTING = PRIVACY_PAGE_PUBLISHED && !BOOKING_FORM_PREVIEW`. Alias `@track` trỏ tới `Track.astro` hoặc tới một thành phần rỗng. Dòng chân trang chỉ hiện khi `VISIT_COUNTING`. `checkTracking` có hai nhánh: bản đếm phải có đúng 1 module, module nạp ở mọi trang, mọi trang có dòng chân trang; các bản khác không được có module và không được có dòng chân trang. `dist.test.ts` chạy cho mọi bản build. Chiều an toàn (thông báo nói "có đếm" trong lúc `LANDING_EVENTS=off`) đã được chấp nhận ở review đặc tả. |
| 10 | `robots.txt` có `Disallow: /e/` | **Đạt** | `robotsTxt` của bản production thêm `Disallow: /e/`; bản preview vẫn `Disallow: /`. `checkSitemapRobots` và `i18n.test.ts` đều kiểm. |

Thêm, không nằm trong 10 điểm:
- `src` chỉ là tên nhóm tính ở trình duyệt. Không gửi host hay giá trị UTM. E2E TC-LP-046 kiểm URL request không chứa `utm`.
- `lang` lấy từ `<html lang>`, không đọc `navigator.language`. `dev` lấy từ `matchMedia`, không đọc User-Agent hay `screen.*`.
- `form_start` chỉ nghe `focusin`, không đọc ô nào. `addr` chỉ đếm lần bấm, không đọc clipboard. `lang` không gửi ngôn ngữ đích.
- `pv` của trang khôi phục từ bfcache không bị đếm lại, vì module chỉ chạy một lần mỗi lượt tải tài liệu.
- `data-track`, `data-room`, `data-gallery-open` lấy từ DOM nhưng luôn qua allowlist trước khi gửi. Sửa DOM cũng không tạo được đường dẫn ngoài danh sách.

## 3. Thẻ feedback

### FB-R5-SEC-FELP-01
- Mức độ: Major
- Vị trí: thứ tự phát hành PR #207 so với route `/e/` của `product/infra/caddy/Caddyfile.landing`. Tệp này được mount từ máy chủ, không đóng trong image (`Dockerfile.landing` dòng 3–4). Liên quan: `src/scripts/track.test.ts` (`it.skipIf(caddyTrackRegexes(caddy).length === 0)`), báo cáo FE mục 7.
- Vấn đề:
  - Sau khi PR gộp, mọi image landing build từ `main` đều có module đếm, vì production có form thật nên `VISIT_COUNTING = true`.
  - `Caddyfile.landing` trên `main` và trên máy chủ chưa có route `/e/`.
  - Nếu image này lên production trước route của OPS, trình duyệt khách sẽ POST `/e/1/<event>/<pos>/…` vào route chung, và **log chung** (`access_log`) ghi từng dòng kèm IP /24, mốc thời gian chi tiết và đường dẫn đầy đủ của sự kiện. Đó là chuỗi thao tác bấm của từng người theo dải IP. Mức chi tiết này cao hơn hẳn phần rủi ro còn lại SEC đã chấp nhận (file events chỉ tới giờ, không IP).
  - Việc ghi này còn xảy ra **trước khi** nhãn `2026-12-08` được đăng, ngược chiều an toàn của ADR-014 6.3 điều kiện 4 (thông báo phải có trước khi đếm).
  - Test so Caddyfile hiện tự bỏ qua khi chưa có route, nên CI vẫn xanh trong khoảng hở này. FE đã tự ghi rủi ro trong báo cáo mục 7, nhưng hiện chỉ có runbook chặn.
- Vì sao quan trọng: review đặc tả (thẻ R5-05) đã yêu cầu chiều "đếm trước khi có câu" phải bị chặn bằng máy, không chỉ bằng runbook. Ở đây là cùng một chiều, qua một đường khác.
- Đề xuất sửa:
  - **ORC:** gộp PR route `/e/` của OPS trước PR #207, hoặc cùng lúc. Không gắn tag `landing-v*` khi `Caddyfile.landing` trên `main` chưa có route `/e/` khớp regex sinh ra.
  - **OPS, trong PR route:**
    - đổi `it.skipIf(...)` thành `it(...)` trong `track.test.ts`, để từ đó test không thể tự bỏ qua;
    - gắn `track-regex.mjs --check` vào `check-caddy-landing.sh` (E2 việc 3).
  - **OPS, trong lệnh deploy landing** (`deploy-landing.sh` hoặc bước tương đương):
    - trước khi đổi image, nếu image mới có module đếm (có tệp JS chứa `/e/1/`) thì chạy `track-regex.mjs --check` trên `Caddyfile.landing` **đang mount ở máy chủ**;
    - sai thì từ chối deploy.
    - Kiểm này dùng chung chỗ với kiểm của R5-05, nhưng chạy ở bước deploy chứ không phải ở bước `on`.
  - Test: một ca trong `check-caddy-landing.sh` hoặc test của lệnh deploy: Caddyfile không có route ⇒ deploy thoát khác 0.
- Trạng thái: Open (chủ: OPS; ORC giữ thứ tự gộp và tag)

### FB-R5-SEC-FELP-S1
- Mức độ: Suggestion
- Vị trí: `src/lib/booking-request.ts`, chú thích trên `VISIT_COUNTING`; `Hero/Header/StickyBar/Location/Book/Contact/Footer/BookingForm/LangSuggest.astro`
- Vấn đề: chú thích ghi `data-track` "ship exactly in the builds that publish the privacy notice". Thực tế các thuộc tính này luôn được render, kể cả ở bản không đếm. Không gây rủi ro: thiếu module thì thuộc tính không làm gì, và vẫn bị kiểm theo allowlist.
- Vì sao quan trọng: người đọc sau có thể tưởng bản preview không có dấu vết đếm nào trong HTML.
- Đề xuất sửa (FE-LP, lượt sau, không cần làm trong PR này): sửa chú thích thành "module và dòng chân trang", hoặc chỉ render `data-track` khi `VISIT_COUNTING`.
- Trạng thái: Open

### FB-R5-SEC-FELP-S2
- Mức độ: Suggestion
- Vị trí: `scripts/dist-checks.mjs` `checkThirdParty` / `isTrackModule`
- Vấn đề:
  - Tệp JS nào chứa chuỗi `/e/1/` thì được miễn lệnh cấm `sendBeacon` và `fetch(`, áp cho **cả tệp**.
  - Hiện chỉ có đúng 1 tệp như vậy, dung lượng ≤ 2 KB gzip (`checkTracking` kiểm), nên phần mã được miễn rất nhỏ.
  - Nếu bundler sau này gộp module đếm với mã khác vào một chunk chung, phần mã khác đó cũng được miễn mà không ai biết.
- Vì sao quan trọng: lệnh cấm mạng trong JS là lớp chặn chính của ADR-014 2.6 ("trang không gửi gì đi đâu").
- Đề xuất sửa (FE-LP, lượt sau): trong tệp được miễn, kiểm thêm có **đúng 1** lần `sendBeacon(`, nhiều nhất 1 lần `fetch(`, và không có `http:`/`https:` hay `//` đứng đầu một chuỗi URL.
- Trạng thái: Open

### FB-R5-SEC-FELP-S3
- Mức độ: Suggestion
- Vị trí: `scripts/track-regex.mjs` `caddyTrackRegexes` / `--check`
- Vấn đề: `--check` chỉ so các regex bắt đầu bằng `^/e/1/`. Nếu một matcher lỏng hơn (ví dụ `path /e/*`) cũng dẫn tới `log_name events`, bước này không bắt được.
- Vì sao quan trọng: bước này đã được OPS phủ ở mục 5 dòng 1 ("`log_name events` chỉ trong route `/e/` hợp lệ"). Thẻ chỉ nhắc OPS rằng `--check` của FE **không** thay cho kiểm đó.
- Đề xuất sửa (OPS): `check-caddy-landing.sh` vẫn giữ kiểm tuyến log riêng: chỉ matcher dùng đúng regex sinh ra mới được dẫn tới `log_name events`.
- Trạng thái: Open

## 4. Dòng decision-log SEC đề nghị ORC ghi khi commit

Dòng 08/12 hiện có ghi "SEC duyệt chữ câu C1 cho nhãn mới", nhưng chưa ghi giá trị nhãn. `privacy.ts` quy định phải có dòng decision-log trước khi đăng nhãn, nên SEC đề nghị ghi thêm:

- 08/12 – SEC review FE-LP PR #207 @ `7d4d7acb`: **Đạt có điều kiện** (0 Blocker, 1 Major, 0 Minor, 3 Suggestion).
  - **SEC duyệt chữ nhãn `privacy_notice_version` = `2026-12-08`** cho en, vi, ko, zh, ru. Nội dung = nhãn `2026-11-16` + câu C1 cuối mục Cookies (EN/VI nguyên văn Phụ lục A/B, KO/ZH bản chốt CPY, RU bản chốt CPY với "идентифицировать вас"). SEC đã kiểm khớp từng ký tự ở head `7d4d7acb`.
  - Câu C1 không bỏ Google Chat khỏi danh sách bên nhận, nên không hạ mức GCHAT-03. `CHAT_DETAILS_MIN_NOTICE_VERSION` giữ `2026-11-04`.
  - Được chạy `publish-privacy-notice.sh --apply 2026-12-08` sau khi image có nhãn này đã lên. Nếu có thay đổi chữ sau `7d4d7acb`, SEC phải đọc lại và cấp nhãn khác.
  - Không gắn tag `landing-v*` có module đếm khi route `/e/` chưa có trong `Caddyfile.landing` trên máy chủ (thẻ FELP-01).

## 5. Việc SEC còn phải làm cho FB-INV-014

- Đọc diff OPS (route `/e/`, logger events, lệnh bật `on` theo R5-05, deploy guard theo FELP-01) trước khi gắn tag `landing-v*`.
- Đọc SQL và wrapper đã sửa, rồi ghim SHA-256, trước lần chạy production đầu tiên của báo cáo nhân khẩu học (R5-01..03).

## 6. Điểm làm tốt nên giữ

- Có một nguồn danh sách, regex được **sinh** ra và khớp từng byte với A2. Bộ sinh từ chối giá trị không phải hằng số. `--check` dùng được ngay trong CI của OPS.
- Bất biến được viết thành chú thích đầu tệp và biến thành test ở cả 3 tầng: unit, `check:dist`, E2E. E2E kiểm cả chiều "không gửi" (`webdriver`, GPC), không chỉ chiều "có gửi".
- Danh sách cấm công tắc test áp cho **mọi** bản build, kể cả bản không đếm.
- Chữ được giữ bằng tệp fixture và so trên trang đã build, không chỉ trên tệp nguồn.
- FE tự phát hiện và ghi rủi ro thứ tự Caddy/landing (báo cáo mục 7). Thẻ FELP-01 chỉ chuyển rủi ro đó từ runbook sang máy.
