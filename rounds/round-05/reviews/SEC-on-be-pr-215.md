# SEC review – PR #215 `owner-password-reset` (Round 5, bước Review, 15/12/2026)

- PR: #215, branch `r5-owner-password-reset`, head review `7911b088`.
- Phạm vi: `src/admin/owner-password-reset-cli.ts`, `src/modules/identity/public/owner-password-reset.ts`, `scripts/owner-password-reset.sh`, mẫu thư `password_reset_by_operator`, test unit + integration, `infra/server/README.md` mục 12.1a, hướng dẫn `01` mục 1.2 và 1.7, release notes, decision-log 15/12. Đối chiếu khuôn `mfa-operator-reset-cli.ts` + `operator-reset.ts` (SEC 06.33, ESC-027 B).
- Cách review: đọc mã và diff, đọc `bin/dc` (đường stdin), đọc trạng thái CI. Không SSH máy chủ, không chạy lệnh trên staging/production.

## Kết luận: **ĐẠT CÓ ĐIỀU KIỆN**

Thiết kế đúng hướng và chặt: không có đường HTTP, mật khẩu tạm chỉ qua stdin, giữ 2 bước, thu hồi phiên, audit + thư. Không có lỗ Critical/High trong mã. Điều kiện trước khi merge và trước lần chạy thật:

1. **Trước merge:** sửa thẻ 01 (CI `gitleaks` đỏ trên chính commit của PR).
2. **Trước lần chạy production đầu tiên:** đóng thẻ 02 (nguyên tắc xác minh danh tính trong README, thủ tục ngoài repo mở rộng cho lệnh này và cho ca chạy cả hai lệnh). Diễn tập staging như README đã ghi, rồi SEC điền "SEC duyệt ngày".

## Kết quả theo từng điểm kiểm

| Điểm kiểm | Kết quả | Bằng chứng |
|---|---|---|
| Mật khẩu không vào argv | Đạt | CLI chỉ nhận 4 cờ; `--password`, đối số trần, `--x=value` bị từ chối mã 2 và câu báo lỗi không lặp giá trị (`parseOwnerResetArgs`, test units dòng 47–68). |
| Không vào lịch sử shell / `ps` | Đạt | Lệnh INV gõ dùng `read -rs`; dòng lệnh chỉ chứa `"$p"`, `printf` là builtin nên giá trị không xuất hiện trong `ps` máy Mac; trên máy chủ giá trị chỉ đi qua stdin của `ssh → sudo → dc → docker compose exec -T → node`. `bin/dc` không đọc stdin, không bật `set -x`. Có `unset p p2` cuối lệnh. |
| Không vào log / output / thông báo lỗi | Đạt | Output đúng một dòng; nhánh lỗi chỉ in tên lỗi + mã Postgres (`failed: <Name> (<code>)`); lỗi chính sách chỉ in mã (`OwnerResetPolicyError.codes`). Câu thông báo `readPasswordLine` không chứa dữ liệu. Postgres chỉ nhận hash (`$2` của UPDATE), không nhận bản rõ. |
| Không vào audit / outbox / thông báo / idempotency | Đạt | `after` = `operator, ticketRef, passwordReset, lockCleared`; outbox payload = `template, userIds, owners`. Test integration dòng 350 quét mọi bảng đó tìm mật khẩu tạm. |
| Kể cả khi lỗi | Đạt | Chính sách kiểm trước khi chạm DB (mã 4 không mở kết nối); mọi mã ≠ 0 không đổi gì (một giao dịch, test 123/148/173). |
| Stdin là terminal bị từ chối | Đạt | `stdin.isTTY` → mã 2; README cấm `ssh -t`. Chặn trường hợp operator gõ mật khẩu hộ vào phiên tương tác. |
| Chỉ OWN | Đạt | Không có vai `owner` còn hiệu lực → `not_owner` (mã 3). Tài khoản `disabled` (khóa tay) → từ chối, lệnh không mở lại. `locked` không hạn là khóa cứng do gõ sai (`auth.service` dòng 505–520), mở là đúng. |
| Không còn OWN khác | Đạt | Cùng điều kiện Desk (`assertOwnsEveryProperty`): OWN khác `active`, không đang khóa tạm, có `owner` trên mọi cơ sở người kia có vai. Hàng vai bị `FOR UPDATE OF r`, nên `setRoles` song song phải chờ. Ghi chú nhỏ ở thẻ 05. |
| Thu hồi phiên | Đạt | Mọi `user_session` → `revoked_reason = 'password_reset'`, `roles_version + 1`, xóa `mfa_login_challenge`. |
| `must_change_password` | Đạt | Bật trong cùng UPDATE; test 313 kiểm luồng đăng nhập → mã 2 bước → buộc đổi. |
| Gỡ khóa | Đạt | Bộ đếm, khóa tạm, `lock_count_24h`, `locked → active`; `lockCleared` ghi vào audit. |
| Giữ 2 bước | Đạt | Không chạm khóa bí mật, mã khôi phục, máy tin cậy; test 313 xác nhận vẫn hỏi mã sau khi đổi mật khẩu. Đây là chốt chặn chính: ai lạm dụng lệnh vẫn thiếu yếu tố thứ hai. |
| Audit | Đạt | `security / user.password_reset_by_operator`, allowlist `operator`, `lockCleared` khai báo trong file; `ticketRef`, `passwordReset` đã có trong allowlist chung. CLI nạp `audit-entities` (test registry đã thêm). |
| Thư bảo mật | Đạt | Mẫu EN dẫn, VI hỗ trợ, không link, không tên đăng nhập, không mã; nói rõ 2 bước không đổi và "không yêu cầu thì báo đội trong hôm nay". Không có email → vẫn xếp outbox, `NO_RECIPIENT` hiện ở `email_dead`, output nói rõ. Gợi ý thêm ở thẻ 06. |
| Không có đường HTTP | Đạt | Chỉ CLI import hàm reset (test units dòng 160); CI "no test endpoints" và "API contract" xanh; không đổi OpenAPI/RBAC. |
| Thủ tục xác minh danh tính | **Thiếu** | README 12.1a không nêu nguyên tắc xác minh và không trỏ tới thủ tục ngoài repo. Thẻ 02. |
| CI | **Đỏ** | Job `gitleaks` (quét toàn lịch sử) fail trên `7911b088`, `generic-api-key` ở test units dòng 17; `main` @ `1eb5b358` xanh. Các job khác còn chạy lúc review. Thẻ 01. |

