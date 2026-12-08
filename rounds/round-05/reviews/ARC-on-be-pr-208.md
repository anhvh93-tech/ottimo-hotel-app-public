# ARC review – BE PR #208 "deps: patch cross-spawn, ws, react-router advisories (pnpm audit)"

- Round 5 – bước Review (maintenance, gỡ main CI đỏ từ 07/12)
- Head: `c0b685c8` – CI xanh toàn bộ (format · lint · audit · test · build, E2E smoke, docker build, gitleaks, contract)
- Người review: ARC – ngày 08/12/2026
- **Kết luận: ĐẠT (pass).** Không có Blocker/Major. 2 Minor + 2 Suggestion, không chặn merge.
- **Staging click-through Desk: cần trước khi promote production** (không chặn merge vào main). Checklist ở mục 4.

## 1. ARC đã kiểm tra gì

| Kiểm tra | Cách làm | Kết quả |
|---|---|---|
| Advisory gốc trên main `c57f492c` | `pnpm audit --audit-level=high --json` | 5 mục high/critical: cross-spawn x3 (GHSA-ghv9-86vm-4v8m critical, GHSA-m6qr-m48x-3xhh, GHSA-w3gc-668g-rf8f; qua eslint, dev), ws GHSA-37g9-w4hg-h9qr (qua jsdom, test), react-router GHSA-x8j4-g9rr-8j87 / CVE-2026-139998 (ReDoS `matchPath`/`matchRoutes`, admin-web runtime) |
| Có bản 6.x vá không | `pnpm view react-router-dom versions` + dải advisory | **Không.** Dải lỗi `>=6.0.0 <7.18.3`, bản vá `>=7.18.3`. Bản 6.x cuối là 6.30.6 – chính bản đang dùng. Muốn ở lại 6.x chỉ còn cách thêm ngoại lệ audit, PR cố ý không làm vậy (đúng) |
| Override chỉ nhắm đúng dải lỗi | đọc `product/package.json`, lockfile | `cross-spawn@>=7.0.0 <7.1.1 → ^7.1.1` (lock 7.1.2), `ws@>=8.0.0 <8.23.0 → ^8.23.0` (lock 8.23.1). Selector theo dải, không ép phiên bản lên gói khác. Đúng: cả hai chỉ đi vào eslint (dev) và jsdom (test), không vào image production |
| Dùng API router trong repo | grep `react-router` toàn `product/apps`, `product/packages` | Chỉ admin-web dùng (42 import, đều từ `react-router-dom`). guest-web, landing, mobile, packages không dùng |
| API admin-web dùng | grep tên import | `Link` 22, `useNavigate` 14, `MemoryRouter` 8 (test), `useSearchParams` 5, `Navigate` 5, `useParams` 4, `useLocation` 4, `Routes`/`Route`/`Outlet`/`NavLink`/`BrowserRouter` mỗi thứ 1. Không data router (`createBrowserRouter`, loader, action, fetcher, `json`, `defer`, `useBlocker`) |
| Tests | `vitest run` admin-web tại worktree PR | 107 file / 1170 test pass – khớp BE. Không cảnh báo "Future Flag" nào trên cả main lẫn PR |
| Build + bundle | `pnpm --filter admin-web... build` trên 2 worktree (main, PR), so `dist/` | Build pass cả hai. Xem mục 2 |
| Node engine | `react-router@7` cần Node >= 20 | Repo `engines` `>=22.12 <23`, CI dùng `.nvmrc`, Docker `node:22-alpine` – không ảnh hưởng |

## 2. Từng breaking change của v7 so với code admin-web

| Breaking change v7 | Ảnh hưởng tới admin-web | Bằng chứng |
|---|---|---|
| `v7_relativeSplatPath` bật mặc định (đường dẫn tương đối bên trong route `*` tính lại) | **Không ảnh hưởng.** Có route splat `${item.path}/*` cho mọi mục NAV (`src/app/routes.tsx:211-222`) nhưng mọi `Link to` / `navigate()` đều tuyệt đối (`/…`) hoặc `navigate(-1)`. Không có `to="."`, `".."`, `relative=`, `useResolvedPath`, `<Routes>` lồng | grep toàn bộ `to=` và `navigate(`; nguồn động (`src/app/attention.ts`, `NAV.path`, `homePath`) đều trả chuỗi bắt đầu bằng `/` |
| `v7_startTransition` bật mặc định (cập nhật location bọc trong `React.startTransition`) | **Có đổi hành vi nhỏ, test không phủ.** Các trang Desk lazy-load (`RackPage`, `ReservationsPage`, `TodayPage`… trong `routes.tsx`) nằm dưới `<Suspense fallback={<Splash />}>`. Trong transition, React có thể giữ trang cũ trên màn hình tới khi chunk mới tải xong thay vì hiện Splash. Mạng chậm thì nhân viên bấm menu, màn hình đứng một nhịp rồi mới đổi. Không sai dữ liệu. Xem FB-R5-ARC-BE-01 | test dùng `MemoryRouter` render trang trực tiếp, không qua lazy route |
| Bỏ `json` / `defer` / `AbortedDeferredError` | **Không ảnh hưởng.** Các `json(...)` trong `src/mocks/*` là của MSW (`HttpResponse.json`, `ctx.json`), không phải của router | grep |
| `react-router-dom` thành gói re-export của `react-router` | **Không ảnh hưởng** lúc này: mọi import vẫn từ `react-router-dom` và v7 vẫn xuất bản gói này. Hướng chính thức về sau là import từ `react-router`. Xem FB-R5-ARC-BE-04 | lockfile: `react-router-dom@7.18.7 → react-router@7.18.7`, bỏ `@remix-run/router` |
| Future flag chỉ cho data router (`v7_fetcherPersist`, `v7_normalizeFormMethod`, `v7_partialHydration`, `v7_skipActionErrorRevalidation`) | Không áp dụng (không dùng data router) | – |
| Peer `react >=18` | Đạt (React 18.3.1) | lockfile |
| Phụ thuộc mới `cookie`, `set-cookie-parser` | Chỉ phục vụ SSR / framework mode. Tree-shaking loại khỏi bundle Desk | grep `dist/assets/*.js` không có `set-cookie-parser` |

