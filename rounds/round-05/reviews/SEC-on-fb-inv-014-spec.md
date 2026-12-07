# SEC review – Đặc tả DATA FB-INV-014 (đo truy cập C+ và báo cáo nhân khẩu học khách)

- Người review: SEC | Ngày: 08/12/2026 | Round 5 – Bước Review (trước khi FE-LP và OPS làm).
- Đối tượng:
  - `rounds/round-05/fb-inv-014/DATA-spec.md` (A–E);
  - `product/infra/server/guest-demographics-monthly.sql`;
  - chữ KO/ZH/RU bản chốt của CPY: `rounds/round-05/reviews/CPY-on-fb-inv-014-copy.md`.
- Đối chiếu:
  - `04-investor-feedback/FB-INV-014.md`;
  - review cũ `rounds/round-03/reviews/SEC-on-web-analytics.md` (thẻ 01–08, S1, S2, mục 5);
  - ADR-014 mục 6.1–6.3;
  - `product/apps/landing-web/src/content/privacy.ts` (nhãn `2026-11-16`);
  - thông báo cho khách lưu trú `privacy-2026-10-v2`: `gw.notice_*` trong `product/design/copy/strings-*.json` và tờ in `product/docs/print/to-4-your-id-details-a4.html`;
  - `product/docs/security/data-risk-assessment.md` mục 4 (D01, D11), mục 5 (P01–P11), R-CON-05;
  - migration `0004`, `0055` (CHECK 3), `0081`;
  - mẫu chạy chỉ đọc `ops-check.sh` và `test-ops-check.sh` (vai `ottimo_readonly`, dòng gác).
- Tệp này không chứa số liệu production, dữ liệu khách hay IP.

## 1. Kết luận

**ĐẠT CÓ ĐIỀU KIỆN.** Blocker: 0. Major: 3. Minor: 4. Suggestion: 3.

| Phần | Kết quả |
|---|---|
| Phần 1 – đo web C+ (A, B, C, E1, E2 việc 1–6, 8) | **Được bắt đầu code ngay.** Thẻ cho phần này đều Minor hoặc Suggestion. FE-LP/OPS làm cùng lúc với lúc code. |
| Phần 2 – báo cáo nhân khẩu học (D, E2 việc 7) | **Chưa chạy trên production** tới khi đóng 3 thẻ Major 01–03 và SEC ghim SHA-256 của SQL + wrapper. OPS vẫn viết wrapper và test trên DB dev được. |
| Nhãn thông báo mới | **SEC duyệt nội dung câu C1** (EN/VI nguyên văn SEC, KO/ZH/RU theo bản chốt CPY). Điều kiện: người bản xứ đọc lại, hoặc ORC ghi chấp nhận rủi ro như các lượt trước. Có thay đổi chữ sau đó thì SEC đọc lại. |
| ESC mới | **ESC-053** (Bình thường): câu "thống kê tổng hợp" trong thông báo cho khách lưu trú. Không chặn: trong lúc chờ, báo cáo chạy theo phương án hẹp ở thẻ 03. |

## 2. Trả lời 5 câu ORC hỏi

### 2.1 Luật cờ `dominant` (chỉ sự kiện khác `pv`, ngày có ≥ 30 sự kiện như vậy) – **SEC chấp nhận**

- Đúng là luật gốc sẽ báo giả mỗi ngày. Với khoảng 100–400 lượt/ngày, `pv/home/<ngôn ngữ chính>/direct/m` chiếm quá nửa là chuyện bình thường. Cờ ngày nào cũng bật thì không ai đọc nữa.
- Luật cờ không bảo vệ dữ liệu cá nhân, chỉ bảo vệ độ đúng của số đếm. Nên phần chỉnh này thuộc quyền DATA, SEC không thấy rủi ro bảo mật.
- Chỗ hở còn lại: bơm `pv` ở mức 3–15 lần bình thường thì cả `spike` (> 20 × trung vị) lẫn `dominant` đều không bắt. Không lộ dữ liệu, chỉ làm số sai. Đề xuất thêm một luật rẻ: thẻ S1.
- Lọc phía máy chủ (`Sec-Fetch-Site`/`Origin` cùng origin) vẫn chặn kiểu bơm chéo trang bằng `sendBeacon`. Đó là nguồn bơm dễ nhất.

### 2.2 Các thay đổi khác so với tháng 10

| Thay đổi | Kết luận | Ghi chú |
|---|---|---|
| Nguồn `self` | **Đạt** | Vẫn chỉ gửi tên nhóm, tính ở trình duyệt từ host giới thiệu; không gửi host. Không thêm định danh. Tách `self` khỏi "lượt vào" đúng về số liệu. |
| Bỏ `na` | **Đạt, chặt hơn** | Thiếu cặp thì không gửi. Đóng một đường để giá trị lạ lọt qua. |
| Không gửi khi `navigator.webdriver` | **Đạt** | Lệnh ghi đè bằng `addInitScript` chỉ được nằm trong test E2E, không vào bundle. Test của AC4 phải chứng minh điều này. |
| 15 dòng sự kiện, 17 tên `event` | **Đạt** | Mọi sự kiện là thao tác bấm/xem trên phần tử cố định. `lang` không gửi ngôn ngữ đích. `addr` không đọc clipboard. `form_start` không đọc giá trị ô. `faq` chỉ gửi số thứ tự câu. Cách đếm "15" trong khi regex có 17 tên dễ gây nhầm: thẻ S2. |
| Regex A2 | **Đạt có điều kiện** | Neo hai đầu, dùng được với RE2, chữ thường, `q1`–`q12` đúng. Lưu ý: `path_regexp` của Caddy khớp **đường dẫn đã giải mã**, còn dòng log và script cộng đọc `request>uri` **thô**. Mã `%2F` hay `%70` có thể làm hai bên lệch nhau: thẻ 06. |
| Một nguồn danh sách `track-allowlist.json` + CI so regex | **Đạt** | Đóng FB-R3-SEC-DATA-04 (e) về thiết kế. |
| Script cộng chỉ nhận khóa cho phép, `bad_line`, `invalid_pair` | **Đạt** | Thêm một lớp an toàn: bộ lọc Caddy hỏng thì dòng có IP vẫn không được đếm và có báo động. |
| CSV giữ không thời hạn, log thô ≤ 7 ngày, log thô không vào bản sao lưu | **Đạt** | CSV chỉ có hằng số + số đếm, không định danh. |
| Tóm tắt tuần (B3) | **Đạt** | Khớp S2. Dòng "Yêu cầu nhận trong Desk" chỉ là `count(*)`. |