## Thẻ feedback

### FB-R5-SEC-BE-215-01
- Mức độ: Major
- Vị trí: CI job `gitleaks`, run 49486476702 trên `7911b088`: `product/services/api/test/owner-password-reset-units.test.ts` dòng 17 (hằng `SECRET` gán mật khẩu tạm giả) (log: RuleID `generic-api-key`, leaks found: 1)
- Vấn đề: PR chỉ có một commit và gitleaks fail trên commit đó, trong khi `main` xanh. Log xác nhận quy tắc mặc định `generic-api-key` bắt tên biến `SECRET` gán chuỗi dài. Giá trị là mật khẩu tạm giả của test, không phải bí mật thật.
- Vì sao quan trọng: CI đỏ chặn merge; và mỗi lần bỏ qua gitleaks là lần đội quen coi cảnh báo bí mật là nhiễu.
- Đề xuất sửa: cách ưu tiên: đổi tên hằng thành `TEMP` (như test integration đã dùng) để không thêm mục allowlist. Nếu vẫn bị bắt vì giá trị: thêm regex neo chính xác `^<giá trị của hằng>$` vào `.github/gitleaks.toml`, kèm lý do, theo cách các mục `Wrong-pass-2026` đang làm. Không dùng allowlist theo đường dẫn cả thư mục `test/`. Vì gitleaks quét toàn lịch sử: sửa bằng commit mới thì commit cũ vẫn bị quét, nên hoặc squash/amend commit của PR (branch chưa merge), hoặc thêm SHA đầy đủ vào `commits` của `gitleaks.toml` kèm ghi chú SEC đã xem. SEC đồng ý trước cả hai cách. Lưu ý: commit review đầu tiên của SEC trên branch này (`b44d2f1e`) đã chép nguyên dòng test vào file review, nên nhiều khả năng cũng bị `generic-api-key` bắt; commit sau đã gỡ. Khi squash thì gộp cả `b44d2f1e`; khi dùng `commits` thì thêm cả SHA đó (hoặc dùng regex neo theo giá trị, phủ cả hai). Lỗi này của SEC, không phải của BE.
- Trạng thái: Open

