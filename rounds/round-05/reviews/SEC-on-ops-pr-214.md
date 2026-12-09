# SEC review – OPS PR #214 "BUG-R5-020 – keep HTTP->HTTPS redirects out of the landing events log"

- Người review: SEC | Ngày: 09/12/2026 | Round 5 – Bước Review.
- Đối tượng: PR #214 @ `3ba68fa4` (nhánh `r5-bug-020-events-redirect`, gốc `main` @ `1a71e1b2`). Sửa: `product/infra/caddy/Caddyfile.landing` (site `http://{$LANDING_HOST}`), `product/infra/ci/check-caddy-landing.sh` (mục 5b), báo cáo OPS §23.11, bug-list BUG-R5-020.
- Đối chiếu: `rounds/round-05/reviews/SEC-on-ops-pr-209.md` (bảng mục 3: `log_name`, bộ lọc logger events, công tắc), `rounds/round-03/reviews/SEC-on-web-analytics.md` (thẻ 01, 02).
- SEC không SSH vào máy chủ. Tệp này không chứa dữ liệu khách, IP thật hay số liệu production.

## 1. Kết luận

**ĐẠT.** Blocker: 0. Major: 0. Minor: 0. Suggestion: 3.

| Phần | Kết quả |
|---|---|
| Gộp PR #214 vào `main` | **Được gộp.** |
| Cài production theo §23.11 (giữ `LANDING_EVENTS=on`, `--force-recreate`) | **Được làm.** Staging làm trước như OPS ghi. |
| Đổi logger dòng 308 của `http://www…` từ `log0` sang `http.log.access` mặc định | **SEC chấp nhận.** Cùng bộ lọc, cùng stdout, IP /24 (đã chạy thật, mục 2). |
| ESC mới | Không có. |

## 2. SEC đã tự kiểm gì

- **CI thật:** chạy `infra/ci/check-caddy-landing.sh` ở `3ba68fa4` trên máy SEC (worktree riêng, ảnh caddy đang ghim, Caddy v2.11.7): toàn bộ `ok`, 0 FAIL, có đủ 12 ca mới của mục 5b.
- **Tái hiện lỗi trên bản cũ:** chạy Caddyfile ở `1a71e1b2` (trước sửa), `LANDING_EVENTS=on`, một `GET /` qua :80 với Host chính ⇒ tệp events có 1 dòng, stdout có cùng dòng ở `http.log.access.main`. Đúng mô tả của QA và OPS.
- **`caddy adapt` bản sửa:** server `:443` giữ `logger_names` = `{landing: [main, events], www: [log0]}` như trước. Server `:80` chỉ còn `{landing: [main]}` ⇒ không có đường cấu hình nào để một request :80 tới logger `events`. Log khởi động vẫn báo quản lý chứng chỉ tự động cho **cả hai** tên miền (chính + www).
- **Thử phá qua :80 (container riêng, bản sửa, `LANDING_EVENTS=on`)** – mỗi request kèm `Cookie`, `Authorization: Bearer …`, `X-Forwarded-For` giả, `Referer` có query, và query có giá trị đánh dấu:

  | Ca | Trả về | Logger | Tệp events |
  |---|---|---|---|
  | Host chữ HOA của tên chính | 308 | `http.log.access.main` | không thêm dòng |
  | Host lạ (`evil.example`), Host là IP | 308 (catch-all có sẵn của Caddy) | `http.log.access` | không thêm dòng |
  | Host chính có dấu chấm cuối | 308 | `http.log.access` | không thêm dòng |
  | Request-target dạng tuyệt đối (`http://evil.example/abs?k=…`) | 308 | `http.log.access`, `uri` query thành `?[q]` | không thêm dòng |
  | `/.well-known/acme-challenge/<token lạ>` | 308 | `main` | không thêm dòng |
  | `http://www…/w?q=…` có cookie | 308 | `http.log.access` | không thêm dòng |
  | POST tín hiệu hợp lệ qua `http://` | 308 | `main` | không thêm dòng |
  | `//evil.example/%0d%0aX:y` | 308 tới `https://<host chính>//evil…` (host cố định, không chèn header) | `main` | không thêm dòng |

  Kết quả: tệp events **0 dòng**. Trong stdout: **0** lần xuất hiện của mọi giá trị đánh dấu (cookie, token, referer, query, IP giả). Mọi dòng `remote_ip`/`client_ip` đều /24, không có `request.headers`, không có `resp_headers`. Ba hành vi (catch-all cho Host lạ, Host dấu chấm cuối, logger `http.log.access`) **giống hệt bản cũ** – SEC chạy cùng ca trên bản cũ để so. Thay đổi duy nhất: www trên :80 đổi từ `log0` sang `http.log.access`.