Rủi ro còn lại, đã chấp nhận từ tháng 10, không mở thẻ mới:
- Ở giờ ít khách, nhất là trang KO/ZH, một tổ hợp 5 đoạn trong một giờ có thể chỉ do một người tạo ra.
- Ghép với log chung (IP /24, mốc phần nghìn giây của `GET /ko/`) thì biết được "một người ở dải IP /24 X tới từ Instagram, đã bấm Zalo".
- /24 không phải định danh mạnh, log chung giữ ngắn hạn, và chỉ OPS đọc được.
- Không được hạ `ts` của file events xuống dưới mức giờ, không được thêm trường nào.

### 2.3 Câu thông báo, dòng chân trang, nhãn mới, thứ tự phát hành

**Câu C1 – SEC duyệt nghĩa theo bản chốt của CPY** (không theo bản nháp DATA):

| Ngôn ngữ | Bản dùng | Nghĩa so với EN |
|---|---|---|
| EN | nguyên văn SEC (Phụ lục A) | gốc |
| VI | nguyên văn SEC (Phụ lục B) | khớp |
| KO | CPY: "…일별 합계로만 집계합니다. 이때 쿠키, IP 주소, 고객님을 식별할 수 있는 어떠한 정보도 사용하지 않습니다." | **Khớp.** "이때" gắn câu 2 vào việc đếm. Nhờ vậy sửa được lỗi của bản nháp DATA: câu 2 đứng riêng thì đọc thành "website không dùng IP", mà điều đó sai, vì form giữ IP mã hóa một chiều và log chung giữ IP /24. |
| ZH | CPY: "…不使用 Cookie、IP 地址或任何可识别您身份的信息。" | **Khớp.** Bản nháp DATA viết "不记录 IP 地址" (không ghi IP), tuyệt đối hơn EN và vênh với mục "收集哪些信息" của cùng trang. CPY đã bỏ. |
| RU | CPY: "…— без файлов cookie, IP-адресов и каких-либо данных, позволяющих установить вашу личность." | **Khớp.** "установить личность" đúng nghĩa "identify". Người bản xứ chọn giữa cách này và "идентифицировать вас" thì SEC chấp nhận cả hai, không cần đọc lại. |

Đủ 3 ý bắt buộc ở cả 5 ngôn ngữ: (1) chỉ số tổng theo ngày; (2) không cookie; (3) không IP hay thông tin nhận diện.

**Trả lời câu hỏi của CPY (VI "không lưu địa chỉ IP" và EN/KO/ZH/RU "without IP addresses"): cả hai đều chấp nhận được. Không đổi KO/ZH/RU theo VI.**
- Cả hai đều đúng sự thật, **với điều kiện câu gắn vào việc đếm**:
  - việc đếm không dùng IP: bộ đếm không đọc IP, file events xóa `remote_ip`/`client_ip`;
  - việc đếm không lưu IP.
- Máy chủ buộc phải nhận IP để trả lời request. Nhưng đó là việc của mọi trang web, không phải của bộ đếm.
- EN là bản dẫn và là bản đã gửi luật sư (Phụ lục A), nên KO/ZH/RU bám EN. VI có dấu "–" nối "không lưu địa chỉ IP" vào câu đếm nên không bị đọc thành lời hứa cho cả website. Giữ nguyên văn đã gửi luật sư.
- **Không dùng** các cách nói rộng hơn hai cách trên. Ví dụ: "không xử lý/không nhận IP", "不处理 IP", "не обрабатываем IP-адреса", "website không lưu IP". Những câu đó sai với log chung (IP /24) và với IP mã hóa một chiều của form.

**Dòng chân trang C2 (bản chốt CPY): đạt.**
- "No cookies" đúng: lựa chọn ngôn ngữ nằm trong `localStorage`, không phải cookie, và thông báo đã nói rõ.
- "Visits" hẹp hơn "page views and taps" nhưng không sai theo hướng có hại (không hứa ít hơn những gì làm). Giữ.

**Nhãn `privacy_notice_version` mới: cần, đồng ý với DATA C3.**
- Một nhãn cho cả 5 ngôn ngữ (lockstep). Không đổi `CHAT_DETAILS_MIN_NOTICE_VERSION`, vì production có `CONST_ROWS ≥ 1`.
- Câu C1 không bỏ Google Chat khỏi danh sách bên nhận, nên không hạ mức GCHAT-03.
- ORC ghi decision-log dòng "SEC duyệt chữ nhãn `2026-12-<dd>`" (mẫu ở mục 6) **trước khi** chạy `publish-privacy-notice.sh --apply`.

