# UXD review – FE-LP PR #207 (`r5-fb-inv-014-fe-lp` @ `7d4d7acb`): FB-INV-014, đếm lượt truy cập ẩn danh (C+) trên landing

- Người review: UXD | Round 5 – bước **Review** | 08/12/2026
- Phạm vi: dòng chân trang `footer.counting` (5 ngôn ngữ), vị trí câu C1 trên trang privacy, và kiểm tra không có thay đổi hiển thị nào khác (`data-track`, bộ font KO/ZH cắt lại).
- Cách kiểm:
  - đọc `gh pr diff 207`: `Footer.astro`, `landing.css` (`.f-notice`), `en/vi/ko/zh/ru.ts`, `privacy.ts`, các component chỉ thêm `data-track`, `fonts-ko.css`, `fonts-zh.css`, `subset-cjk.mjs`;
  - build tại worktree PR: `build:booking-live-test` (có module đếm, giống production sau khi gộp – SEC-on-fe-lp-pr-207 mục 56), `build` (production hiện tại, không trang privacy) và `build:booking-preview`;
  - phục vụ bằng `product/tests/e2e/landing/serve.mjs` (cùng header/CSP như Caddy), chụp Playwright Chromium ở 320, 360, 390, 768, 1024, 1280, 1440 px;
  - so pixel với commit cha `7d4d7acb~1` (build vào scratchpad, cùng cờ build);
  - kiểm font thật đang vẽ từng phần tử bằng CDP `CSS.getPlatformFontsForNode` trên /ko/ và /zh/ (trang chủ, privacy, 404) ở 3 bản build.
- Ảnh chụp để ở scratchpad của phiên, không đưa vào repo.

## Kết luận

**ĐẠT (UXD).** Không có Blocker/Major. 1 thẻ Minor (khoảng cách dòng trên di động) và 1 Suggestion (tránh một chữ rơi xuống dòng cuối), FE-LP có thể sửa trong PR này hoặc lượt sau; không chặn gộp.

### 1. Dòng `footer.counting` – đạt

| Hạng mục | Kết quả |
|---|---|
| Vị trí | Trong `.f-base`, nhóm `.f-notice` ngay trước link "Privacy notice". Desktop (≥ 1280): một hàng, câu đếm + link dồn phải, © bên trái; 5 ngôn ngữ đều vừa một hàng ở 1280 và 1440. 768–1024: nhóm xuống dưới ©, canh trái. Di động: © → câu đếm → link, mỗi thứ một khối. Link đứng ngay sau câu nên đọc như "xem thêm", đúng ý C2. |
| Kiểu chữ | 14 px (`--fs-small`), cùng cỡ và màu với dòng ©. EN/VI/KO/ZH: Be Vietnam Pro, phần chữ Hàn/Hoa rơi đúng vào OTTIMO Sans KR/SC (Noto subset). RU: Onest, như mọi chữ RU khác của landing. Không icon, không emoji, không màu mới. |
| Màu, tương phản | Cream `#EDE6D8` trên Ink `#2B2B28` (đo computed style) = **11,4 : 1**, vượt AAA. Link vẫn Ivory có gạch chân (12,5 : 1), phân biệt được với câu chữ thường. Cả hai màu thuộc bảng 80/15/5. |
| Xuống dòng 320–390 px | EN: 2 dòng ở 320–360, 1 dòng ở 390. VI: 2 dòng ở 320–390. KO: 2 dòng, ngắt đúng ranh giới từ ("합계로만 / 집계됩니다."). ZH: 1 dòng từ 360, 2 dòng ở 320. RU: 3 dòng ở 320, 2 dòng ở 360–390. Không tràn ngang (`scrollWidth = innerWidth` ở mọi bề rộng). **Đồng ý đề xuất của CPY: để VI và RU xuống dòng tự nhiên**, không rút gọn câu. |
| Vùng chạm | Link privacy giữ `min-height: 44px` sau khi bọc vào `.f-notice`. |

### 2. Câu C1 trên trang privacy – đạt

- Ở cả 5 ngôn ngữ, C1 là đoạn thứ hai của mục Cookies (EN "Cookies", VI "Cookie", KO "쿠키", ZH "Cookie", RU "Файлы cookie"), ngay sau câu "không đặt cookie" và trước mục Khiếu nại. Đúng chỗ SEC chỉ định.
- Cùng kiểu đoạn thân bài: cùng cỡ chữ, khoảng cách giữa đoạn 12 px như các đoạn khác, không in đậm, không khung. Câu C1 tiếp nối ý "không cookie" của đoạn trước nên đọc liền mạch.
- Nhãn phiên bản cuối trang đổi thành 2026-12-08. Ngoài C1 và nhãn này, ảnh chụp privacy không có khác biệt nào khác.

