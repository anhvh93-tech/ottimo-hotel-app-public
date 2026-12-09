# ARC review – OPS `r5-landing-weekly`: tóm tắt tuần + đếm yêu cầu website theo ngày (ARC 209-07 phần còn lại, QC P1)

- Round 5 · Bước: Review · Người review: ARC · Ngày 08/12/2026
- Nhánh `r5-landing-weekly` @ `59fd4479`, `git diff origin/main...HEAD` (11 tệp). Đọc: `DATA-spec.md` A3/A4, B1–B3, E2 việc 5–6, AC7; thẻ 209-07 trong `ARC-on-ops-pr-209.md`; `qc/fb-inv-014-qc-gate.md` §3.4 P1; OPS report §23.8–23.9; `bin/landing-events.sh` (dòng ghi `state/landing-events.log`); `docker-compose.prod.yml` (service `worker`); `worker-jobs.ts` (giữ/xóa `website_booking_request`).
- Đã chạy `bash product/infra/server/test/landing-events-weekly.test.sh` trên máy ARC (Docker, DB dev thật): **48 ok, 0 failed**, 11 giây. Không chạy được shellcheck (máy ARC không có), dựa vào kết quả OPS.

## 1. Kết luận

**ĐẠT CÓ ĐIỀU KIỆN.**

Thiết kế đúng hướng và đúng spec ở mọi điểm chính. Không có Blocker, không có Major. Điều kiện chia theo 2 mốc:

**Trước thứ Hai 14/12 (mốc QC P1):**
1. SEC review đạt (QC P1 đòi ARC + SEC).
2. PR vào `main` có CI xanh, gồm step mới trong `infra-scripts`. Nhánh chưa có lượt CI nào.
3. Làm mới bundle `infra/` production và cài unit theo README 12.4. Sau đó chạy **thật một lần qua unit, có gửi mail** (thẻ 03), không chỉ `--print`.

**Trước thứ Hai 21/12** (lần đầu có so sánh với tuần trước): sửa thẻ 01, 02, 04. Không chặn 14/12. Lý do: tuần đầu 07–13/12 chưa có tuần trước, nên dòng 1 in "chưa có tuần trước".

## 2. Trả lời các điểm ORC yêu cầu kiểm