**Thứ tự off → publish → on (C3 bước 1–6): đạt, kèm thẻ 05.**
- Từ lúc deploy tới lúc publish, form không nhận yêu cầu (nhãn chưa có ở máy chủ). Trang tự chuyển sang Zalo/gọi. Đã chấp nhận ở lượt 16/11.
- Trong khoảng đó, trang nói "có đếm" trong khi `/e/` còn `off`. Chiều sai này an toàn: thông báo nói nhiều hơn những gì đang làm.
- Chiều ngược lại (đếm trước khi có câu) phải bị chặn bằng máy, không chỉ bằng runbook: thẻ 05.

### 2.4 SQL nhân khẩu học

| Hạng mục | Kết luận |
|---|---|
| An toàn chỉ đọc | **Đạt về câu lệnh.** Có `BEGIN TRANSACTION READ ONLY` … `ROLLBACK`, `ON_ERROR_STOP`, timeout 60s/5s. Chỉ có `SELECT`, không gọi hàm có tác dụng phụ. Tham số đi qua `:'var'`, psql tự đặt trong nháy nên không chèn lệnh được. **Không đạt về vai chạy**: phần đầu tệp ghi "Superuser over the container socket", trái chuẩn v1.0.4 (PR32-S1) và trái yêu cầu ORC → thẻ 02. |
| Ô nhỏ k = 3 + chặn ô thứ hai | **Không giữ được cam kết.** Tính ngược được ô bị ẩn trong hai trường hợp, và hai cơ sở `arrival`/`in_house` trừ chéo được cho nhau → thẻ 01 (Major). |
| Không định danh | **Đạt.** Đầu ra chỉ có `month, basis, dimension, value, guests`. `value` là hằng số trong CASE, enum, hoặc `channel.code` (mã kênh nội bộ, không phải dữ liệu người). Không tên, mã, liên hệ, giấy tờ, ngày sinh, tuổi chính xác, giới tính, tiền. Dữ liệu C3 (`guest_document.*_enc`, trẻ em) không được đọc. |
| Mục đích (`nationality_code`, `date_of_birth`) | **Quốc tịch: được dùng. Ngày sinh: chỉ của hồ sơ có đồng ý P05. Loại người dưới 16 tuổi.** Kèm ESC-053 → thẻ 03 (Major). Phân tích ở mục 3. |
| Cách chạy production | OPS dùng `ottimo_readonly` + dòng gác. SEC ghim SHA. INV cho phép trong chat cho từng lần chạy. Đầu ra chỉ ra terminal hoặc chat INV, không lưu tệp → thẻ 02. |

### 2.5 Checklist gộp cập nhật: mục 5

## 3. Mục đích xử lý: phân tích cho câu hỏi 4 (d)

Cơ sở pháp lý ORC nêu là Luật 91/2025 + NĐ 356/2025. SEC **không** kết luận "tuân thủ". Dưới đây là các biện pháp đã chọn và phần cần luật sư xác nhận.

1. **Thông báo cho khách lưu trú hiện hành** (`privacy-2026-10-v2`, ở trang khách và tờ in số 4):
   - chỉ nói 4 ý: dùng thông tin giấy tờ để khai báo lưu trú; hạn xóa; dịch vụ dịch; quyền của khách;
   - **không có** mục đích thống kê hay báo cáo nội bộ.
   - Thông báo landing chuyển tiếp sang thông báo này ("If you book… the notice for staying guests applies").
2. **Kiểm kê nội bộ** (`data-risk-assessment.md` mục 5):
   - P08 "Báo cáo quản trị, chỉ số – số tổng hợp – không cần đồng ý" chỉ liệt kê **D11** (lịch sử lưu trú, gồm kênh và ngắn/dài hạn);
   - **D01** (ngày sinh, quốc tịch) có mục đích P01, P02, P05;
   - P05 (đồng ý CRM) có "phân khúc".
3. **Nguồn dữ liệu trong DB**:
   - `date_of_birth` của hồ sơ nguồn `document` chỉ tồn tại khi có P05 (CHECK 3 của 0055; 0081 xóa khi ẩn danh);
   - hồ sơ nguồn `desk` có thể có ngày sinh do lễ tân nhập để phục vụ lưu trú (P01), không có đồng ý P05;
   - `nationality_code` có ở cả hai loại, và vẫn giữ sau khi ẩn danh.
4. **Đánh giá của SEC:**
   - Kênh, ngắn/dài hạn, nguồn website là **D11 → P08**: dùng được.
   - **Quốc tịch:**
     - là dữ liệu phục vụ lưu trú (P01), cơ sở lưu trú vốn quản lý theo quốc tịch;
     - mức nhạy cảm thấp;
     - đầu ra đã gộp nhóm và ẩn ô nhỏ.
     - SEC xếp vào P08, với điều kiện bổ sung D01-quốc tịch vào P08 trong bản kiểm kê, và đưa câu thống kê vào thông báo ở lần đổi tới (ESC-053).
   - **Ngày sinh:**
     - với hồ sơ có P05: hợp với "phân khúc";
     - với hồ sơ không có P05: dùng để thống kê là mục đích mới mà khách chưa được báo. Nguyên tắc của dự án là không dựa vào ngoại lệ chưa xác minh (ADR-014 6.3: không có "lợi ích hợp pháp").
     - ⇒ **chỉ tính nhóm tuổi cho hồ sơ `crm_consent = 'granted'`**; hồ sơ khác tính `unknown`.
   - **Trẻ em:**
     - SQL loại vai `child`. Nhưng người đi cùng 14–15 tuổi có hồ sơ riêng vẫn rơi vào nhóm `<25`.
     - R-CON-05 quy định không xử lý dữ liệu trẻ em ngoài P01/P02, mà ngưỡng trẻ em theo luật là dưới 16 tuổi.
     - ⇒ loại hẳn người có tuổi < 16 tại ngày mốc khỏi mọi chiều, kể cả `total`.