### 3. Không thay đổi hiển thị nào khác – đạt

- **So pixel với commit cha** (chụp toàn trang, `reducedMotion: reduce`, cùng cờ build):
  - bản production (`dist`): trang chủ 5 ngôn ngữ × 390/1440 = **10/10 trùng từng byte ảnh**;
  - bản `booking-preview`: trang chủ 5 ngôn ngữ × 390/1440 = **10/10 trùng**. Trang privacy chỉ khác ở C1 và nhãn phiên bản (mục 2).
  - Kết luận: các thay đổi `data-track` và việc xuống dòng thẻ trong Hero, Header, Location, Contact… không đổi khoảng trắng hiển thị. Lớp `.f-notice` không đổi giao diện ở các bản không có câu đếm.
- **Font KO/ZH cắt lại**: không còn ký tự nào trong nội dung trang rơi về font hệ thống trên /ko/ và /zh/ (trang chủ, privacy, 404) ở cả 3 bản build. Bộ KO bỏ U+ACC1, U+B550, U+C6C0 và thêm U+C9D1 (cho "집계"). 3 ký tự bị bỏ (곁, 땐, 움) không còn xuất hiện trong `src/content` hay các file `.astro`, nên không trang nào cần chúng. Câu đếm và C1 vẽ bằng Noto Sans KR/SC subset.
  - Chỉ có 2 chỗ dùng font hệ thống, đều có từ trước và đúng thiết kế: tên ngôn ngữ khác trong bộ chọn ngôn ngữ ("中文", "Русский" trên trang KO…) và `<select>` gốc của form. Ở hai chỗ này ảnh không đổi so với commit cha.
- `data-track` có trong cả bản không đếm: SEC đã ghi (SEC-on-fe-lp-pr-207, thẻ về chú thích `VISIT_COUNTING`). Không ảnh hưởng hiển thị, UXD không tạo thẻ trùng.

## Thẻ feedback

### FB-R5-UXD-FE-LP-207-01
- Mức độ: Minor
- Vị trí: `product/apps/landing-web/src/styles/landing.css`, `.f-base` (`gap: 0 var(--s5)`), di động 320–767 px, 5 ngôn ngữ.
- Vấn đề: khi `.f-base` xuống dòng, `row-gap` = 0, nên câu đếm dính sát dòng © (đo ở 390 VI: © kết thúc y = 782, câu đếm bắt đầu y = 782). Trước PR, dưới © chỉ có link privacy cao 44 px nên có khoảng thở. Giờ hai câu chữ thường cùng màu Cream, cùng cỡ, đặt liền nhau, đọc thành một đoạn. Rõ nhất ở RU 320 px: "…· Далат · / Вьетнам / Без файлов cookie. Посещения…".
- Vì sao quan trọng: câu đếm là thông báo quyền riêng tư và cần đọc được như một ý riêng, gắn với link privacy, không phải đuôi của dòng bản quyền. Chân trang cũng mất nhịp so với `.f-legal` phía trên (`gap: var(--s1) var(--s5)`).
- Đề xuất sửa: đổi `.f-base { gap: 0 var(--s5); }` thành `gap: var(--s2) var(--s5);`. `row-gap` chỉ có tác dụng khi phần tử xuống dòng, nên desktop một hàng (1280/1440) không đổi. Giữ `.f-notice { gap: 0 var(--s4); }`, vì link 44 px đã tạo khoảng cách với câu đếm.
- Trạng thái: Open

### FB-R5-UXD-FE-LP-207-02
- Mức độ: Suggestion
- Vị trí: `landing.css`, `.f-count`; RU 320 px (và các bề rộng gần đó).
- Vấn đề: ở RU 320 px câu đếm chia 3 dòng và dòng cuối chỉ còn một chữ "день.". Các ngôn ngữ khác không bị.
- Vì sao quan trọng: chuyện thẩm mỹ nhỏ. Khách RU chiếm phần lớn khách lưu trú dài hạn nên bản RU hay được xem nhất.
- Đề xuất sửa: thêm `text-wrap: pretty;` cho `.f-count`. Đây là cải tiến lũy tiến: trình duyệt không hỗ trợ thì giữ cách ngắt hiện tại. Không rút gọn chữ (giữ theo CPY mục 4).
- Trạng thái: Open