| # | Điểm | ARC |
|---|---|---|
| 1 | Khuôn B3 | **Đạt.** Tiêu đề, 9 dòng, 3 câu cuối đúng từng nhãn. "Lượt vào" = `pv` có `src ≠ self` (A4 dòng 119–121). Dòng 2 có tổng bằng dòng 1: `other` → "khác", `direct` → "không rõ" (A4 dòng 125). Dòng 9 ghi "đã trừ N lượt thử" đúng câu SEC R5-05. Email multipart: text/plain là khuôn, HTML chỉ dùng #2B2B28/#F4F0E8/#B08D57, Lora/Be Vietnam Pro, một đường kẻ Light Oak, không emoji (test kiểm màu). |
| 2 | Mapping event/pos theo allowlist | **Đạt.** Đối chiếu `track-allowlist.json`: `sec` 7 mục, `plan` 5 vị trí, 4 slug phòng (`gallery`/`room`), 6 kênh liên hệ (cộng mọi `pos`), `map`, `addr`, `facebook`, `lang` (`header`+`suggest`), `faq` `q1…q12` (sắp theo số, không theo chữ), `form_start`. Không sót cặp nào có trong bảng. Mẫu số "trên 100 lượt xem" = `pv/home` mọi `src`, gồm cả `self`. Chọn vậy là nhất quán: đổi ngôn ngữ thì trang tải lại và lại phát `sec`. |
| 3 | Ranh giới tuần/ngày VN | **Đạt.** Ngày VN đã có sẵn trong CSV (B1). Tuần thứ Hai–Chủ nhật tính bằng `now + 7h`. Chạy bù thứ Ba–Chủ nhật vẫn ra đúng tuần vừa qua. SQL dùng `AT TIME ZONE 'Asia/Ho_Chi_Minh'`. Test kiểm 16:59:59Z và 17:00:00Z ở cả hai đầu tuần. |
| 4 | Loại ngày có cờ khỏi mọi số của tuần | **Chấp nhận.** B3 chỉ viết "không tính vào so sánh". Nhưng dòng 9 của khuôn viết "ngày có dấu hiệu bất thường, **chưa tính**". Đọc cả hai thì loại khỏi mọi số là cách hiểu nhất quán duy nhất: nếu tổng tuần vẫn có ngày bị bơm thì dòng 2–8 sai, chỉ dòng 1 đúng. `baseline_short` không loại ngày (đúng). DATA xác nhận khi nghiệm số (thẻ 05). |
| 5 | So sánh theo trung bình/ngày | **Đạt về nguyên tắc.** Có hai lỗi biên: ngày bật đếm chỉ có một phần ngày nhưng tính như ngày đủ (thẻ 01); tuần này 0 ngày dùng được thì in "−100 %" (thẻ 02). |
| 6 | Trừ smoke | **Đạt.** Đọc máy từ `state/landing-events.log`, không đọc runbook viết tay. Chỉ trừ dòng `code=204`. Mỗi lần trừ 1, không xuống dưới 0, chỉ trừ ở ngày dùng được. Lần smoke 08/12 lúc 08:47:34Z thuộc ngày VN 08/12, sẽ bị trừ trong tóm tắt 14/12. Lượt mở trang bằng trình duyệt ở S2/S3 ngày 08/12 không bị trừ, đúng chữ của spec. Thẻ 01 xử lý luôn chỗ này. |
| 7 | Hành vi lỗi | **Đạt.** CSV/cờ/done thiếu hoặc sai khuôn: không gửi, `ottimo-alert`, thoát 1. DB lỗi: vẫn gửi, dòng 6 ghi "không đọc được", dòng 9 có ghi chú, sau đó thoát 1. Mail lỗi hoặc worker không trả lời: thoát 1. Trước khi in hoặc gửi đều chặn `events-<số>` và `@`. |
| 8 | Chạy lại `--week` | **Đạt.** Phải là thứ Hai của tuần đã hết. Không ghi tệp nào, nên chạy lại an toàn. Mỗi lần chạy không có `--print` thì gửi thêm một mail; chấp nhận vì là thao tác tay. |
| 9 | Timer `Persistent` | **Đạt, cần thêm ràng buộc thứ tự.** Lỡ một thứ Hai thì lần chạy bù vẫn tính đúng tuần. Lỡ trên một tuần thì chỉ bù tuần gần nhất, tuần cũ chạy tay bằng `--week`. Khi máy khởi động lại sau 08:00 thứ Hai, timer ngày và timer tuần cùng chạy bù. Tuần có thể đọc CSV trước khi ngày ghi xong Chủ nhật (thẻ 04). |
| 10 | Container worker dùng một lần | **Chấp nhận.** Cùng đường với `mail-test.mjs` đã chạy trên production ở R4. Chi tiết: cùng import, cùng `resolveFileSecrets`, cùng lưới `egress`. Tài nguyên: `mem_limit` 768m và `pids_limit` 300 của worker, sống vài giây, một lần mỗi tuần. Phụ thuộc image: dùng `IMAGE_TAG` đang chạy, nên image chắc chắn có trên máy (`--no-deps`, không pull). Thoái lui api về image trước R4 thì mất module SMTP. Rủi ro nhỏ, khi đó có lỗi "no answer" và cảnh báo. Thời gian: SMTP có timeout 15/10/30 s trong `createSmtpTransport`, nhưng `dc run` và unit thì không (thẻ 04). Đặc quyền: container mail có mọi secret của worker (thẻ 07). |
| 11 | Test có chạy thật trong CI | **Có.** Step riêng trong `infra-scripts`, cạnh `guest-demographics.test.sh`, `landing-events-daily.test.sh` cùng dùng `lib-devdb.sh`. Runner `ubuntu-24.04` có Docker sẵn. Job có `setup-node` nên phần `weekly-mail.mjs` chạy; thiếu node khi `CI=true` thì báo FAIL, không SKIP. Job `main` gần nhất mất khoảng 4 phút, thêm khoảng 30 giây, vẫn dưới `timeout-minutes: 10`. Tệp test nằm trong danh sách shellcheck. |
| 12 | Chạy được trên production trước 14/12 | **Được**, nếu ORC làm 3 việc của §23.9 và thêm một lần chạy thật qua unit (thẻ 03). Các tệp daily đã có từ lần chạy 09/12 00:15. Không cần `.env` mới. Unit chạy bằng `ottimo`, cùng mức gia cố với unit ngày. |