5. **Phần cần luật sư** (thêm vào thư câu hỏi khi INV gửi lượt sau – ESC-053):
   - Theo Luật 91/2025 và NĐ 356/2025, dùng dữ liệu đã thu để làm thống kê tổng hợp ẩn danh nội bộ có phải nêu trong thông báo không?
   - Có cần đồng ý riêng không?

## 4. Thẻ feedback

### FB-R5-SEC-DATA-01
- Mức độ: Major
- Vị trí: `product/infra/server/guest-demographics-monthly.sql` dòng 26–28 (luật ô nhỏ), CTE `ranked`/`shown` (dòng 125–141), CTE `month_person` (hai cơ sở trong cùng một đầu ra); đặc tả D2 "Ngưỡng ô nhỏ k = 3"
- Vấn đề: luật ẩn ô hiện tại vẫn để tính ngược được ô bị ẩn. Người đọc biết tổng và các ô đang hiện, nên biết tổng phần bị ẩn S.
  - (a) **Một ô chính + ô thứ hai.** Ô chính < 3 (tức 1 hoặc 2), ô thứ hai ≥ 3 (theo đúng luật). Khi S = 4, chỉ có một nghiệm: ô chính = 1, ô thứ hai = 3. Ví dụ: tổng 10; RU 6 hiện; VN `<3`, KR `<3` ⇒ S = 4 ⇒ VN = 1, KR = 3 (hoặc ngược lại theo thứ tự). Thêm nữa, ô thứ hai là ô nhỏ nhất trong các ô ≥ 3, nên nó ≤ mọi ô đang hiện. Điều đó thu hẹp nghiệm thêm.
  - (b) **Hai ô chính, S = 2.** Mỗi ô có mặt đều ≥ 1, nên cả hai = 1. Luật hiện tại không chặn thêm ô khi đã có từ 2 ô dưới 3.
  - (c) **Trừ chéo hai cơ sở.** `arrival` của một tháng là tập con của `in_house` cùng tháng. In cả hai trong một đầu ra thì `in_house − arrival` theo từng giá trị ra ngay số "khách ở tiếp", và số này thường < 3. Ví dụ: RU in_house 4, arrival 3 ⇒ 1 khách RU ở từ tháng trước.
  - (d) Các chiều lồng nhau (`channel_group` ⊃ `channel` ⊃ `website_source`) cũng trừ được cho nhau. Mức thấp hơn: SEC chấp nhận phần còn lại sau khi sửa (a)–(c).
- Vì sao quan trọng:
  - Với 10 căn, ô 1 người là chuyện thường. Cam kết "không lộ từng người" là cơ sở để SEC cho phép đầu ra đi qua chat (ORC) và cho phép INV đọc ở chỗ khác ngoài Desk.
  - Cam kết sai thì đầu ra trở thành dữ liệu cá nhân, và đi qua bên xử lý ngoài Việt Nam (chat) mà không có cơ sở.
- Đề xuất sửa (DATA, trong tệp SQL):
  1. **Bỏ "ẩn ô", thay bằng "gộp nhóm nhỏ"** trong từng chiều:
     - xếp các ô tăng dần;
     - gộp mọi ô < k, rồi gộp thêm ô nhỏ kế tiếp cho tới khi tổng phần gộp ≥ k;
     - in **một** dòng `value = 'other_small'` với tổng đó, **không** in tên các giá trị đã gộp;
     - chiều không có ô < k thì không gộp gì.
     
     Đoạn thay cho `ranked` và `shown`:
     ```sql
     ), ranked AS (
       SELECT c.*, p.k,
              max(c.n) FILTER (WHERE c.dimension = 'total') OVER (PARTITION BY c.basis, c.m) AS month_total,
              count(*) FILTER (WHERE c.n < p.k) OVER (PARTITION BY c.basis, c.m, c.dimension) AS n_small,
              coalesce(sum(c.n) OVER (PARTITION BY c.basis, c.m, c.dimension ORDER BY c.n, c.value
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0) AS before_n
         FROM cells c CROSS JOIN p
     ), merged AS (
       SELECT r.*, (r.dimension <> 'total' AND r.n_small > 0 AND (r.n < r.k OR r.before_n < r.k)) AS is_merged
         FROM ranked r
        WHERE r.month_total >= r.k OR r.dimension = 'total'
     ), shown AS (
       SELECT basis, m, ord, dimension, value, n, (dimension = 'total' AND n < k) AS suppressed
         FROM merged WHERE NOT is_merged
       UNION ALL
       SELECT basis, m, ord, dimension, 'other_small', sum(n), false
         FROM merged WHERE is_merged GROUP BY basis, m, ord, dimension
     )
     ```
     Phần `SELECT` cuối giữ nguyên, sắp `other_small` cuối chiều. Nếu cả chiều bị gộp, `other_small` = tổng tháng ≥ k: vẫn đúng. Sửa chú thích dòng 26–28 và đặc tả D2 theo.
  2. **Mỗi lần chạy chỉ một cơ sở.**
     - Wrapper có `--basis in_house|arrival`, mặc định `in_house`. SQL nhận `:'basis'` và lọc `month_person` theo nó.
     - Đầu ra không bao giờ có hai cơ sở cùng lúc.
     - Nếu cần cơ sở thứ hai, ORC hỏi INV riêng và trình riêng.
  3. `website_source` chỉ in khi ô `channel = 'direct:website'` của tháng **được hiện riêng** (không nằm trong `other_small`). Ngược lại thì bỏ cả chiều.
  4. Test OPS (`test/guest-demographics.test.sh`) thêm 3 ca:
     - S = 4 (một ô 1 + một ô 3) ⇒ chỉ một dòng `other_small` = 4;
     - hai ô 1 ⇒ `other_small` gộp tới ≥ 3;
     - không bao giờ có hai giá trị `basis` trong một đầu ra.
