# BE – Lệnh `owner-password-reset` (Round 5, Sản xuất, 15/12/2026)

## Đã làm gì
- Lệnh quản trị đặt mật khẩu tạm cho chủ đầu tư duy nhất quên mật khẩu, cùng khuôn lệnh MFA (SEC 06.33, ESC-027 B, BR-437). Không có endpoint HTTP.
- Mật khẩu tạm đọc từ stdin, đúng một dòng. Lệnh từ chối khi stdin là terminal. Mật khẩu không bao giờ nằm trong tham số, log, audit hay output, kể cả khi sai.
- Kiểm theo chính sách mật khẩu hiện có (`passwordPolicyErrors`). Chỉ áp cho vai OWN, và chỉ khi không còn OWN nào khác đang hoạt động đặt lại được trên Desk.
- Trong một giao dịch: đặt hash; bật `must_change_password`; gỡ khóa do gõ sai; tăng `roles_version`; thu hồi phiên và lượt 2 bước đang dở. Không gỡ 2 bước. Ghi audit security `user.password_reset_by_operator` và xếp outbox thư `password_reset_by_operator`.
- Mẫu thư mới trong `integrations/notification/email-templates.ts`: EN dẫn, VI hỗ trợ, không emoji, không link, dùng màu brand.
- Mã thoát: 0 / 2 / 3 / 4 / 1. Output chỉ một dòng, email ở dạng che.

## File tạo/sửa
- `product/services/api/src/modules/identity/public/owner-password-reset.ts` (mới)
- `product/services/api/src/admin/owner-password-reset-cli.ts` (mới)
- `product/services/api/scripts/owner-password-reset.sh` (mới)
- `product/services/api/test/owner-password-reset-units.test.ts`, `test/integration/owner-password-reset.test.ts` (mới)
- `product/services/api/test/worker-audit-registry.test.ts` (thêm CLI vào danh sách entrypoint phải nạp `audit-entities`)
- `product/integrations/notification/email-templates.ts` và `.test.ts`
- `product/infra/server/README.md` mục 12.1a; `product/docs/manual/guides/01-chu-dau-tu-quan-ly.md` mục 1.7 và dòng đầu mục 1.2; `product/docs/release-notes.md` mục v1.0.8
- `01-decisions/decision-log.md`

## Giả định
- "OWN khác đặt lại được" có nghĩa là: người khác, đang `active`, không bị khóa tạm, và có vai `owner` trên mọi cơ sở của người cần đặt lại (decision-log 15/12).
- Tài khoản `disabled` không được đặt lại bằng lệnh này.
- Thư không gửi bản sao cho OWN khác: khi lệnh chạy được thì không còn OWN nào khác đang hoạt động.

## Rủi ro / vướng mắc
- Lệnh MFA (`operator-reset.ts`) **không** kiểm "còn OWN khác", nên khác điều kiện của lệnh mới. Việc có thêm điều kiện này cho lệnh MFA hay không là việc riêng: SEC quyết.
- Worker phải chạy cùng image v1.0.8. Image cũ không biết mẫu thư mới: dòng outbox kết thúc `BAD_TEMPLATE`.
- Chưa diễn tập trên staging.

## Việc chưa xong
- SEC review PR. Sau khi v1.0.8 lên staging, OPS hoặc QA diễn tập mục 12.1a.