- **Guard của `deploy-landing.sh`:** `deploy-landing-route.test.sh` 12/12. Site mới chỉ thêm `log_name main`; guard vẫn đếm đúng một `log_name events`.

## 3. Đối chiếu từng điểm ORC hỏi

| Điểm | Kết quả | Ghi chú |
|---|---|---|
| IP đầy đủ, header, query, cookie không lọt vào log nào | **Đạt** | Site `http://` dùng `access_log_body` (xóa header request/response, query thành `?[q]`, IP /24). Request không khớp site (www, Host lạ) đi vào `http.log.access`, mà sink `log default` toàn cục có **cùng** bộ lọc. Đã chạy thật với cookie, Authorization, XFF giả, Referer: không giá trị nào xuất hiện. Trên production, :80 đến từ nginx của edge (không PROXY protocol) nên địa chỉ ghi là của edge, đã mask /24 – như trước PR. |
| Logger `events` chỉ nhận tín hiệu hợp lệ | **Đạt** | Server :80 không còn ánh xạ nào tới `events` (adapt). Trên :443, các tuyến 301 (`/en`, `/en/…`, `/book/`, `/vi/book/`, www) không ghi vào tệp (5b). Phần lọc `@event`, regex/allowlist, GPC không đổi. Tín hiệu gửi qua `http://` chỉ nhận 308; trình duyệt gửi lại qua HTTPS thì mới được đếm, đúng một lần. |
| ACME không đổi | **Đạt** | Site `http://` mới chỉ có một route `redir`. Caddy xử lý thử thách HTTP-01 ở server trước mọi route (token lạ thì rơi xuống `redir`, như trên). Chứng chỉ của cả hai tên miền vẫn do automatic HTTPS quản lý (log khởi động). Không đổi `email`, `landingdata`, cũng không đổi tuyến :80 của edge. Chưa thử được một lượt cấp HTTP-01 thật ở máy local – xem S3. |
| HSTS không đổi | **Đạt** | Snippet `landing_headers` (HSTS `max-age=31536000; includeSubDomains`) không bị sửa và vẫn được import ở site HTTPS. Site `http://` không gửi HSTS. Điều này đúng chuẩn (trình duyệt bỏ qua HSTS trên HTTP) và giống chuyển hướng tự động cũ. |
| `--force-recreate` không tắt bộ đếm, không mất volume | **Đạt** | `LANDING_EVENTS` lấy từ `/opt/ottimo/.env` (compose `${LANDING_EVENTS:-off}`), giữ `on`. Tag lấy từ `state/landing_tag` qua `bin/dc`, nên không đổi. `landingdata`, `landingconfig`, `landing-events` là volume **có tên**: `--force-recreate` không xóa (chỉ `down -v` mới xóa). `bin/dc` vẫn nạp `docker-compose.edge-link.yml` khi `EDGE_MODE=edge`, nên container mới vẫn có mạng link và địa chỉ cố định `LANDING_IP`. Lý do OPS dùng `--force-recreate` (Caddy chạy `admin off`, `up` thường thấy cấu hình compose không đổi nên giữ container cũ) là đúng. Trong lúc khởi động lại chỉ mất vài giây tín hiệu, không có dòng sai. |
| Quay lui | **Đạt** | Chép lại bundle cũ + cùng lệnh `--force-recreate`. Bản cũ chỉ làm lại lỗi P2 (dòng thừa đã lọc, không lộ dữ liệu). |