- Trạng thái: Open

### FB-R5-SEC-DATA-02
- Mức độ: Major
- Vị trí: `guest-demographics-monthly.sql` dòng 7–12 ("Superuser over the container socket"); đặc tả D2 "Cách chạy và cách trình"; E2 việc 7 (wrapper `bin/guest-demographics.sh`)
- Vấn đề:
  - (a) Phần đầu tệp chỉ định chạy bằng superuser. Từ v1.0.4 (SEC PR32-S1, ARC PR30-09, đã thành test trong `test-ops-check.sh`), mọi lần đọc trên production đều chạy bằng `ottimo_readonly`, READ ONLY, có dòng gác chạy trước.
  - (b) Mã cơ sở không tồn tại thì `p` rỗng ⇒ đầu ra rỗng, trông như "không có khách". `property.code` cũng không chắc là duy nhất giữa các tổ chức.
  - (c) Đặc tả chưa ghi các ràng buộc đầu ra: không tệp, không log, không lưu ở `state/`, không `tee`, `psql -X` để bỏ qua `.psqlrc`.
  - (d) Chưa ghi việc ghim SHA và việc INV cho phép trong chat cho từng lần chạy (decision-log 05/11: INV cho phép đọc production theo từng lượt).
- Vì sao quan trọng:
  - Dù câu lệnh chỉ đọc, superuser vẫn mở được giao dịch ghi nếu tệp bị sửa.
  - `ottimo_readonly` + dòng gác + SHA ghim là ba lớp đã thành chuẩn của đội. Đây là lần đầu một truy vấn đọc bảng `guest` (C2) trên production cho mục đích mới.
- Đề xuất sửa:
  - DATA: sửa chú thích dòng 11–12 thành "Run as `ottimo_readonly` (BYPASSRLS, NOLOGIN, `SET ROLE` by the wrapper) in a READ ONLY transaction, behind the guard row; RLS is bypassed, so the property filter below is the tenant boundary."
  - DATA: thêm một dòng kiểm trước CTE chính, chạy trong cùng giao dịch, làm lệnh dừng khi có lỗi:
    ```sql
    SELECT 'property-ok' AS guard, 1 / (CASE WHEN count(*) = 1 THEN 1 ELSE 0 END) AS ok
      FROM property WHERE code = :'property';
    ```
    Không viết `ELSE 1/0` dạng hằng: Postgres có thể tính hằng ngay lúc lập kế hoạch, và khi đó dòng kiểm luôn lỗi. Cách khác là `\gset` + `\if` của psql. Không đúng một cơ sở ⇒ lỗi chia cho 0, `ON_ERROR_STOP` thoát khác 0, không in gì khác.
  - OPS, wrapper:
    - `PGOPTIONS="-c default_transaction_read_only=on -c role=ottimo_readonly" psql -X -v ON_ERROR_STOP=1 …`, dòng gác `current_user = 'ottimo_readonly' AND rolbypassrls AND NOT rolsuper` đúng mẫu `psql_ro` của `ops-check.sh`;
    - kiểm thêm `has_table_privilege('guest','SELECT')`;
    - kiểm tham số bằng regex: `--property ^[A-Z0-9]{2,8}$`, tháng `^20[0-9]{2}-(0[1-9]|1[0-2])$`, tối đa 24 tháng, `--basis` thuộc `in_house|arrival`;
    - chỉ in ra stdout. Không ghi tệp tạm, không `tee`, không `script`, không gửi thư, không vào `journald`.
  - OPS: trước lần chạy production đầu tiên, gửi SEC SHA-256 của SQL và wrapper. SEC ghim trong decision-log. Wrapper tự so SHA trước khi chạy (như K14).
  - ORC: mỗi lần chạy production cần INV cho phép trong chat ("đọc số tổng nhân khẩu học tháng X–Y"). Đầu ra:
    - chỉ trình INV, trong chat hoặc terminal của INV;
    - không ghi vào repo, Drive dùng chung, email hay subagent;
    - repo chỉ ghi "đã chạy, ngày, khoảng tháng, cơ sở, EXIT".
    - Sau khi đóng thẻ 01, đầu ra gồm số tổng đã gộp nhóm nhỏ, nên SEC chấp nhận để nó đi qua chat của ORC.
- Trạng thái: Open