### FB-R5-SEC-BE-215-02
- Mức độ: Major
- Vị trí: `product/infra/server/README.md` mục 12.1a (khối "Ai chạy"); thủ tục ngoài repo của SEC 06.33
- Vấn đề: README nói INV tự chạy từ Mac bằng khóa SSH quản trị, nhưng không nêu nguyên tắc xác minh danh tính cho các ca khác: người chạy không phải chính chủ tài khoản (sau này có OPS là người, hoặc INV chạy cho một OWN khác), yêu cầu đến qua tin nhắn/điện thoại, hoặc chủ đầu tư mất **cả** mật khẩu lẫn điện thoại 2 bước. Ca cuối nghĩa là chạy cả `owner-password-reset` lẫn `mfa-operator-reset`: người chạy chọn được mật khẩu tạm và gỡ được 2 bước, tức chiếm trọn tài khoản OWN duy nhất. Hướng dẫn `01` mục 1.7 lại viết "đội kỹ thuật đặt lại được", dễ hiểu là gọi điện nhờ là xong. Cờ `--ticket` trỏ tới một hồ sơ xác minh mà repo chưa nói là có cho lệnh này.
- Vì sao quan trọng: chốt chặn duy nhất còn lại khi 2 bước cũng bị gỡ là thủ tục con người. Kẻ giả danh chủ đầu tư nhắm đúng vào khâu này (gọi điện, nhắn Zalo, nói đang gấp).
- Đề xuất sửa: thêm vào 12.1a một đoạn **nguyên tắc** (không ghi chi tiết thủ tục, không dữ liệu cá nhân): (a) chính chủ tài khoản tự gõ mật khẩu tạm bằng `read -rs`, trên máy của mình hoặc ngồi cạnh người chạy; người chạy không bao giờ chọn hay biết mật khẩu tạm; (b) không chạy theo yêu cầu qua tin nhắn, email, điện thoại; người chạy không phải chính chủ thì xác minh tận mặt theo thủ tục ngoài repo trước khi chạy; (c) chạy cả hai lệnh (mất mật khẩu và mất 2 bước) chỉ khi đã xác minh tận mặt, không chạy cách ngày qua kênh từ xa; (d) `--ticket` là mã hồ sơ xác minh ngoài repo, không chứa dữ liệu cá nhân; (e) agent không chạy lệnh này. OPS (người) mở rộng thủ tục ngoài repo của SEC 06.33 để phủ lệnh mới và ca chạy cả hai; SEC duyệt cùng lúc với diễn tập staging. Sửa câu ở `01` mục 1.7 thành "đội kỹ thuật hướng dẫn anh/chị tự đặt lại trên máy chủ" cho khớp README.
- Trạng thái: Open

### FB-R5-SEC-BE-215-03
- Mức độ: Minor
- Vị trí: `product/services/api/src/modules/identity/public/operator-reset.ts`, `src/admin/mfa-operator-reset-cli.ts` (lệnh MFA cũ); ghi chú rủi ro của BE trong `rounds/round-05/outputs/BE/owner-password-reset.md`
- Vấn đề: lệnh MFA cũ không kiểm vai và không kiểm "còn OWN khác": nó gỡ 2 bước của **bất kỳ** tài khoản nào có tên đăng nhập. Theo SEC 06.33 / BR-437 lệnh này chỉ dành cho "OWN duy nhất mất cả điện thoại lẫn mã khôi phục"; hướng dẫn `01` mục 1.7 cũng ghi rõ nhân viên **không** nhờ đội kỹ thuật đặt lại 2 bước. Hai lệnh giờ có điều kiện khác nhau.
- Vì sao quan trọng: rủi ro thấp vì người có SSH vốn đã có quyền DB, và lệnh MFA không tự mở tài khoản (vẫn cần mật khẩu), có thư + thông báo OWN. Nhưng điều kiện trong mã là hàng rào chống lỡ tay và chống bị dụ ("em là quản lý, mất điện thoại, anh gỡ giúp") – đúng ca mà quy trình cấm. Hai lệnh cùng khuôn mà khác điều kiện cũng làm thủ tục khó viết.
- Đề xuất sửa (SEC quyết theo câu hỏi của BE): **có**, thêm cùng điều kiện cho lệnh MFA: từ chối (mã 3) khi tài khoản không có vai `owner` còn hiệu lực, khi `disabled`, hoặc khi còn OWN khác `active`, không khóa tạm, có `owner` trên mọi cơ sở của người đó; câu báo trỏ về Desk "Đặt lại xác thực 2 bước". Tách hàm kiểm dùng chung giữa hai lệnh để không lệch nữa. Không thêm cờ `--force`. Làm PR riêng, gộp vào v1.0.8 trước khi SEC duyệt thủ tục; không chặn PR này.
- Trạng thái: Open