**Bundle admin-web (vite build, so main `c57f492c` với PR `c0b685c8`):**

| | main | PR | Chênh lệch |
|---|---|---|---|
| Entry chunk `index-*.js` (min) | 664,390 B | 681,122 B | +16.7 KB (+2.5%) |
| Entry chunk (gzip -9) | 195,934 B | 201,494 B | +5.6 KB (+2.8%) |
| Tổng JS (min / gzip) | 1,473,572 / 428,607 B | 1,490,304 / 434,264 B | +16.7 KB / +5.7 KB |
| Số chunk JS | 40 | 40 | 0 |

Kết luận bundle: tăng không đáng kể, nằm trọn ở entry chunk. Cảnh báo "chunk > 500 kB" của Vite **đã có sẵn trên main**, không phải do PR này (xem FB-R5-ARC-BE-02).

## 3. Quyết định: nhận bản nâng v7 ngay hay quay về 6.x?

**Nhận v7 ngay.** Lý do:
1. Không có bản 6.x nào vá CVE-2026-139998 (dải lỗi phủ hết 6.x). Quay về 6.x đồng nghĩa phải thêm ngoại lệ vào `auditConfig.ignoreCves`. Cách đó cần SEC duyệt, và nợ sẽ quay lại đúng lần nâng cấp kế tiếp.
2. admin-web chỉ dùng phần lõi khai báo (`BrowserRouter` + `Routes`), toàn đường dẫn tuyệt đối. Hai flag v7 thật sự chạm tới code thì `relativeSplatPath` không tác động, `startTransition` chỉ đổi cảm giác lúc tải trang lazy.
3. 1170 test pass, build pass, bundle +2.8% gzip.
4. Main đỏ từ 07/12 đang chặn lint/test/build của mọi PR. Giữ PR lâu thêm tốn hơn rủi ro của bản nâng.

## 4. Staging click-through Desk – cần trước production

Không chặn merge vào main. **Phải làm trước khi promote bản có PR này lên production**, vì `startTransition` và điều hướng thật (BrowserRouter, history, lazy chunk qua mạng) không có test nào phủ. Khoảng 15 phút, 1 người (QA hoặc FE), trên staging, bật DevTools Network "Slow 4G":

1. Đăng nhập → đổi mật khẩu / chọn cơ sở / bật 2FA bắt buộc: chuyển hướng đúng, `state.from` đưa về đúng trang ban đầu.
2. Bấm lần lượt mọi mục menu (NavLink): mục đang mở được tô sáng. Lần đầu mở trang lazy (Rack, Đặt phòng, Hôm nay, Tổng quan, Buồng phòng, Bảo trì, Long-stay) thì ghi lại: hiện Splash hay giữ trang cũ, chờ bao lâu.
3. Deep link + F5: `/reservations/<id>`, `/reservations/<id>/check-in`, `/reservations/<id>/check-out`, `/website-requests/<id>`, `/print/statements/<id>`, `/registration?view=needs_update`, `/audit?tab=refund`.
4. Nút Back trong app (`navigate(-1)` khi `location.key !== 'default'`) và nút Back của trình duyệt. Mở thẳng một URL rồi bấm Back trong app thì phải về trang chủ theo vai.
5. Phím tắt `R` mở Rack. `useSearchParams` của ReservationDrawer: mở/đóng drawer, URL đổi đúng, Back đóng drawer.
6. Đường dẫn lạ `/abc` → về Home. Màn không có quyền → `/no-access`.

Đạt cả 6 thì promote. Nếu mục 2 cho thấy màn đứng quá khoảng 1 giây trên Slow 4G thì xử lý theo FB-R5-ARC-BE-01 ở round sau, không cần rollback.

## 5. Thẻ feedback