### FB-R5-SEC-DATA-03
- Mức độ: Major
- Vị trí: `guest-demographics-monthly.sql` CTE `attrs` (dòng 92–99, `age_band`), CTE `person`/`attrs` (người dưới 16 tuổi); đặc tả D1 (ngày sinh), D2 "Câu hỏi cho SEC"; `product/docs/security/data-risk-assessment.md` mục 5 P08
- Vấn đề: thông báo cho khách lưu trú (`privacy-2026-10-v2`) không nêu mục đích thống kê. P08 chỉ phủ D11. Chi tiết ở mục 3:
  - dùng `date_of_birth` của hồ sơ không có P05 là mục đích chưa báo cho khách;
  - người đi cùng 14–15 tuổi có hồ sơ riêng bị đếm, trái R-CON-05.
- Vì sao quan trọng: nguyên tắc giới hạn mục đích. Dự án đã chọn không dựa vào ngoại lệ chưa xác minh (ADR-014 6.3; `data-risk-assessment` mục 5).
- Đề xuất sửa:
  - DATA, SQL:
    - `age_band` = `unknown` khi `g.crm_consent <> 'granted'`. Viết vào CASE: `WHEN g.date_of_birth IS NULL OR g.crm_consent <> 'granted' THEN 'unknown'`.
    - Loại khỏi `attrs` (mọi chiều, kể cả `total`) người có `date_of_birth` mà tuổi tại ngày mốc < 16: `WHERE g.date_of_birth IS NULL OR age(<ngày mốc>, g.date_of_birth) >= interval '16 years'`. Không cần đồng ý P05 cho phép loại này, vì phép loại không tạo ra đầu ra.
    - Sửa chú thích dòng 14–25 và đặc tả D1/D2 theo. Báo cáo ghi rõ "nhóm tuổi chỉ tính cho khách đã đồng ý lưu hồ sơ; còn lại là unknown".
  - SEC (đã làm trong review này): nêu cách dùng quốc tịch và nhóm tuổi dạng tổng hợp vào P08. Việc sửa `data-risk-assessment.md` mục 5, dòng P08, thành "D11; D01 (chỉ quốc tịch và nhóm tuổi, chỉ ở dạng tổng hợp đã gộp nhóm nhỏ)", SEC làm ở lượt sửa tài liệu SEC kế tiếp, cùng lúc với quyết định ESC-053.
  - INV: ESC-053. Đội đề xuất đưa một câu thống kê tổng hợp vào thông báo cho khách lưu trú ở lần đổi phiên bản tới, rồi mới bỏ điều kiện P05 cho nhóm tuổi.
- Trạng thái: Open

### FB-R5-SEC-DATA-04
- Mức độ: Minor
- Vị trí: `DATA-spec.md` mục C1, C2 (bảng KO/ZH/RU)
- Vấn đề: đặc tả vẫn ghi bản nháp DATA. Câu 2 của bản nháp KO tách khỏi việc đếm. Bản nháp ZH có "不记录 IP 地址", tuyệt đối hơn EN và vênh với mục thu thập của chính trang. Câu 2 của bản nháp KO C2 sai ngữ pháp.
- Vì sao quan trọng: FE-LP chép từ đặc tả. Chép nhầm bản nháp thì trang có câu SEC không duyệt, mà nhãn mới chỉ đúng cho chữ đã duyệt.
- Đề xuất sửa (DATA): thay 6 ô KO/ZH/RU của C1, C2 bằng nguyên văn bảng mục 1 của `CPY-on-fb-inv-014-copy.md`, ghi "Bản chốt CPY, SEC duyệt 08/12". FE-LP chép từ bảng đó. Có test `copy` khớp từng ký tự.
- Trạng thái: Open

### FB-R5-SEC-DATA-05
- Mức độ: Minor
- Vị trí: đặc tả C3 bước 4–6; E2 việc 1 (`LANDING_EVENTS`), việc 8 (runbook)
- Vấn đề:
  - Thứ tự off → publish → on hiện chỉ dựa vào người làm theo runbook. Không có gì chặn việc bật `LANDING_EVENTS=on` khi nhãn mới chưa đăng hoặc image đang chạy không có câu C1.
  - Runbook chưa có bước quay lui.
  - Bước 6 (smoke) đẩy một tín hiệu thật vào số production.
- Vì sao quan trọng: điều kiện 4 của ADR-014 6.3 (thông báo có trước khi đếm) là một trong các chân của "không cần banner".
- Đề xuất sửa (OPS):
  - Lệnh bật (ví dụ `deploy-landing.sh --events on`, hoặc bước riêng) từ chối khi một trong các điều sau sai:
    - (a) `<meta name="ottimo-notice-version">` của `/privacy/` lấy từ container đang chạy **trùng** nhãn mới nhất đã đăng trong `privacy_notice_version` (đọc bằng `ottimo_readonly`) cho đủ 5 ngôn ngữ;
    - (b) trang chủ en có chuỗi `footer.counting`.
  - Quay lui landing: **đặt `off` trước**, rồi mới đổi image.
  - Smoke bước 6: ghi ngày giờ lần POST thử. DATA trừ 1 khỏi `pv/home/en/direct/d` của ngày đó (hoặc ghi chú trong tóm tắt tuần đầu).
- Trạng thái: Open

### FB-R5-SEC-DATA-06
- Mức độ: Minor
- Vị trí: đặc tả A2 (regex), B1 bước 2; E2 việc 1, 3 (`Caddyfile.landing`, `check-caddy-landing.sh`)
- Vấn đề:
  - `path_regexp` của Caddy khớp đường dẫn đã giải mã. Logger và script cộng đọc `request>uri` thô.
  - `POST /e/1/pv%2Fhome/…` hay `/e/1/%70v/home/…` có thể được nhận 204 và ghi vào file, nhưng script cộng không khớp ⇒ dòng rơi im lặng, không vào cờ nào. Ngược lại, giá trị mã hóa phần trăm cũng không nên được nhận.