Giả định OPS (§23.9) – ARC nhận:
- **Loại `spam` và `erased_on_request` khỏi "yêu cầu nhận trong Desk".** Đã kiểm `worker-jobs.ts`. Hạn giữ dữ liệu chỉ xóa trắng cột, không xóa dòng, trừ dòng `spam`, mà `spam` vốn đã bị loại. Nhờ vậy chạy lại một tuần cũ vẫn ra cùng số. Yêu cầu khách xin xóa thật cũng bị loại, đã ghi trong SQL. DATA cần biết điểm này khi đối chiếu (thẻ 05).
- **Người nhận = `EMAIL_FROM`.** Đúng SEC S2. Địa chỉ không đi qua argv, stdin hay log.
- **`--property DLT` cố định trong unit.** Đúng ở quy mô một cơ sở.

## 3. Thẻ feedback

### FB-R5-ARC-OPS-WK-01
- Mức độ: Minor
- Vị trí: `landing-events/weekly.jq` hàm `usable()` và ghi chú dòng 9.
- Vấn đề: Ngày bật đếm, và ngày tắt/bật lại sau này, chỉ có số của một phần ngày nhưng được tính như một ngày đủ trong trung bình/ngày. Ví dụ ngày 08/12: đếm từ 15:47 VN, và có thêm lượt mở trang kiểm S2/S3 của đội không bị trừ.
- Vì sao quan trọng: Tóm tắt 21/12 so tuần 14–20 với 07–13. Tuần 07–13 có 6 ngày dùng được, trong đó 08/12 chỉ có khoảng 8 giờ. Trung bình/ngày của tuần trước bị kéo thấp, nên dòng 1 có thể báo tăng khoảng +10 % không có thật. Đây là con số so sánh đầu tiên INV đọc.
- Đề xuất sửa: `state/landing-events.log` đã có dòng `<UTC> switch LANDING_EVENTS=on|off …`. Ngày VN có dòng `switch` được coi như ngày có cờ: không tính, và nêu tên ở dòng 9 kiểu "08/12 (ngày bật/tắt đếm)". Lượt kiểm S2/S3 cùng ngày cũng bị loại theo. Thêm một ca test. DATA xác nhận cách này hoặc chọn cách khác (ví dụ chỉ ghi chú) trước khi OPS sửa.
- Trạng thái: Open – mốc trước 21/12.

### FB-R5-ARC-OPS-WK-02
- Mức độ: Minor
- Vị trí: `weekly.jq` dòng 51–54 (`$cmp`).
- Vấn đề: Tuần trước có ngày dùng được (`$npu > 0`) nhưng tuần này không có ngày nào (`$nu = 0`), vì timer ngày hỏng cả tuần hoặc mọi ngày bị cờ. Khi đó `$entries / max($nu, 1) = 0`, dòng 1 in "0 (−100 %)".
- Vì sao quan trọng: INV đọc thành "lượt vào giảm sạch". Thực ra là không có dữ liệu. Dòng 9 có ghi "thiếu dữ liệu 7 ngày" nhưng ở xa, dễ bị bỏ qua.
- Đề xuất sửa: `$nu == 0` thì `$cmp` = "không so được, tuần này không có ngày dùng được". Có thể thêm ngưỡng tối thiểu, ví dụ `$nu < 3` thì không in %, DATA chọn. Thêm một ca test.
- Trạng thái: Open – mốc trước 21/12.