### FB-R5-SEC-BE-215-04
- Mức độ: Minor
- Vị trí: `product/infra/server/README.md` mục 12.1a bước 1
- Vấn đề: khối lệnh có hai dòng. Dán vào zsh của macOS (bracketed paste) thì chạy đúng như một khối; nhưng nếu terminal không bật bracketed paste, `read -rs p` sẽ đọc luôn dòng thứ hai làm "mật khẩu" và lệnh hỏng theo cách khó hiểu. Nếu INV bấm Ctrl+C giữa chừng, `unset p p2` không chạy và giá trị còn trong biến của phiên shell.
- Vì sao quan trọng: thủ tục chạy hiếm, dưới áp lực; một lần hỏng dễ dẫn tới chế tác ngẫu hứng (ví dụ `ssh -t` hay gõ mật khẩu vào tham số).
- Đề xuất sửa: gộp thành một dòng (hoặc bọc trong `( … )` subshell để biến tự mất khi xong hay khi Ctrl+C), và thêm câu "Ctrl+C giữa chừng: đóng tab Terminal". Giữ nguyên `read -rs`, không `ssh -t`.
- Trạng thái: Open

### FB-R5-SEC-BE-215-05
- Mức độ: Suggestion
- Vị trí: `owner-password-reset.ts`, truy vấn OWN khác (`o.locked_until IS NULL OR o.locked_until <= $3`)
- Vấn đề: OWN khác đang **khóa tạm** (vài phút do gõ sai) bị coi là "không đặt lại được", nên lệnh chạy được dù chỉ cần chờ hết khóa là người đó dùng Desk.
- Vì sao quan trọng: thấp. Muốn lợi dụng vẫn phải có SSH; hiện chỉ có một OWN.
- Đề xuất sửa: tùy BE: chỉ loại OWN khác khi `status <> 'active'` (khóa cứng / `disabled`), còn khóa tạm thì từ chối và báo "chờ hết khóa rồi dùng Desk". Nếu giữ như cũ, ghi lý do vào decision-log.
- Trạng thái: Open

### FB-R5-SEC-BE-215-06
- Mức độ: Suggestion
- Vị trí: outbox `owners: false`; mẫu `password_reset_by_operator`
- Vấn đề: thư chỉ tới email của chính tài khoản. Nếu kẻ xấu đã chiếm hộp thư đó (cách hay gặp để lừa đội kỹ thuật), không ai khác biết lệnh đã chạy.
- Vì sao quan trọng: phát hiện muộn. Rủi ro thấp vì 2 bước vẫn giữ.
- Đề xuất sửa: cân nhắc gửi thêm một bản (không tên đăng nhập, không email) tới hộp thư chung của cơ sở (`EMAIL_FROM`, như báo cáo tuần). Cần ARC/INT xem có hợp mô hình thư hiện tại; không bắt buộc cho v1.0.8.
- Trạng thái: Open

## Giả định
- Repo công khai: README chỉ ghi nguyên tắc, thủ tục chi tiết và hồ sơ xác minh ở ngoài repo (giống SEC 06.33).
- Khóa SSH `ottimo-admin` chỉ có trên Mac của INV; agent không chạy lệnh này (README đã ghi).

## Điểm làm tốt (giữ lại)
- Từ chối stdin là terminal: chặn đúng ca người chạy gõ hộ mật khẩu.
- Kiểm chính sách trước khi mở DB, mọi lỗi chỉ in mã: không có đường nào để giá trị lọt ra output, kể cả khi sai.
- Giữ 2 bước và test end-to-end chứng minh mã vẫn được hỏi sau khi đổi mật khẩu, cộng test quét audit/outbox/notification tìm mật khẩu tạm.