- Vì sao quan trọng: thêm một đường đẩy dòng rác vào log thô và làm lệch số mà không báo động. Không lộ dữ liệu.
- Đề xuất sửa (OPS):
  - Matcher `@event` thêm điều kiện đường dẫn thô không chứa `%`, ví dụ `expression !{http.request.orig_uri}.contains("%")` hoặc `{uri}` tương đương. Kiểm bằng `caddy adapt` trên đúng digest đang ghim.
  - `check-caddy-landing.sh` thêm 2 ca 404 không ghi log: `%2F`, `%70`.
  - DATA: B1 bước 2, dòng 204 mà `uri` không khớp regex ⇒ cờ `bad_line`, không bỏ im lặng.
- Trạng thái: Open

### FB-R5-SEC-DATA-07
- Mức độ: Minor
- Vị trí: đặc tả A5 bước 2 (`navigator.webdriver`), E1 AC4, test E2E
- Vấn đề: E2E ghi đè `navigator.webdriver = false` bằng `addInitScript`. Cần chắc chắn đoạn ghi đè, hay một cờ "test mode" nào đó, không lọt vào bundle production.
- Vì sao quan trọng: một cờ test lọt vào bundle sẽ thành cửa bỏ qua GPC hoặc chống trùng.
- Đề xuất sửa (FE-LP): `track.ts` không có tham số, biến môi trường hay khóa `window.*` nào để bật/tắt việc gửi, ngoài GPC và `webdriver`. Thêm test `check:dist`: bundle không chứa chuỗi `addInitScript`, `__TRACK` hay tương tự (FE-LP đặt danh sách).
- Trạng thái: Open

### FB-R5-SEC-DATA-S1
- Mức độ: Suggestion
- Vị trí: đặc tả B1 bước 5 (cờ)
- Vấn đề: bơm `pv` ở mức 3–15 lần bình thường lọt qua cả `spike` lẫn `dominant` (mục 2.1).
- Vì sao quan trọng: số "lượt vào" theo nguồn là thứ INV dùng để quyết kênh.
- Đề xuất sửa (DATA): thêm cờ `dominant_pv`. Bật khi một tổ hợp `pv` có số đếm trong ngày > 5 × trung vị của chính tổ hợp đó trong 7 ngày trước, **và** ≥ 50. Cần ≥ 7 ngày dữ liệu, như `spike`. Xem lại ngưỡng sau 4 tuần.
- Trạng thái: Open

### FB-R5-SEC-DATA-S2
- Mức độ: Suggestion
- Vị trí: đặc tả A3, mục 6 ("15 sự kiện")
- Vấn đề: bảng có 15 dòng nhưng 17 tên `event` (dòng 8 gộp `whatsapp`/`telegram`/`viber`). Người đọc regex đếm ra 17.
- Vì sao quan trọng: tránh nghi "có sự kiện ngoài đặc tả" khi đối chiếu `track-allowlist.json`.
- Đề xuất sửa (DATA): ghi "15 nhóm, 17 tên `event`" ở A3 và mục 6.
- Trạng thái: Open

### FB-R5-SEC-DATA-S3
- Mức độ: Suggestion
- Vị trí: `privacy.ts` phần `intro` của 5 ngôn ngữ ("This notice covers the booking request form on this website…")
- Vấn đề: thông báo giờ mô tả cả việc đếm truy cập, nhưng phần giới thiệu vẫn nói chỉ phủ form.
- Vì sao quan trọng: không sai theo hướng có hại (mục Cookies vẫn hiện trên cùng trang), nhưng không chặt.
- Đề xuất sửa: **không** đổi ở nhãn này, để giữ phần EN/VI đã qua luật sư. Ghi vào danh sách sửa cho lần đổi thông báo tới (cùng ESC-053): "…covers the booking request form and how we count visits to this website".
- Trạng thái: Open

## 5. Điều kiện gộp – checklist cập nhật cho FE-LP / OPS / QA / DATA

Thay mục 5 của review 26/10. Dòng 1–8 giữ nguyên nội dung. Dòng 3 sửa theo đề nghị của DATA A7. Dòng 9–18 là mới.