### FB-R5-ARC-OPS-WK-03
- Mức độ: Minor (điều kiện của mốc 14/12)
- Vị trí: OPS report §23.9 "Việc trên máy chủ" bước 3; README 12.4 "Tóm tắt tuần".
- Vấn đề: Kế hoạch kiểm trước 14/12 chỉ có `--week 2026-11-30 --print`. Cách này kiểm được phần đọc CSV và DB, nhưng không kiểm 3 thứ sau:
  - `dc run … worker` chạy dưới systemd (user `ottimo`, `PrivateTmp`, `UMask 0077`, `cd` của unit);
  - đường SMTP relay;
  - mail có tới hộp thư chung và hiển thị đúng brand hay không.
  Lần gửi thật đầu tiên sẽ là 08:00 sáng 14/12, chính là mốc.
- Vì sao quan trọng: Mốc QC P1 là "chạy được trên production". Lỗi ở đường gửi chỉ lộ ra đúng sáng thứ Hai. Theo P1, lúc đó phải ghi decision-log vì trễ mốc.
- Đề xuất sửa: Sau khi cài unit, chạy một lần trong 09–13/12 bằng `sudo systemctl start ottimo-landing-events-weekly@ottimo-prod.service`. Thứ Ba–Chủ nhật thì tuần mặc định là 30/11–06/12, toàn số 0, "thiếu dữ liệu 7 ngày". Kiểm 3 thứ:
  - `systemctl status` báo `Result=success`;
  - `journalctl` có "summary sent to the shared mailbox";
  - mail có trong hộp thư chung, hiển thị đúng nền Ivory và chữ Ink.
  Ghi "chạy, ngày, mã thoát" vào báo cáo, không dán nội dung mail. OPS thêm bước này vào README 12.4.
- Trạng thái: Open – điều kiện trước 14/12.

### FB-R5-ARC-OPS-WK-04
- Mức độ: Minor
- Vị trí: `systemd/ottimo-landing-events-weekly@.service`; `bin/landing-events-weekly.sh` dòng 108.
- Vấn đề:
  - (a) Unit `Type=oneshot` mặc định không có timeout khởi động, và `dc run` không bọc `timeout`. Docker treo thì unit treo vô hạn, không có cảnh báo, và lần chạy sau không khởi động được.
  - (b) Unit tuần không có `After=ottimo-landing-events@%i.service`. Khi máy bật lại sau 08:00 thứ Hai, hai timer `Persistent` cùng chạy bù. Unit tuần có thể đọc CSV trước khi unit ngày cộng xong Chủ nhật, nên Chủ nhật bị báo "thiếu dữ liệu".
- Vì sao quan trọng: Cả hai đều hiếm. Nhưng một bản tóm tắt thiếu ngày hoặc không bao giờ tới thì chỉ lộ ra khi INV hỏi.
- Đề xuất sửa:
  - `TimeoutStartSec=15min` cho unit tuần, và cho cả unit ngày cùng lượt;
  - `timeout 300 dc run …` trong script;
  - thêm `After=ottimo-landing-events@%i.service` vào `[Unit]` của unit tuần. Chỉ có tác dụng xếp thứ tự khi cả hai cùng được xếp hàng, không kéo unit ngày chạy thêm.
- Trạng thái: Open – mốc trước 21/12, có thể làm cùng thẻ 01/02.

### FB-R5-ARC-OPS-WK-05
- Mức độ: Nit
- Vị trí: `weekly.jq` (quy tắc loại ngày có cờ, định nghĩa "yêu cầu nhận trong Desk").
- Vấn đề: Có 2 cách hiểu spec mà OPS chọn và ARC chấp nhận (§2 dòng 4 và giả định), nhưng DATA chưa ký:
  - ngày có cờ bị loại khỏi **mọi** số của tuần;
  - "Yêu cầu nhận trong Desk" không gồm `spam` và `erased_on_request`.
  Ngoài ra, khi một ngày bị cờ là cờ giả (ví dụ một bài Facebook lan rộng gây `spike`/`dominant_pv`), INV không thấy độ lớn của ngày đó.
