# CPY review – FB-INV-014: câu đếm truy cập (C1) và dòng chân trang (C2)

- Round 5, bước: Review (chữ). Người viết: CPY. Ngày: 08/12/2026.
- Nguồn: `rounds/round-05/fb-inv-014/DATA-spec.md` mục C1, C2.
- Đối chiếu: `00-brief/context/brand/brand-guidelines.md` mục 2 (giọng); `product/apps/landing-web/src/content/privacy.ts` (đoạn Cookies 5 ngôn ngữ); `en/vi/ko/zh/ru.ts` (khối `footer`, câu `book.privacy`).
- EN và VI là nguyên văn SEC: **không đổi**. KO/ZH/RU dưới đây là bản chốt của CPY, chờ SEC duyệt nghĩa và người bản xứ đọc lại.

## 1. Bảng chốt

### C1 – câu trong `privacy.ts`, mục Cookies (phần tử mới của mảng `p`, đặt sau câu "sets no cookies…")

| Ngôn ngữ | Câu | Trạng thái |
|---|---|---|
| EN | To see how the website is used, we count page views and taps as daily totals only – without cookies, IP addresses or anything that identifies you. | Nguyên văn SEC, giữ |
| VI | Để biết website được xem thế nào, OTTIMO chỉ đếm tổng lượt xem và lượt bấm theo ngày – không dùng cookie, không lưu địa chỉ IP hay bất cứ thông tin nào nhận diện bạn. | Nguyên văn SEC, giữ |
| KO | 웹사이트 이용 현황을 파악하기 위해 페이지 조회와 클릭을 일별 합계로만 집계합니다. 이때 쿠키, IP 주소, 고객님을 식별할 수 있는 어떠한 정보도 사용하지 않습니다. | CPY sửa câu 2 |
| ZH | 为了解网站的使用情况，我们仅以每日总数的形式统计页面浏览量和点击次数，不使用 Cookie、IP 地址或任何可识别您身份的信息。 | CPY sửa |
| RU | Чтобы понимать, как используется сайт, мы считаем просмотры страниц и нажатия только в виде общих итогов за день — без файлов cookie, IP-адресов и каких-либо данных, позволяющих установить вашу личность. | CPY sửa cuối câu |

### C2 – khóa mới `footer.counting`

| Ngôn ngữ | Chữ | Ký tự | Trạng thái |
|---|---|---|---|
| EN | No cookies. Visits are counted as daily totals only. | 52 | Giữ |
| VI | Không dùng cookie. Lượt truy cập chỉ được đếm thành tổng theo ngày. | 67 | Giữ |
| KO | 쿠키를 사용하지 않습니다. 방문 수는 일별 합계로만 집계됩니다. | 35 | CPY sửa câu 2 |
| ZH | 本网站不使用 Cookie，访问量仅按每日总数统计。 | 26 | Giữ bản nháp DATA |
| RU | Без файлов cookie. Посещения учитываются только как общий итог за день. | 71 | CPY sửa câu 2 |

## 2. Thay đổi so với bản nháp DATA và lý do

| Chỗ | Nháp DATA | Bản chốt | Lý do |
|---|---|---|---|
| KO C1 câu 2 | 쿠키, IP 주소 또는 고객님을 식별할 수 있는 정보는 사용하지 않습니다. | 이때 쿠키, IP 주소, 고객님을 식별할 수 있는 어떠한 정보도 사용하지 않습니다. | "이때" nối câu 2 với việc đếm (EN: "without…" bổ nghĩa cho việc đếm, không phải cả website). "어떠한 정보도" sát "anything" hơn "정보는". Không thêm, không bớt ý. |
| ZH C1 | …不使用 Cookie，不记录 IP 地址，也不使用任何… | …不使用 Cookie、IP 地址或任何可识别您身份的信息。 | "不记录" (không ghi) là ý khác "without". Đưa về một danh sách giống EN. "页面浏览量和点击次数" tự nhiên hơn "页面浏览和点击次数". Cách viết "Cookie" có khoảng trắng hai bên theo đoạn Cookie đang chạy. |
| RU C1 cuối câu | …любых данных, по которым можно вас узнать. | …каких-либо данных, позволяющих установить вашу личность. | "узнать" = nhận ra (khẩu ngữ, mơ hồ). "установить личность" là cách nói chuẩn cho "identify" trong văn bản dữ liệu cá nhân tiếng Nga. Gạch dài "—" theo đoạn RU đang chạy. |
| KO C2 câu 2 | 방문은 일별 합계로만 집계합니다. | 방문 수는 일별 합계로만 집계됩니다. | Câu nháp sai ngữ pháp (chủ đề "방문은" + động từ chủ động). Dùng bị động, "방문 수" = số lượt. |
| RU C2 câu 2 | …только как общие итоги за день. | …только как общий итог за день. | Số ít tự nhiên hơn cho một dòng chân trang; nghĩa không đổi. |