| # | Điều kiện | Vai | Thẻ |
|---|---|---|---|
| 1 | `log_name main` cấp site + `log_name events` chỉ trong route `/e/` hợp lệ; 3 kiểm định tuyến log trong `check-caddy-landing.sh` | OPS | R3-01 |
| 2 | Logger events ghi **file** (volume `landing-events`, `0600`), xóa IP/cổng/header/TLS/duration/`resp_headers`/`user_id`, cắt query, `ts` tới giờ UTC; không ghi stdout | OPS | R3-02 |
| 3 | Câu C1 trong `privacy.ts` 5 ngôn ngữ (EN/VI nguyên văn SEC, KO/ZH/RU bản chốt CPY) + dòng `footer.counting` 5 ngôn ngữ + **nhãn mới đã đăng bằng `publish-privacy-notice.sh --apply`** (decision-log SEC duyệt có trước), tất cả có **trước khi** `LANDING_EVENTS=on`; `check:dist` kiểm | FE-LP, OPS, ORC | R3-03, R5-04 |
| 4 | Module đếm: không lưu trữ trình duyệt, 5 đoạn từ hằng số trong `track-allowlist.json`, không thân, GPC + `webdriver`, không cờ test trong bundle; test khớp regex; E2E | FE-LP | R3-04, R5-07 |
| 5 | Lọc: POST, regex neo, không query, thân rỗng, `Sec-Fetch-Site`/`Origin` cùng origin, **không `%` trong đường dẫn thô**; `Sec-GPC` → 204 + `log_skip`; sai → `log_skip` + 404 | OPS | R3-05, R5-06 |
| 6 | `roll_interval 24h`, `roll_keep_for 168h`, `roll_size 10MiB`, `roll_keep 10`; xóa file đã xoay sau khi cộng xong (B1 bước 6); log thô không vào `backup.sh`, `daily/*.csv` có | OPS | R3-06 |
| 7 | `LANDING_EVENTS=off` mặc định, chỉ production `on`; timer cộng/tóm tắt chỉ trên production | OPS | R3-07 |
| 8 | `Cache-Control: no-store`, đủ header bảo mật, không `Set-Cookie`, thân rỗng trên `/e/` | OPS | R3-08 |
| 9 | Regex Caddy = regex sinh từ `track-allowlist.json` (CI); slug JSON = slug `en.ts` | FE-LP, OPS | A2 |
| 10 | Script cộng: chỉ nhận khóa cho phép, `bad_line` (gồm 204 không khớp regex), `invalid_pair`, `spike`, `dominant` (khác `pv`, ≥ 30) [+ `dominant_pv` nếu DATA nhận S1]; chạy lại không nhân đôi; CSV đúng 7 cột | OPS, DATA, QA (log mẫu) | R3-05, R5-06, S1 |
| 11 | Tóm tắt tuần chỉ số tổng, không đính kèm log thô, secret SMTP sẵn có | OPS | R3-S2 |
| 12 | Lệnh bật `on` tự kiểm nhãn đang chạy = nhãn đã đăng (5 ngôn ngữ) + có `footer.counting`; runbook quay lui đặt `off` trước | OPS | R5-05 |
| 13 | QA staging (`off`): không có file events, không timer; production smoke C3 bước 6 ghi giờ POST thử | QA, OPS | R3-07, R5-05 |
| 14 | SQL nhân khẩu học: gộp `other_small` thay cho ẩn ô; một `basis` mỗi lần chạy; `website_source` chỉ khi `direct:website` hiện riêng | DATA | R5-01 |
| 15 | SQL: nhóm tuổi chỉ cho `crm_consent = 'granted'`; loại người < 16 tuổi; dòng kiểm đúng một cơ sở | DATA | R5-02, R5-03 |
| 16 | Wrapper: `ottimo_readonly` + dòng gác + `has_table_privilege`, `psql -X`, kiểm tham số, chỉ stdout, tự so SHA; test DB dev đủ ca của E2 + 3 ca của thẻ 01 + ca < 16 tuổi + ca không P05 | OPS, QA | R5-01..03 |
| 17 | SEC ghim SHA-256 SQL + wrapper trong decision-log **trước lần chạy production đầu tiên**; INV cho phép trong chat cho từng lần chạy; đầu ra không vào repo/Drive/email/subagent | SEC, ORC | R5-02 |
| 18 | `metrics-definitions.md` thêm W-12, W-13 | DATA | – |

SEC đọc diff FE-LP + OPS (khoảng 0,25 ngày) trước khi gắn tag `landing-v*`, và đọc SQL + wrapper đã sửa (khoảng 0,1 ngày) trước lần chạy production đầu tiên.

## 6. Dòng decision-log SEC đề nghị ORC ghi khi commit

- 08/12 – SEC review đặc tả FB-INV-014: **Đạt có điều kiện** (0 Blocker, 3 Major, 4 Minor, 3 Suggestion).
  - Chấp nhận luật `dominant` của DATA. Chấp nhận `self`, bỏ `na`, chặn `webdriver`, 17 tên sự kiện, regex A2 (kèm điều kiện không có `%` trong đường dẫn thô).
  - **Duyệt chữ câu C1 cho nhãn `privacy_notice_version` mới**: EN/VI nguyên văn Phụ lục A/B; KO/ZH/RU theo bản chốt CPY 08/12. Điều kiện: người bản xứ đọc lại, hoặc ORC ghi chấp nhận rủi ro. Có thay đổi chữ ngoài lựa chọn "идентифицировать вас" cho RU thì SEC đọc lại.
  - Không đổi `CHAT_DETAILS_MIN_NOTICE_VERSION`.
  - IP: "without IP addresses" và "không lưu địa chỉ IP" đều được, chỉ khi gắn vào câu đếm.
  - Báo cáo nhân khẩu học: chưa chạy production tới khi đóng R5-01..03 và SEC ghim SHA. Nhóm tuổi chỉ cho hồ sơ có P05, loại người < 16 tuổi. ESC-053.

## 7. Điểm làm tốt nên giữ

- Đặc tả trả lời từng thẻ SEC tháng 10, và chặt hơn ở chỗ được phép: bỏ `na`, chặn `webdriver`, script cộng kiểm khóa log và tự báo `bad_line`.
- Đặc tả tự phát hiện việc thêm câu vào `privacy.ts` cần nhãn mới, và tự đặt thứ tự off → publish → on, đúng chiều an toàn.
- SQL nhân khẩu học tối thiểu hóa tốt: chỉ chiều một chiều, bỏ giới tính, không đọc `guest_document` hay dữ liệu mã hóa, không đếm trẻ em, có `READ ONLY` + `ROLLBACK` + timeout. Phần rủi ro còn lại đã tự nêu.