### FB-R5-ARC-BE-01
- Mức độ: Minor
- Vị trí: `product/apps/admin-web/src/app/routes.tsx:211-222` (route NAV lazy + `<Suspense fallback={<Splash />}>`)
- Vấn đề: v7 bọc mọi cập nhật location trong `React.startTransition`. Khi chuyển giữa các trang lazy dùng chung vị trí Suspense dưới `<Outlet>`, React có thể giữ trang cũ thay vì hiện Splash tới khi chunk mới tải xong. Không test nào phủ đường này (test dùng `MemoryRouter`, render trang trực tiếp).
- Vì sao quan trọng: mạng khách sạn yếu thì lễ tân bấm menu mà màn hình đứng một nhịp, dễ bấm lại nhiều lần. Không ảnh hưởng dữ liệu.
- Đề xuất sửa: kiểm trên staging theo mục 4 bước 2. Nếu thấy rõ khó chịu thì round sau thêm chỉ báo đang tải bằng `useNavigation`-tương đương cho router khai báo (vd. hiện thanh mảnh khi `location` đổi mà trang chưa render), hoặc preload chunk khi hover/focus NavLink. Không cần sửa trong PR này.
- Trạng thái: Open

### FB-R5-ARC-BE-02
- Mức độ: Minor
- Vị trí: `product/apps/admin-web` – entry chunk `dist/assets/index-*.js`. Comment trong `src/app/routes.tsx` ghi "so the first bundle stays < 500 KB"
- Vấn đề: entry chunk đã là 664 KB min / 196 KB gzip trên main và thành 681 KB / 201 KB với PR. Vite cảnh báo "> 500 kB" từ trước PR này. Mục tiêu ghi trong code không còn đúng và không có budget nào trong CI canh bundle admin-web (chỉ landing có).
- Vì sao quan trọng: entry chunk lớn làm chậm lần mở Desk đầu ca trên máy/mạng yếu. Không có budget thì bundle tăng dần mà không ai thấy.
- Đề xuất sửa: không thuộc PR #208. Ghi vào nợ kỹ thuật: FE đo lại entry, tách tiếp (vd. `manualChunks` cho vendor), rồi OPS thêm bước byte budget cho admin-web trong CI (ngưỡng đề xuất: gzip entry <= 210 KB, chỉ được giảm).
- Trạng thái: Open

### FB-R5-ARC-BE-03
- Mức độ: Suggestion
- Vị trí: `product/package.json` – `pnpm.overrides` (`cross-spawn@>=7.0.0 <7.1.1`, `ws@>=8.0.0 <8.23.0`)
- Vấn đề: override theo dải là đúng, nhưng sẽ thành nợ khi eslint/jsdom tự nâng phụ thuộc. `package.json` không ghi được comment nên sau này không ai biết vì sao có hai dòng này.
- Vì sao quan trọng: override sót lại có thể ghim phiên bản cũ hoặc che xung đột ở lần nâng sau.
- Đề xuất sửa: thêm 1 dòng vào `01-decisions/decision-log.md` (hoặc tech-debt list) nêu GHSA và điều kiện gỡ: "gỡ khi eslint >= bản có cross-spawn >= 7.1.1 và jsdom >= bản có ws >= 8.23.0".
- Trạng thái: Open

### FB-R5-ARC-BE-04
- Mức độ: Suggestion
- Vị trí: admin-web, 42 import `from 'react-router-dom'`
- Vấn đề: ở v7, `react-router-dom` chỉ còn là lớp re-export để giữ tương thích. Hướng chính thức là import thẳng từ `react-router`.
- Vì sao quan trọng: tránh lần nâng major kế tiếp (v8) phải sửa hàng loạt cùng lúc với thay đổi khác.
- Đề xuất sửa: round sau (không gấp), một PR cơ học đổi import sang `react-router`, rồi bỏ `react-router-dom` khỏi `package.json`.
- Trạng thái: Open

## 6. Ghi chú cho SEC (không phải thẻ cho BE)

- `pnpm.auditConfig.ignoreCves` vẫn có `CVE-2026-112366` từ trước. PR #208 **không đụng** vào mục này (đã đối chiếu diff). ARC không đánh giá ngoại lệ này. SEC nên xem lại nó còn cần không, hạn gỡ là khi nào, khi rà PR #208.
- Sau PR, `pnpm audit` còn 5 low và 11 moderate (theo mô tả PR), dưới ngưỡng `--audit-level=high`. SEC quyết có cần theo dõi riêng không.
- CVE-2026-139998 (ReDoS router) với admin-web là SPA, không SSR: kẻ tấn công phải khiến nhân viên mở URL độc, tác động tối đa là treo tab của chính người đó. Rủi ro thấp, nhưng vá bằng nâng cấp vẫn tốt hơn ghi ngoại lệ.

## 7. Điểm làm tốt

- Không thêm ngoại lệ audit, không đổi CI để "cho xanh". Sửa tận gốc, mô tả PR ghi rõ.
- Override dùng selector theo dải lỗi, không ép phiên bản toàn cục. Lockfile sạch, không kéo theo thay đổi lạ.
- Mô tả PR tự nêu rủi ro của bản nâng major và tự đề xuất click-through staging.