Giữ nguyên ý SEC ở cả ba ngôn ngữ: (1) chỉ số tổng theo ngày; (2) không cookie; (3) không IP, không gì nhận diện người xem. Xưng hô theo đoạn Cookies đang chạy: KO 고객님 + -ㅂ니다; ZH 您; RU вы viết thường.

Thuật ngữ khớp trang hiện tại: KO 쿠키 / 클릭 (trang dùng 누르실 때 cho hành động, 클릭 cho số đếm là cách nói chuẩn); ZH Cookie, 点击 (như `book.privacy`); RU файлы cookie (như tiêu đề mục), нажатия (như "нажимаете" ở `book.privacy`).

Từ cấm: 0 ở cả 3 ngôn ngữ (không 아파트/레지던스, 公寓, апартаменты/посуточно; không số, không %). Không emoji, không IN HOA.

## 3. Góp ý EN/VI – giữ nguyên, chỉ ghi để SEC biết

1. **EN "taps"**: trên máy tính là click. DATA đã ghi. Không sai (người đọc hiểu), giữ. KO/ZH/RU dùng 클릭 / 点击 / нажатия nên phủ cả hai thiết bị, không lệch nghĩa.
2. **VI "không lưu địa chỉ IP" vs EN "without … IP addresses"**: VI hẹp hơn (không lưu) còn EN rộng hơn (không dùng). Thực tế (A6) máy chủ có nhận IP khi có yêu cầu nhưng không ghi vào log đếm, nên câu VI chính xác hơn về kỹ thuật. KO/ZH/RU theo EN (không dùng). **Đề nghị SEC xác nhận** cả hai cách nói đều chấp nhận được; nếu SEC muốn thống nhất theo VI, CPY đổi KO/ZH/RU thành 저장하지 않습니다 / 不保存 / не сохраняем cho riêng ý IP.
3. **Chân trang "Visits" vs C1 "page views and taps"**: hai từ cho cùng một việc đếm. Không sai với người đọc thường, giữ. Nếu sau này sửa EN, đề xuất "Page views are counted as daily totals only." (khi đó KO 페이지 조회 수, ZH 页面浏览量, RU Просмотры страниц).
4. **Gạch nối EN/VI**: dùng "–" có khoảng trắng, khớp cách viết đang chạy trong `privacy.ts`. RU dùng "—" như các đoạn RU khác. KO/ZH không dùng gạch.

## 4. Độ dài và giao diện (cho UXD/FE-LP)

- C2 RU dài nhất (71 ký tự), VI 67. Ở 320–390 px dòng `f-base` sẽ xuống 2 dòng với VI/RU. Cho phép xuống dòng tự nhiên; không cắt chữ. Nếu UXD bắt buộc một dòng trên di động thì báo CPY; không tự rút gọn ở FE vì rút gọn dễ làm mất ý "only".
- ZH: không để "，" hay "。" rơi đầu dòng; dấu toàn khổ nối liền, không dấu cách (đã đúng).

## 5. Danh sách người bản xứ đọc lại

| Ngôn ngữ | Câu rủi ro nhất | Vì sao |
|---|---|---|
| RU | C1 "…позволяющих установить вашу личность" | Có thể nghe quá pháp lý cho trang khách; người bản xứ chọn giữa "установить вашу личность" và "идентифицировать вас". |
| KO | C2 "방문 수는 일별 합계로만 집계됩니다." | Câu bị động, kiểm tra độ tự nhiên ở chân trang. |
| ZH | C1 "不使用 Cookie、IP 地址或任何…" | Dấu 、 sau từ Latin có khoảng trắng; kiểm tra người đọc thấy tự nhiên. |

Không coi bản KO/ZH/RU là xong trước khi INV báo người bản xứ đã duyệt (hoặc ORC ghi chấp nhận rủi ro như các lượt trước).

## 6. Test đề xuất (FE-LP)

- `footer.counting` và câu C1: không chứa chữ số, `%`, emoji; 0 từ cấm (`BANNED`).
- Mỗi ngôn ngữ, C1 chứa từ khóa cookie (`cookie` / 쿠키 / Cookie / cookie) và `IP`.