- Vì sao quan trọng: B1 ghi "DATA nghiệm số". Hai quy tắc này đổi số INV đọc.
- Đề xuất sửa: DATA xác nhận 2 quy tắc khi nghiệm tóm tắt 14/12. Nên thêm tổng sự kiện của ngày bị cờ vào dòng 9, ví dụ "10/12 (spike, 2 340 sự kiện)". Chỉ là số, không làm lộ gì thêm.
- Trạng thái: Open – DATA.

### FB-R5-ARC-OPS-WK-06
- Mức độ: Nit
- Vị trí: `landing-events-weekly.sh` dòng 108–113.
- Vấn đề: Stderr của `dc run` bị bỏ (`2>/dev/null`). Khi worker không trả lời, cảnh báo chỉ có "no answer from the one-off worker", không có mã thoát hay lý do (ví dụ image thiếu, mạng `egress`, OOM).
- Vì sao quan trọng: Người trực phải chạy tay để tìm lý do vào đúng sáng thứ Hai.
- Đề xuất sửa: Giữ mã thoát của `dc run` và ghi vào alert. Có thể ghi thêm dòng stderr cuối nếu khớp mẫu an toàn (chỉ chữ thường, không `@`). Chương trình mail không in địa chỉ, nên rủi ro thấp.
- Trạng thái: Open – không có mốc.

### FB-R5-ARC-OPS-WK-07
- Mức độ: Nit
- Vị trí: `dc run … worker` (đường gửi mail).
- Vấn đề: Để gửi một mail chỉ có số tổng, container dùng một lần nhận mọi secret của worker (`data_kek_current`, `database_url`, khóa ký…) và volume blob. `mail-test.mjs` cũng vậy, nhưng đó là thao tác tay. Nay nó chạy tự động mỗi tuần.
- Vì sao quan trọng: Không mở thêm đường tấn công mới. Người chạy được `dc` đã ngang root, và chương trình đọc từ bundle của chính stack. Nhưng việc này đi ngược nguyên tắc đặc quyền tối thiểu, và mỗi lần chạy thêm một lần nạp KEK vào bộ nhớ.
- Đề xuất sửa: Không làm trong lượt này. Ghi backlog: sau này có service compose `mailer` (cùng image, chỉ có `email_smtp_password` + lưới `egress`, không có volume) cho `mail-test` và tóm tắt tuần. SEC cho ý kiến trong review của SEC.
- Trạng thái: Open – backlog, SEC.

## 4. Tổng hợp

| Thẻ | Mức | Mốc | Chủ |
|---|---|---|---|
| WK-01 ngày bật/tắt đếm tính như ngày đủ | Minor | 21/12 | OPS + DATA |
| WK-02 "−100 %" khi tuần này 0 ngày dùng được | Minor | 21/12 | OPS |
| WK-03 chạy thật qua unit, có gửi mail, trước mốc | Minor | **14/12** | ORC + OPS |
| WK-04 timeout unit/`dc run` + thứ tự sau unit ngày | Minor | 21/12 | OPS |
| WK-05 DATA ký 2 quy tắc, ghi số của ngày bị cờ | Nit | 14/12 (nghiệm) | DATA |
| WK-06 giữ mã/lý do lỗi của `dc run` | Nit | – | OPS |
| WK-07 container mail có đủ secret worker | Nit | backlog | SEC/OPS |

Thẻ ARC FB-R5-ARC-OPS-209-07: phần weekly + đếm `website_booking_request` **đạt về thiết kế và mã**. ARC đóng thẻ khi có đủ 3 điều kiện của mốc 14/12 ở §1 và WK-03 có kết quả trong báo cáo OPS.