## 4. Thẻ feedback

### FB-R5-SEC-OPS214-S1
- Mức độ: Suggestion
- Vị trí: `product/infra/ci/check-caddy-landing.sh` mục 5b (sau `redir_case "GET http://www.…/"`)
- Vấn đề: CI chỉ kiểm dòng 308 của host chính trên stdout (`http.log.access.main`, IP /24, không query). Dòng 308 của `http://www…` giờ đi qua logger mặc định `http.log.access`, tức là dựa vào sink `log default` toàn cục, nhưng chưa có ca nào khóa điều đó. SEC đã chạy tay và thấy đúng (mục 2).
- Vì sao quan trọng: nếu sau này ai sửa khối `log default` (đổi bộ lọc, thêm `exclude`), dòng của www và của Host lạ trên :80 có thể ra stdout không mask mà CI vẫn xanh.
- Đề xuất sửa: thêm một `jq` như ca của host chính: có ít nhất một dòng `logger == "http.log.access"`, `status == 308`, `request.host == "www.landing.localhost"`, `remote_ip` /24, không có `request.headers`. Ca `http://www…/` thêm `?utm_source=x` để kiểm luôn query.
- Trạng thái: Open

### FB-R5-SEC-OPS214-S2
- Mức độ: Suggestion
- Vị trí: `rounds/round-05/outputs/OPS/report.md` §23.11 bước 4, gạch "mở `https://ottimo.vn/` bằng trình duyệt → tệp events tăng đúng 1 dòng (`pv`)"
- Vấn đề: bước này thêm một lượt `pv` của chính đội vào số đếm production ngày cài. Ngược lại, nếu trình duyệt bật GPC thì tệp không tăng, và người cài có thể tưởng bản sửa hỏng.
- Vì sao quan trọng: đúng số và đọc đúng kết quả kiểm. Bước smoke của `landing-events.sh on` đã ghi rõ "DATA phải trừ 1", bước này nên ghi tương tự.
- Đề xuất sửa: thêm vào bước 4: "trình duyệt không bật GPC; ghi giờ mở để DATA trừ 1 `pv` của ngày 09/12 (hoặc ngày cài)". Hoặc thay bằng `curl -X POST -H 'Content-Length: 0' https://ottimo.vn/e/1/pv/home/en/direct/d` → 204 và cũng ghi giờ để trừ.
- Trạng thái: Open

### FB-R5-SEC-OPS214-S3
- Mức độ: Suggestion
- Vị trí: §23.11 bước 4 (kiểm sau cài)
- Vấn đề: ACME HTTP-01 không thử được ở local (chứng chỉ hiện có còn hạn, CI dùng issuer nội bộ). Theo cấu hình thì không đổi (mục 3), nhưng lượt gia hạn kế tiếp là lần đầu đường :80 mới được dùng thật.
- Vì sao quan trọng: nếu gia hạn hỏng thì không lộ dữ liệu, nhưng có thể làm trang chính hết chứng chỉ.
- Đề xuất sửa: thêm vào bước 4 lệnh `dc logs --since 10m landing | grep -ciE 'error.*(acme|certificate|challenge)'` → 0. Thêm một dòng nhắc: theo dõi lượt gia hạn đầu tiên sau ngày cài (`ops-check.sh` mục hạn chứng chỉ, nếu đã có).
- Trạng thái: Open

## 5. Điểm làm tốt

- Tìm đúng nguyên nhân gốc (logger theo tên host, không theo cổng) bằng Caddy thật, không đoán. Chọn cách sửa ở tầng cấu hình, nên server :80 về cấu trúc không thể có logger `events`, thay vì lọc dòng thừa ở script cộng.
- Mục 5b chạy đỏ trên Caddyfile cũ và xanh trên bản sửa. Ca kiểm dựng lại đúng request của 08/12 và còn kiểm luôn các tuyến 301.
- Runbook §23.11 giải thích rõ vì sao cần `--force-recreate`, có số dòng trước/sau, có quay lui, và báo trước lượt cộng đêm 10/12 có thể vẫn thoát 1.
