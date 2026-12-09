# Danh sách lỗi – Round 5

- Tác giả: QA | Mở: 06/11/2026 – Round 5 (bảo trì v1.0.5), bước Kiểm thử.
- Mức lỗi theo `product/docs/qa/test-strategy.md` mục 8; mẫu ghi theo mục 9.
- Mã: `BUG-R5-xxx`. Lỗi tồn các round trước nằm ở tệp của round đó, không chép lại:
  - `rounds/round-04/qa/bug-list.md`, `rounds/round-04/qa/bug-list-v1.0.4.md`;
  - `rounds/round-03/qa/bug-list.md`, `rounds/round-02/qa/bug-list.md`, `rounds/round-01/qa/bug-list.md`.
- Dữ liệu: chỉ DS-E (tài khoản `qa.*`, khách giả). Không bí mật, không dữ liệu khách thật.
- Bản production đang chạy: v1.0.4 = `6414be25` (Release 06/11 14:10).
- 16/11 (QA, v1.0.5 + FB-INV-010 Đợt 1, `rounds/round-05/qa/v1.0.5-fb010-staging.md`): lượt staging **chưa chạy** – job `deploy staging` của CI `43805583212` (`32c9bd2d`) chờ INV duyệt (ESC-052). **0 lỗi mới.** BUG-R5-003, BUG-R5-004 (P1) có bản sửa trên `main` (`e0bdb3b8`, `f2e6733d`), vẫn Open tới khi QA kiểm lại trên staging.
- 16/11 lượt 2 (QA, Desk staging `sha-32c9bd2def9a`, `v1.0.5-fb010-staging.md` mục L2):
  - Phần Desk **ĐẠT**, không có P0/P1.
  - **Đóng** BUG-R5-001, BUG-R5-003, BUG-R5-004.
  - BUG-R5-006: máy chủ đạt, chờ kiểm câu Desk.
  - **Mới:** BUG-R5-007 (P2).
  - BUG-R5-005: chưa chạy (web khách).
  - BUG-R4-017 (P3, font `data:` bị CSP chặn) vẫn có trên v1.0.5. Bản sửa ở PR #167, chưa gộp.
- 18/11 (QA, FB-INV-012 phiếu tháng dài hạn trên Desk staging `f871ab1e`, `rounds/round-05/qa/fb-inv-012-staging.md`):
  - 43 ca: 33 đạt, 6 trượt, 4 chưa chạy (cần đồng hồ giả; staging chạy giờ thật).
  - **Mới:** BUG-R5-008, BUG-R5-009 (P2); BUG-R5-010, BUG-R5-011, BUG-R5-012, BUG-R5-013 (P3). Không có P0/P1.
- 18/11 lượt 2 (QA, Desk staging sau CI `44278151592`, `main` @ `5e98ec5a` = BE #194 + FE #195, `fb-inv-012-staging.md` mục L2):
  - **Đóng** BUG-R5-008…013 (QA tự kiểm lại trên staging, có bằng chứng ở từng lỗi).
  - Hồi quy 18 ca: 17 đạt, 0 trượt, 1 chưa chạy. Không có lỗi mới.
- 19/11 (QA, go-live fix v1.0.7 – contract §12, Desk staging sau CI `44324784155`, `main` @ `93f48941` = BE #197 + FE #196, `fb-inv-012-staging.md` mục L3):
  - 34 ca: 25 đạt, 0 trượt, 9 chưa chạy (7 ca hoãn vì 12.4/12.5 chưa lên; Q7 không có căn sạch; Q25 cần quyền DB – CI phủ).
  - Q16 (phiếu cuối không thu tháng 11 hai lần) đạt.
  - **Mới:** BUG-R5-014, BUG-R5-015, BUG-R5-016 (P3). Không có P0/P1/P2.
- 19/11 L4 (QA, Desk staging sau CI `44488395821`, `main` @ `4d47af0d` = BE #199 + FE #198, `fb-inv-012-staging.md` mục L4):
  - **Đóng** BUG-R5-014, 015, 016. 11 ca: 10 đạt, 0 trượt, 1 chưa kết luận (Q13 đường B9). Không có lỗi mới.
  - Đã trả phòng 6 lượt `in_house` cũ trên staging; Q7 đạt.
- 19/11 L5 (QA, giá dọn thêm dài hạn theo căn – contract §12.4, Desk staging sau CI `44544747375`, `main` @ `8b570d41` = BE #200 + FE #201, `fb-inv-012-staging.md` mục L5):
  - 12 ca: 11 đạt, 1 trượt. Q19–Q21 và Q16 smoke đều đạt.
  - **Mới:** BUG-R5-017 (P2). Không có P0/P1.
- 20/11 L6 (QA, Desk staging `main` @ `b250cd37` = BE #203 + FE #202, `fb-inv-012-staging.md` mục L6):
  - **Đóng** BUG-R5-017. 13 ca: 13 đạt, 0 trượt. Không có lỗi mới.
  - Bảng giá dọn dài hạn trên staging đã đủ 10 căn (150.000 / 200.000).
- 08/12 K1 (QA, Desk click-through sau PR #208 react-router 7, staging `main` @ `2a0aab41`, Slow 4G, `fb-inv-014-staging.md` mục K1):
  - 6/6 bước ARC §4 đạt; 34 ca con: 30 đạt, 1 trượt, 3 không chạy được (đổi mật khẩu / bật 2FA bắt buộc / chọn cơ sở – không có tài khoản ở trạng thái đó).
  - **Mới:** BUG-R5-018 (P3, lịch sử trùng khi bấm lại menu lúc trang lazy đang tải), BUG-R5-019 (P3, test API chập chờn). Không có P0/P1/P2.
  - FB-INV-014 landing S1–S9: chưa chạy, chờ ORC chạy lệnh máy chủ và đặt mật khẩu xem trước staging (K2).

## 1. Tổng hợp

| Mức | Số lỗi | Open | Fixed (chờ QA) | Closed |
|---|---|---|---|---|
| P0 | 0 | 0 | 0 | 0 |
| P1 | 2 | 0 | 0 | 2 (BUG-R5-003, BUG-R5-004) |
| P2 | 8 | 2 (BUG-R5-002, BUG-R5-007) | 2 (BUG-R5-006, BUG-R5-020 – chờ SEC + deploy) | 4 (BUG-R5-001, BUG-R5-008, BUG-R5-009, BUG-R5-017) |
| P3 | 10 | 2 (BUG-R5-018, BUG-R5-019) | 1 (BUG-R5-005) | 7 (BUG-R5-010…016) |
| **Tổng** | **20** | **4** | **3** | **13** |

## 2. Bảng lỗi

| ID | Mức | Mô tả ngắn | Vai | Trạng thái |
|---|---|---|---|---|
| BUG-R5-001 | P2 | Tham số `weekend_nights`: bộ kiểm khi lưu chỉ nhận số 1–7, còn giá trị đang chạy và bộ tính giá dùng `["FRI","SAT"]`. Lưu lại đúng giá trị đang có thì 422; lưu dạng số thì bộ tính giá không còn nhận ra đêm cuối tuần | BE (+ ARC chốt dạng, sửa erd) | Đóng 16/11 (staging v1.0.5) |
| BUG-R5-002 | P2 | Tiền cọc về cho giữ chỗ đã tự hủy (`hold_expired`): Desk không ghi được khoản thu, không tạo được yêu cầu hoàn, không có mục "Cần chú ý" `deposit_after_cancel` (US-085 AC4). Tiền nằm ngoài Desk | BE (+ FE nút, ARC chốt khôi phục hay đơn mới, SEC xem quyền) | Mới |
| BUG-R5-003 | P1 | Tham số `min_stay`: bộ kiểm khi lưu cho qua `2` hay `{"nights":2}`, bộ tính giá lại cần danh sách luật. Lưu một giá trị như vậy thì mọi báo giá và đơn trực tiếp mới bị 500 tới hết ngày nghiệp vụ, không sửa lại được trong ngày | BE (+ ARC ghi `setParameter`) | Đóng 16/11 (staging v1.0.5; câu Desk → BUG-R5-007) |
| BUG-R5-004 | P1 | Tham số `damage_catalog` (bảng giá hư hỏng, BR-512): bộ kiểm khi lưu nhận mọi giá trị JSON. Lưu một bảng có phần tử `null` thì mở folio, in bill, danh mục phí và ghi dòng dịch vụ đều 500, với mọi đơn, tới hết ngày nghiệp vụ, không sửa lại được trong ngày | BE (V5-25, BE-C, PR xếp chồng trên PR #96) | Đóng 16/11 (staging v1.0.5; câu Desk → BUG-R5-007) |
| BUG-R5-005 | P3 | Web khách, tab Yêu cầu: khách gõ một chuỗi giống số thẻ vào lời nhắn. Máy chủ chặn đúng (422, mã cấp trên `CARD_NUMBER_DETECTED`), nhưng trang hiện câu "Hệ thống đang gặp sự cố…" thay cho câu "Vui lòng không ghi số thẻ thanh toán." | FE (FE-B, đã sửa ở PR #107) | Đã sửa, chờ xác nhận trên staging v1.0.5 |
| BUG-R5-006 | P2 | `executeRefund` (chi hoàn chuyển khoản): luật số thẻ V-09 thử Luhn trên mọi cửa sổ 13–19 chữ số, nên chặn nhầm (422 `CARD_NUMBER_DETECTED`) mã chuyển khoản có phần số dài từ 13 chữ số. Ô này bắt buộc, nên MGR/OWN không ghi được lệnh chi. Mã toàn số 16 chữ số bị chặn khoảng 65 % | BE `r5-v09-reference` + FE `r5-fe-bankref` (SEC đã chọn luật, UXD đã có câu) | Đã sửa, chờ QA (máy chủ đạt 16/11; còn câu Desk) |
| BUG-R5-007 | P2 | Desk, màn Tham số: lưu `min_stay` hay `damage_catalog` sai dạng thì máy chủ trả 422 đúng, nhưng Desk hiện nguyên chữ "Giá trị phải từ {min} đến {max}." (không có số, không nói dạng đúng). Release notes v1.0.5 đang hứa "nói rõ dạng đúng" | FE (V5-21, PR #166) + PO (release notes) | Mới |
| BUG-R5-008 | P2 | FB-INV-012: lễ tân (FD) nhập chỉ số với **ngày đọc lùi về trong cửa sổ** (ví dụ nhập ngày 18/11, ngày đọc 05/11) thì server lưu như đọc đúng hạn (`late=false`), không cần lễ tân trưởng, không lý do. Luật "đọc trễ: FDL+ có lý do" (hợp đồng 11.2) bị lách | BE (+ ARC chốt cửa sổ tính theo ngày nhập hay ngày đọc; FE hộp nhập) | Đóng 18/11 (staging `5e98ec5a`, BE #194) |
| BUG-R5-009 | P2 | FB-INV-012, Desk "Chốt công tơ" (S12): giữa tháng, "Tháng chốt" mặc định là tháng trước, nên màn báo "Không có căn dài hạn nào đang ở" và không có nút "Nhập chỉ số nhận phòng". Lễ tân nhận khách dài hạn giữa tháng dễ bỏ lỡ chỉ số nhận phòng (cửa sổ chỉ ngày đến + 1) | FE (+ UXD câu trống) | Đóng 18/11 (staging `5e98ec5a`, FE #195) |
| BUG-R5-010 | P3 | FB-INV-012: phản hồi phiếu tháng không có `totals.unreconciledVnd` dù có khoản VietQR `pending` (OpenAPI 0.3.14-draft và BE-190-08 có trường này) | BE | Đóng 18/11 (staging `5e98ec5a`, BE #194) |
| BUG-R5-011 | P3 | FB-INV-012, trang in phiếu tháng: xem trước khổ A5 trên màn hình, bảng dòng lấn ra ngoài lề nội dung tờ khoảng 40 px. Bản in PDF đúng | FE | Đóng 18/11 (staging `5e98ec5a`, FE #195) |
| BUG-R5-012 | P3 | FB-INV-012, Desk màn Tham số (S24): 3 khóa phiếu tháng hiện giá trị dạng JSON thô, nằm trong nhóm "FOC, hoa hồng, phí kênh" | FE + UXD | Đóng 18/11 (staging `5e98ec5a`, FE #195) |
| BUG-R5-013 | P3 | FB-INV-012: phiếu tháng nhận phòng (khách đến giữa tháng M) in kỳ "Điện nước, dịch vụ" là cả tháng M−1, tháng khách chưa ở | BE (kỳ) / FE (in) – DOM/UXD chốt cách hiện | Đóng 18/11 (staging `5e98ec5a`, BE #194 + FE #195) |
| BUG-R5-014 | P3 | Go-live fix: nhận phòng bù dời ngày đến sớm hơn mà căn bận thì 409 `ROOM_UNAVAILABLE`, nhưng `conflicts` liệt kê cả các đêm của chính đơn (kèm tên khách của đơn), nên người dùng thấy "căn bận" bởi chính khách đang nhận phòng | BE | Đóng 19/11 (staging `4d47af0d`, BE #199 + FE #198) |
| BUG-R5-015 | P3 | Go-live fix: phiếu tháng nhận phòng của đơn nhận phòng bù đã có khoản thu bị đảo vẫn báo `settle_outside_desk` cho MGR (Desk hiện nút "Khách đã trả ngoài app"), nhưng server trả 403 "owner only" (SEC-BE-197-02) | BE (`availableActions` theo cùng điều kiện phạm vi MGR) | Đóng 19/11 (staging `4d47af0d`, BE #199 + FE #198) |
| BUG-R5-016 | P3 | Go-live fix: hotline in trên chân phiếu tháng (chứng từ gửi khách) và ở "Xem trước chân phiếu" là dạng đã chuẩn hóa, liền một dãy (`+84900000222`), khó đọc | FE (định dạng khi hiển thị) + UXD (chốt dạng) | Đóng 19/11 (staging `4d47af0d`, BE #199 + FE #198) |
| BUG-R5-017 | P2 | §12.4: trong một ngày OWN chỉ lưu được bảng `long_stay_cleaning_fee_by_room` một lần. Lần lưu thứ hai (thêm căn, sửa giá gõ nhầm) bị 422 "value already effective", Desk chỉ báo "Giá trị này chưa hợp lệ – kiểm tra lại." ở ô "Hiệu lực từ". Go-live guide 7.1 lại hướng dẫn "nhập từng căn, hiệu lực từ hôm nay" | PO/OPS (sửa guide 7.1) + FE (câu báo lỗi, UXD câu) + ARC (chốt có cho sửa trong ngày với bảng này không) | Đóng 20/11 (staging `b250cd37`, BE #203 + FE #202) |
| BUG-R5-018 | P3 | Desk (react-router 7): trên mạng chậm, bấm lại cùng một mục menu khi trang lazy chưa tải xong thì mỗi lần bấm thêm một mục lịch sử trùng; phải Back nhiều lần mới rời trang. Phím `R` ở Sơ đồ phòng cũng thêm mục trùng (có từ trước) | FE (+ ARC, cùng FB-R5-ARC-BE-01) | Mới |
| BUG-R5-019 | P3 | CI: test API `registration-flow.test.ts` "BUG-R2-036 / BR-609-01 …confirmed + 24 h on ANY tick" chập chờn – trượt 1 lần (`t01Images` = 0, chờ ≥ 1) ở CI `47971002278` lượt 1, lượt 2 đạt | BE (test) | Mới |
| BUG-R5-020 | P2 | FB-INV-014: tệp `events` của landing production ghi cả lượt chuyển hướng HTTP→HTTPS tự động (`GET /` 308); script cộng ngày thoát 1 (`bad_line`) và cảnh báo mỗi đêm. Không lộ dữ liệu | OPS (+ SEC review) | Fixed – chờ SEC + deploy (PR nhánh `r5-bug-020-events-redirect`) |

## 3. Chi tiết

### BUG-R5-001 – `weekend_nights`: bộ kiểm khi lưu và bộ tính giá dùng hai dạng khác nhau

- **Mức:** P2. Trạng thái: **Đóng 16/11** (QA kiểm lại trên staging v1.0.5, xem Ghi chú test lại).
  - Hiện chưa sai tiền. `weekend_uplift_pct` = 0 từ ngày chuyển S (INV quyết ESC-045 câu 1 = A, decision-log 01/11; BR mục 13 v0.5.1). Tham số này chỉ dùng cho mức tăng cuối tuần (`calendarRate`). Luật ở tối thiểu 2 đêm dùng `min_stay.arrivalWeekdays`, không đọc `weekend_nights`.
  - Vì vậy hiện tại lỗi là: OWN/MGR không lưu lại được tham số. Cách vòng: không sửa tham số này.
  - **Nâng P0** nếu có hai điều cùng lúc: `weekend_uplift_pct` > 0, và `weekend_nights` đã bị lưu dạng số. Khi đó đêm Thứ Sáu, Thứ Bảy không được cộng mức tăng: báo giá, đơn và giá ước tính web đều thấp hơn quy định, không có cảnh báo. Câu lỗi của Desk ở bước 2 dẫn người dùng tới đúng dạng số đó.
- **Vai chịu trách nhiệm:** BE (`parameter-rules.ts`). ARC chốt một dạng và sửa `erd.md` 9.1a nếu cần. DOM/BA đối chiếu từ điển tham số.
- **Môi trường:**
  - mã `main` @ `3717c257`, giống `6414be25` (production v1.0.4) ở các dòng nêu dưới;
  - có từ R2 Sprint 1 (`c312b797`, 16/10), nên có trong mọi bản v1.0.0–v1.0.4.
  - QA chạy cục bộ bằng `tsx` trên mã repo, không stack, không DB. Không ghi tham số trên staging hay production.
- **Liên quan:**
  - BR-103;
  - `erd.md` dòng 1281 (`weekend_nights`: int[] ISO weekday) và 1429 (tập con {1…7});
  - `product/docs/tham-so-quy-tac.json` mục `weekend_nights` (dạng "FRI = thứ Sáu…", ví dụ và khuyến nghị `["FRI","SAT"]`);
  - operationId `setParameter`; Desk `ParamDialog.tsx`;
  - nguồn phát hiện: UXD R5 `rounds/round-05/outputs/UXD/report.md` mục 4 R5; ORC đã kiểm mã.
- **Chỗ lệch trong mã:**
  - Bộ kiểm khi lưu, `product/services/api/src/modules/platform/internal/parameter-rules.ts` 180–187: `case 'weekend_nights'` đòi mảng số nguyên 1–7, không rỗng, không trùng. Sai thì `outOfRange({ allowed: [1, 2, 3, 4, 5, 6, 7] })` → 422 `PARAM_OUT_OF_RANGE`.
  - Giá trị đang chạy:
    - `product/services/api/src/admin/production-defaults.ts` dòng 200: `value: ['FRI', 'SAT']`, giá trị đầu của production;
    - `product/tests/fixtures/seed/ds-e.json` dòng 282: `["FRI", "SAT"]`.
  - Bộ tính giá:
    - `reservations/public/pricing.service.ts` 165 và `sales/internal/quote-pricing.ts` 305 đọc `g<Weekday[]>('weekend_nights')`;
    - `reservations/public/pricing.ts` 91 so `rules.weekendNights.includes(weekdayOf(date))`, với `weekdayOf` trả `'MON'…'SUN'`.
  - Test hiện có giữ cả hai dạng, nên không ca nào bắt được chỗ lệch:
    - `test/be-b-units.test.ts` 192–198 khẳng định bộ kiểm nhận `[5, 6]`;
    - `test/reservations-pricing.test.ts` 108 và `test/lp-v2-be-units.test.ts` 58 tính giá bằng giá trị seed dạng chữ.
  - Desk `ParamDialog.tsx` 75–89: tham số dạng mảng mở ô JSON, điền sẵn `JSON.stringify(param.value)` = `["FRI","SAT"]`. `app/problem.ts` 39 đưa `allowed` vào câu `error.PARAM_OUT_OF_RANGE`: "Giá trị này nằm ngoài khoảng cho phép. Chọn một trong: {allowed}."
- **Tiền điều kiện / dữ liệu:** DS-E (`weekend_nights` = `["FRI","SAT"]`). Tài khoản `qa.owner` hoặc `qa.mgr`; `edit_roles` của tham số = `{owner,manager}` (migration `0002`).
- **Các bước tái hiện** (stack local DS-E; QA chưa chạy trên stack, xem "Bằng chứng"):
  1. `qa.owner` mở Desk, màn Tham số, chọn `weekend_nights`, bấm Sửa. Ô JSON điền sẵn `["FRI","SAT"]`. Giữ nguyên giá trị, Hiệu lực từ = hôm nay, bấm Lưu.
  2. Kết quả: `setParameter` trả 422 `PARAM_OUT_OF_RANGE`, `allowed` = 1…7. Desk hiện "Giá trị này nằm ngoài khoảng cho phép. Chọn một trong: 1, 2, 3, 4, 5, 6, 7."
  3. Theo câu đó, nhập `[5,6]` (Thứ Sáu, Thứ Bảy theo ISO) rồi Lưu: 200, giá trị mới có hiệu lực.
  4. Chỉ làm trên stack local: đặt `weekend_uplift_pct` = 15. Báo giá một căn cho đêm Thứ Sáu 13/11/2026 (kênh Trực tiếp). Kết quả: giá đêm Thứ Sáu bằng giá ngày thường, không cộng 15 %.
- **Kết quả thực tế:** không lưu lại được giá trị đang chạy. Dạng mà bộ kiểm nhận (số) thì bộ tính giá không hiểu, và không có cảnh báo.
- **Kết quả mong đợi:**
  - Một dạng duy nhất cho `weekend_nights` ở mọi chỗ: bộ kiểm khi lưu, giá trị đầu của production, seed, bộ tính giá, `erd.md` 9.1a, từ điển tham số. Đề xuất dạng chữ `MON…SUN`, vì giá trị trên production, seed, bộ tính giá và từ điển đều đang dùng dạng này. ARC chốt.
  - Lưu lại đúng giá trị đang có (`["FRI","SAT"]`) thì được nhận.
  - Giá trị không phải tập con không rỗng, không trùng của `MON…SUN` thì 422, `allowed` liệt kê đúng 7 mã chữ.
  - Nếu ARC chọn dạng số: bộ tính giá phải đọc được dạng số, và cần một migration đổi giá trị đang lưu. Không được để hai dạng cùng tồn tại.
- **Ca hồi quy đề xuất** (BE viết, QA duyệt):
  - (a) unit `checkStructuredParameter('weekend_nights', ['FRI','SAT'])` → nhận; `[]`, `['FRI','FRI']`, `['FRX']` → 422;
  - (b) bỏ hoặc sửa ca `[5, 6]` ở `be-b-units.test.ts` 194 theo dạng ARC chốt;
  - (c) integration: `setParameter` lưu lại giá trị seed → 200, rồi `calculateQuote` cho đêm Thứ Sáu với `weekend_uplift_pct` = 15 trên DB thử → có mức tăng;
  - (d) nếu giữ dạng số: dạng số → bộ tính giá vẫn cộng mức tăng.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ lệch trong mã", cùng ở `3717c257` và `6414be25`.
  - Chạy cục bộ 06/11 (QA): một script `tsx` trong scratchpad, ngoài repo, gọi thẳng hai hàm của repo `checkStructuredParameter` và `calendarRate`, dữ liệu giả, không DB. Kết quả:
    - `["FRI","SAT"]` → `rejected 422 PARAM_OUT_OF_RANGE`;
    - `[5,6]` → `accepted`;
    - mức tăng 15 % với `["FRI","SAT"]`: 13/11 (FRI) và 14/11 (SAT) = `weekend`, 16/11 (MON) = `none`;
    - mức tăng 15 % với `[5,6]`: cả ba đêm = `none`.
  - Bước 1–3 trên Desk suy ra từ mã `ParamDialog.tsx` và `problem.ts`. QA chưa chạy trên stack có Desk.
- **Việc cho ORC (chỉ đọc, không chặn):** kiểm giá trị đang hiệu lực trên production còn dạng chữ. Cách đơn giản: INV hoặc MGR mở màn Tham số trên Desk, xem `weekend_nights` (chỉ xem, không bấm Lưu). Nếu ra dạng số thì báo QA: lỗi chuyển sang tình huống nâng P0 ở trên khi `weekend_uplift_pct` > 0.
- **Ghi chú 06/11 (khi ghi BUG-R5-003):** giá trị lưu với Hiệu lực từ = hôm nay thì **không sửa lại và không hủy được trong ngày**. Ghi đè trả 422, Hủy lịch trả 409; QA đã chạy cục bộ, xem BUG-R5-003. Nếu lỡ lưu dạng số, sớm nhất phải sang ngày nghiệp vụ sau mới sửa được.
- **Ghi chú test lại:** 16/11, QA, staging `sha-32c9bd2def9a` (CI `43805583212`), 16/11 13:35–13:58, `rounds/round-05/qa/v1.0.5-fb010-staging.md` mục L2.3. `qa.mgr`, Hiệu lực từ 01/03/2027, không đụng hôm nay. Kết quả:
  - `["FRI","SAT"]` (đúng giá trị đang chạy) → 200, Hủy lịch → 204;
  - `5` → 422 `PARAM_OUT_OF_RANGE`;
  - `["FRI","XYZ"]` → 422 `value[1] NOT_IN_LIST`, `allowed` = MON…SUN;
  - `[]` → 422 `REQUIRED`.
  Đạt, **đóng**. Lịch sử tham số vẫn 1 dòng seed.

### BUG-R5-002 – Tiền cọc về cho giữ chỗ đã tự hủy: Desk không ghi được khoản thu, không tạo được yêu cầu hoàn

- **Mức:** P2. Trạng thái: **Mới**.
  - Lỗi về tiền nên mặc định P0 (test-strategy mục 8). QA hạ xuống P2 vì cả ba điều sau đều đúng:
    - không sai số tiền: không ai bị tính thừa hay thiếu;
    - tiền không mất: tiền nằm trong tài khoản OTTIMO và có dòng trên sao kê;
    - có cách vòng DOM đã chốt (dưới đây); ca hiếm ở cơ sở 10 căn.
  - Hậu quả thật, theo DOM `rules-v1.0.5.md` 11.3:
    - tiền thật của khách nằm ngoài Desk, được hoàn ngoài Desk, không qua duyệt BR-522;
    - đối soát BR-527 có dòng sao kê không khớp đơn nào;
    - nếu đặt lại, giờ tiền về trên đơn mới bị ghi sai.
  - **Nâng P1** khi có một trong hai điều sau:
    - sổ giao ca ghi từ 2 ca "tiền về sau tự hủy" trong một tuần;
    - Desk có báo tiền về tự động, khi đó tiền vào đơn đã hủy sẽ thường hơn.
  - **Giữ P2 sau review SEC** (06/11 khuya, `rounds/round-05/reviews/SEC-on-bug-r5-002.md`, thẻ FB-R5-SEC-QA-B002-06). SEC xếp **phần bảo mật** mức Trung bình (mục 0): không hotfix, không ESC. Phần chặn ở máy chủ thành việc riêng, **V5-48, bắt buộc ở v1.0.5**. Mức P2 ở đây là của phần nghiệp vụ (tiền nằm ngoài Desk).
- **Vai chịu trách nhiệm** (plan R5: V5-48, V5-5B):
  - **V5-48** (bắt buộc v1.0.5, không migration): luật máy chủ cho khoản thu trên đơn đã đóng. Làm BE-B, ARC chốt mã lỗi. FE-A sửa câu ở hộp Xác nhận cọc; UXD viết chữ theo brand guideline OTTIMO;
  - **V5-5B-1** (nên có, theo đường cắt quyết định 20):
    - BE: tự tạo yêu cầu hoàn và `deposit_after_cancel`;
    - FE-A: nút và hộp ghi trên Desk;
    - UXD: chữ hộp ghi;
    - ARC: bổ sung hợp đồng.
  - **V5-5B-2** (đích v1.0.6): khôi phục đơn. ARC chốt máy trạng thái, migration và tồn phòng khi chạy song song. SEC đã chốt ai được khôi phục (mục 4: FD+, chỉ khi đủ điều kiện DOM).
- **Môi trường:**
  - mã `main` @ `e9e826e2`. Phần mã sản phẩm (`product/services/api/src`, `product/apps/admin-web/src`) không đổi so với `6414be25` (production v1.0.4): `git diff` rỗng.
  - QA chạy cục bộ 06/11:
    - một tệp integration tạm, đã xóa, không commit;
    - PostgreSQL 17 dùng một lần trong Docker trên máy, tài khoản thử của CI;
    - đồng hồ giả, dữ liệu giả của fixture `s438-r8`;
    - không gọi staging hay production.
  - Workspace thiếu gói `nodemailer`, nên lần chạy dùng một stub chỉ cho gói này. Các đường thử ở đây không gửi email.
- **Liên quan:**
  - US-085 AC4: `product/docs/specs/EP02-reservations.md` dòng 436, "tiền về sau khi đã hủy → 'Cần chú ý' `deposit_after_cancel` cho FD/SAL";
  - BR-303, BR-308, BR-522 (ghi chú 18/10: đơn hủy không nhận dòng tay), BR-527;
  - operationId `confirmDeposit`, `createDepositNotice`, `recordPayment`, `createRefundRequest`, `confirmPaymentReceived`, `createVietQr`;
  - nguồn: DOM `rounds/round-05/outputs/DOM/rules-v1.0.5.md` mục 11 (11.3); SEC `rounds/round-05/reviews/SEC-on-ba-dk4-dk5.md` mục 3a lượt 3; ORC giao 06/11;
  - luật đích: DOM `rules-v1.0.5.md` 11.2–11.4, bản chốt `e9e0e2e4`; SEC `rounds/round-05/reviews/SEC-on-bug-r5-002.md` mục 1.2, 3.1, 3.2, 4; `rounds/round-05/plan.md` V5-48, V5-5B, quyết định 20, 22.
- **Chỗ trong mã:**
  - `product/services/api/src/modules/payments/internal/deposits.service.ts`:
    - 138–139 (`confirm`) và 425–426 (`notice`): đơn khác `hold` → 409 `INVALID_TRANSITION`;
    - 157–165: Giờ nhận tiền phải ≥ lúc tạo giữ chỗ (`holdCreatedAt`) → đơn mới không nhận giờ tiền về thật.
  - J1 `reservations.service.ts` `expireOne` 4670–4782: tiền đã ghi = 0 → `cancelled`, `cancel_reason_code = 'hold_expired'`. Folio vẫn `open`, không có dòng nào.
  - `allowed-actions.ts`: đơn `cancelled` không có hành động nào. Riêng `no_show` có B12 khôi phục; chưa có chuyển `cancelled → hold`.
  - Desk chỉ gọi `recordPayment` ở hai chỗ:
    - `PaymentPanel.tsx`, chỉ dùng ở màn trả phòng;
    - `DebtCollectDialog.tsx`, chỉ thu nợ sau trả phòng.
    - Đơn đã hủy không có nút ghi thu.
  - "Cần chú ý" `deposit_after_cancel`:
    - đã khai báo ở `events.service.ts` 110 và 159, ở hợp đồng, và ở chữ Desk `today.money_after_cancel` ("Tiền về cho đơn đã hủy {code}");
    - **không có chỗ nào trong mã tạo mục này**.
  - `folio-lines.service.ts` 213–216: đơn `cancelled`/`no_show` không nhận dòng tay (đúng BR-522 ghi chú 18/10).
  - Hai đường VietQR, theo SEC mục 1.2, trong `payments.service.ts`:
    - J1 (`expireOne`) không đụng bảng `payment`. QR `pending` của giữ chỗ còn chờ tới 06:00 hôm sau (1065–1073);
    - `confirmReceived`: chặn sale của FB-R4-SEC-BE-HOLDS-01 (`assertHoldOpenForSales`, 238–247) chỉ xét đơn đang `hold`. Đơn đã đóng không bị chặn theo trạng thái;
    - `createVietQr`: chỉ chặn theo trạng thái với mục đích `check_in`, `check_out`. Có `overBalanceReason` của FD+ là tạo được QR cho đơn đã đóng.
    - Desk: hộp **Xác nhận cọc** gọi `confirmPaymentReceived` trước rồi mới tới `confirmDeposit` (`ReservationDialogs.tsx` 608–655). Mở hộp trước khi J1 chạy, bấm sau khi J1 hủy thì tiền vẫn được ghi, dù không có nút nào cho đơn đã hủy.
- **Tiền điều kiện / dữ liệu:** stack local, DS-E hoặc fixture.
  - Đồng hồ giả bắt đầu 01/11/2026 10:00.
  - Giữ chỗ Trực tiếp: căn 101 do `qa.fd` tạo, căn 102 do `qa.sale` tạo; đến 04/11, đi 06/11; giữ 24 giờ (hạn 02/11 10:00).
  - Tiền cọc phải có = 400.000 đ (số thử của fixture).
- **Các bước tái hiện:**
  1. **Ca 1, tiền về trước hạn.** Khách chuyển lúc 02/11 09:50, chưa ai bấm. Lúc 10:00:30 (quá hạn, J1 chưa chạy), Desk của lễ tân chỉ có **Hủy giữ chỗ** (`allowedActions` = `["cancel"]`).
  2. 10:01 J1 chạy: cả hai giữ chỗ thành `cancelled/hold_expired` (`expired: 2`).
  3. Lễ tân, rồi quản lý, gọi **Xác nhận đã nhận cọc** cho căn 101, Giờ nhận tiền 09:50: cả hai 409 `INVALID_TRANSITION`. Trên Desk, đơn đã hủy không có nút nào với FD, FDL, MGR, OWN.
  4. **Ca 2, khách chuyển theo mã QR cũ sau khi đơn đã hủy.** 20:00, sale báo "khách đã chuyển" cho căn 102 (`createDepositNotice`): 409 `INVALID_TRANSITION`.
  5. Xem "Cần chú ý" của FD và MGR: không có mục nào. Không có yêu cầu hoàn nào được tạo.
  6. Đặt lại theo cách vòng: 20:05 tạo giữ chỗ mới căn 101, xác nhận cọc với Giờ nhận tiền 09:50 (giờ tiền về thật): 422 `DATE_INVALID` ở `payment.receivedAt`.
- **Kết quả thực tế:** tiền khách đã chuyển không ghi được vào đơn nào trên Desk, và không có yêu cầu hoàn. Desk cũng không báo cho ai là tiền đã về.
- **Phát hiện thêm khi chạy (API, không có nút Desk):**
  - Gọi thẳng API `recordPayment` lên folio của đơn đã hủy:
    - sale → 422 `AMOUNT_EXCEEDS_BALANCE`;
    - lễ tân không ghi chú → 422 `REASON_REQUIRED`;
    - lễ tân có ghi chú → **201**: phiếu thu `succeeded`, folio vẫn `open`.
  - Sau đó gọi `createRefundRequest` → **201**, yêu cầu hoàn `pending`.
  - Vậy máy chủ đã có đường ghi tiền và đề nghị hoàn, chỉ thiếu nút trên Desk. Đường này còn thiếu các luật DOM 11.4 mục 2–5 đòi:
    - chỉ nhận chuyển khoản, VietQR. Theo mã, hiện đường này nhận cả tiền mặt, POS; QA chỉ chạy chuyển khoản;
    - ảnh chứng từ bắt buộc;
    - tự tạo yêu cầu hoàn 100 %;
    - mục "Cần chú ý".
  - DOM đã quyết dùng lại `recordPayment`, không làm đường riêng (11.4).
- **Hai đường nữa, SEC tìm khi đọc mã** (SEC mục 1.2). QA chạy lại cục bộ 06/11 khuya, cùng cách như lần trên, và cả hai đều đúng như SEC đọc:
  - Dựng ca: tài khoản nhận thử có hiệu lực 02/11. Hai giữ chỗ hạn 02/11 10:00, một do sale tạo, một do lễ tân tạo. 02/11 08:00 mỗi người tạo một QR cọc → 201, 201.
  - 10:01 J1 hủy cả hai. Hai QR vẫn `pending`, hết hạn 03/11 06:00.
  - **`confirmPaymentReceived`** lúc 10:30, Giờ nhận tiền 09:50:
    - **sale với đơn đã tự hủy của mình → 200**: khoản thu `succeeded`, `reconciliation = pending`, không ảnh;
    - lễ tân → 200, cũng không ảnh;
    - CTV → 403.
  - **`createVietQr`** trên đơn đã hủy:
    - lễ tân không lý do → 422 `AMOUNT_EXCEEDS_BALANCE`;
    - **lễ tân có `overBalanceReason` → 201**: QR mới `pending` cho đơn đã hủy. Khách trả theo QR này thì có tiền về cho đơn đã hủy, đúng ca của lỗi này;
    - sale không lý do → 422; sale có lý do → 403.
  - "Cần chú ý" của lễ tân vẫn trống sau các bước trên.
- **Kết quả mong đợi** (sửa 06/11 khuya theo DOM 11.4 bản chốt `e9e0e2e4` và SEC mục 3.1, 4; bản trước chỉ nói lý do `hold_expired`):
  - **V5-48, máy chủ, bắt buộc v1.0.5.** Áp trên đơn đã đóng (`cancelled` mọi lý do, `no_show`), mọi vai kể cả OWN, đọc trạng thái dưới khóa đơn:
    - `recordPayment`: chỉ `bank_transfer`, `vietqr`; tiền mặt, `card_pos`, `ota_collect` → 422. Thiếu ảnh `deposit_receipt` của đúng đơn → 422;
    - khoản thu ghi được luôn `pending`. Nhật ký `payment.recorded` có `reservationStatus` và `afterClosure: true`;
    - sale, CTV vẫn bị chặn;
    - `confirmPaymentReceived` với QR còn chờ của đơn đã đóng → 409, mọi vai;
    - `createVietQr` trên đơn đã đóng → 409, mọi mục đích, kể cả có `overBalanceReason`;
    - lỗi thì không ghi gì: không dòng `payment`, không nhật ký, version folio không đổi, ảnh không bị gắn;
    - hộp Xác nhận cọc gặp 409 này thì hiện câu "đơn đã hủy", không hiện lỗi chung.
  - **V5-5B-1, ghi tiền và hoàn** (DOM 11.4 mục 1–5):
    - FD+ ghi khoản thu như trên cho **mọi đơn đã đóng, mọi lý do hủy**;
    - cùng giao dịch tự tạo yêu cầu hoàn 100 % số vừa ghi, không phí (BR-308), đứng tên người ghi. Người ghi không duyệt, không chi; MGR/OWN duyệt; chỉ chi sau khi khoản thu đã đối soát (BR-522);
    - một khoản tiền chỉ ghi một lần. Desk báo rõ: khách muốn đặt lại thì không ghi ở đơn cũ;
    - Desk có nút cho FD+ trên khung đơn `cancelled`, `no_show`; không có nút cho sale, CTV;
    - "Cần chú ý" `deposit_after_cancel` (US-085 AC4, EP01 dòng 109): sinh khi sale, CTV báo "khách đã chuyển" trên đơn đã đóng, **thay cho 409**. Người thấy: FD, FDL, MGR, OWN. Mục tự đóng khi đơn có khoản thu ghi sau lúc báo, hoặc khi FD+ bấm "Không thấy tiền" kèm ghi chú;
    - tiêu chí SEC S2–S8 (SEC mục 3.2).
  - **V5-5B-2, khôi phục** (DOM 11.4 mục 6–10, SEC mục 4):
    - lựa chọn "Khôi phục giữ chỗ và xác nhận cọc" khi đủ ba điều: đơn bị hủy lúc còn là giữ chỗ (J1, hoặc người bấm B5); căn cũ còn trống đủ các đêm; chưa qua ngày đến;
    - kết quả: cùng mã đơn, cùng căn, cùng giá; đủ cọc → `confirmed`; thiếu cọc → giữ chỗ có cọc một phần đã quá hạn (BR-303);
    - căn đã bán hoặc đã qua ngày đến → lỗi rõ (ARC chốt mã), không 500, không ghi nửa chừng;
    - chỉ FD+, chỉ cùng lúc với một khoản thu theo V5-48. Thiếu điều kiện thì không ai khôi phục, kể cả OWN.
- **Cách làm tạm (DOM 11.2, đã chốt):**
  - Trước mỗi lần tự bấm hủy, và khi thấy một giữ chỗ đã tự hủy: lễ tân kiểm tiền về theo mã đơn (không thấy thì hỏi chủ đầu tư) rồi mới báo khách.
  - Tiền đã về, căn còn trống:
    - tạo giữ chỗ mới cùng căn, cùng ngày, cùng giá;
    - Xác nhận đã nhận cọc với Giờ nhận tiền = **bây giờ** (Desk không nhận giờ sớm hơn lúc tạo giữ chỗ mới, bước 6);
    - Ghi chú: giờ tiền về thật và mã đơn cũ;
    - sổ giao ca: mã đơn cũ → mã đơn mới.
  - Tiền đã về, căn đã bán:
    - chủ đầu tư hoàn đủ theo sao kê, chuyển khoản ngoài Desk;
    - lễ tân ghi sổ giao ca "OTM-… tiền về sau tự hủy – chờ chủ đầu tư hoàn", không hứa ngày.
  - Phòng ngừa: trước khi rời quầy, giữ chỗ chưa cọc hết hạn trước giờ mở quầy hôm sau mà khách còn muốn thì gia hạn 1 lần tới 10:00 sáng hôm sau.
- **Ghi chú cho DOM, PO (cách vòng chưa đúng với Desk):**
  - DOM 11.2 gạch 3 viết: giữ chỗ quá hạn mà J1 chưa tự hủy (job đứng) thì lễ tân "Xác nhận đã nhận cọc được" khi tiền về trước hạn.
  - Trên Desk v1.0.4 việc này **không làm được** với giữ chỗ chưa nhận đồng nào (bước 1):
    - máy chủ không đưa nút: `allowed-actions.ts` 73, quá hạn chỉ cho B4 khi đã nhận > 0 đ;
    - Desk cũng ẩn nút: `ReservationDrawer.tsx` 243, `canConfirmDeposit`.
  - Trong khi đó API vẫn nhận nếu Giờ nhận tiền trước hạn (`overdueHoldAccepts`, test `v104-holds.test.ts` "money dated before the deadline confirms").
  - Thường J1 chạy mỗi nhịp nên khoảng hở chỉ khoảng một phút. Khoảng hở chỉ dài khi worker đứng.
  - Đề xuất: DOM bỏ câu này khỏi 11.2, và BA không đưa vào sổ tay 2.4 hay Tờ 2a. Nếu DOM giữ câu, FE/BE mở nút cho FD+ trong cùng việc 11.4. QA không mở mã lỗi riêng.
  - **Đã xử lý (06/11 khuya):** DOM bỏ câu và quyết không mở nút (11.2, `e9e0e2e4`). Tờ 2a dòng "Hết hạn, chưa cọc" đã sửa (`128643f6`, theo plan V5-5B).
- **Ca hồi quy đề xuất** (BE/FE viết, QA duyệt; chi tiết theo cách ARC chốt):
  - (a) giữ chỗ chưa cọc, J1 tự hủy; lễ tân ghi chuyển khoản kèm ảnh, Giờ nhận tiền trước hạn cũ → 201, chờ đối soát, có yêu cầu hoàn 100 % `pending`. Thiếu ảnh → 422. Sale bị chặn, CTV → 403. Đơn hủy vì lý do khác `hold_expired` → **nhận** như trên. Sửa 06/11 khuya theo DOM 11.4 mục 1; bản trước ghi 409;
  - (a') giữ chỗ do lễ tân bấm hủy, lý do **Không liên lạc được**. Khách chuyển theo QR cũ; lễ tân ghi chuyển khoản kèm ảnh → 201, chờ đối soát, có yêu cầu hoàn 400.000 đ `pending` (số thử của fixture);
  - (a'') đơn đã đóng: tiền mặt → 422; POS → 422; chuyển khoản không ảnh → 422; sale bị chặn như hiện nay;
  - (b) nhánh (i) căn còn trống: khôi phục về `hold`, xác nhận cọc, đơn `confirmed`. Mã đơn giữ nguyên; giờ tiền về đúng; không sinh yêu cầu hoàn; tồn phòng không trùng (chạy song song với một giữ chỗ khác trên cùng căn);
  - (c) nhánh (i) căn đã bán: mã lỗi ARC chốt, không 500, tiền vẫn ghi và chuyển sang (ii);
  - (b') 5B-2 với giữ chỗ do người bấm hủy (B5), căn còn trống → khôi phục được như giữ chỗ tự hủy. Đơn `confirmed` rồi hủy → không có lựa chọn khôi phục;
  - (d) nhánh (ii): yêu cầu hoàn 100 % tự tạo, `pending`; người tạo không tự duyệt được; MGR/OWN duyệt;
  - (d') người ghi không tự duyệt yêu cầu hoàn; MGR duyệt được; chi trước khi đối soát → bị chặn (BR-522);
  - (e) "Cần chú ý" `deposit_after_cancel` có cho FD+ khi sale, CTV báo đã chuyển trên đơn đã đóng; tự đóng khi đơn có khoản thu ghi sau lúc báo (sau (a) hoặc (b));
  - (e') sale báo "khách đã chuyển" trên đơn tự hủy → có mục `deposit_after_cancel` cho FD+. Lễ tân ghi khoản thu → mục đóng. Ca khác: FD bấm "Không thấy tiền" → mục đóng, audit có ghi chú;
  - (f) `createDepositNotice` trên đơn đã đóng: không còn 409, mà tạo mục như (e'). ARC chốt mã trả về cho sale. Tin báo không sinh khoản thu; ảnh khách gửi kèm không dùng làm ảnh chứng từ (SEC S7);
  - (g) hồi quy: giữ chỗ còn hạn, xác nhận cọc như cũ; `v104-holds.test.ts` vẫn xanh.
- **Ca cho V5-48** (thẻ SEC FB-R5-SEC-QA-B002-06; là tiêu chí nghiệm thu V5-48 trong plan; BE viết, QA duyệt):
  - Áp trên ba loại đơn: `cancelled` lý do `hold_expired`, `cancelled` một lý do khác, và `no_show`.
  - (h1) FD, FDL, MGR, OWN gọi `recordPayment`:
    - tiền mặt, `card_pos`, `ota_collect` → 422;
    - chuyển khoản không ảnh → 422;
    - lỗi thì không có dòng `payment`, không nhật ký, version folio không đổi, ảnh không bị gắn.
  - (h2) FD+ ghi chuyển khoản hoặc VietQR có ảnh → 201, `pending`. OWN ghi cũng `pending`. Nhật ký có `afterClosure: true`.
  - (h3) sale với đơn đã tự hủy của mình:
    - `recordPayment` vẫn bị chặn;
    - `confirmPaymentReceived` với QR còn chờ → 409 (v1.0.4 trả 200, QA đã chạy);
    - CTV → 403.
  - (h4) `confirmPaymentReceived` của FD+ với QR còn chờ của đơn đã tự hủy → 409 (v1.0.4 trả 200). Hộp Xác nhận cọc hiện câu "đơn đã hủy", không hiện lỗi chung.
  - (h5) `createVietQr`, kể cả có `overBalanceReason`, trên đơn đã đóng → 409 (v1.0.4 trả 201).
  - (h6) hồi quy, không đổi:
    - thu ở bước nhận phòng, trả phòng, thu nợ sau trả phòng;
    - B4 trên giữ chỗ còn hạn và giữ chỗ quá hạn có tiền (`v104-holds.test.ts`);
    - `reversePayment` trên đơn đã đóng;
    - `createRefundRequest` và chi hoàn cho số dư có sẵn của đơn đã hủy.
  - Khi 5B-1, 5B-2 lên: thêm ca cho SEC S2–S8 và SEC mục 4.2. Gồm: người ghi không duyệt, không chi; chi tiền mặt bị chặn; cảnh báo "Có thể trùng"; khôi phục khi còn yêu cầu hoàn chưa đóng → lỗi.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ trong mã".
  - Chạy cục bộ 06/11 (QA): bước 1–6 và phần "Phát hiện thêm", kết quả đúng như ghi ở trên (mã HTTP và `Problem.code`). Log nằm ở scratchpad của QA, ngoài repo.
  - Chạy cục bộ lần 2, 06/11 khuya (QA): phần "Hai đường nữa". Cùng cách chạy: tệp test tạm đã xóa, PostgreSQL dùng một lần đã xóa. Tài khoản nhận là số thử có sẵn trong test repo (`minibar-m1.test.ts`).
  - Không có dữ liệu khách thật, không số tài khoản thật.
- **Ghi chú test lại:** chưa có.

### BUG-R5-003 – `min_stay`: bộ kiểm khi lưu cho qua dạng số, bộ tính giá ném lỗi, mọi báo giá bị 500

- **Mức:** P1. Trạng thái: **Đóng 16/11** (QA kiểm lại trên staging v1.0.5; câu báo trên Desk tách sang BUG-R5-007).
  - Hiện chưa xảy ra. ORC kiểm chỉ đọc 06/11: production có `min_stay` = danh sách 2 luật (`arrivalWeekdays ["FRI","SAT"]`, `arrivalOnSpecialDates`, 2 đêm, mọi kênh) từ 28/10, đúng dạng.
  - Chỉ cần MGR hoặc OWN lưu một giá trị mà bộ kiểm cho qua, ví dụ `2`, là thành **sự cố P0**:
    - mọi báo giá (`calculateQuote`, lưu báo giá) trả 500, nên cũng không tạo được giữ chỗ từ báo giá;
    - mọi đơn trực tiếp mới qua `createReservation` (kênh không phải OTA, không phải nội bộ) trả 500;
    - theo mã, giá ước tính trên web khách (`public-rate.ts` 212) cũng gọi cùng hàm. QA chưa chạy đường này.
  - Sự cố kéo dài **tới hết ngày nghiệp vụ**: lưu lại giá trị đúng cho hôm nay → 422, hủy dòng hôm nay → 409. Không có cách vòng trên Desk; chỉ còn sửa thẳng DB production, việc này phải có quy trình và chủ đầu tư duyệt.
  - Không xếp P0 vì phải có người lưu sai mới xảy ra, và hiện có cách tránh (dưới đây). Không xếp thấp hơn P1 vì khi xảy ra thì luồng chính dừng cả ngày.
- **Vai chịu trách nhiệm:**
  - BE: `parameter-rules.ts`, hai bộ tính giá và giá ước tính web. V5-25 (P1) là việc đầu của làn BE-C, bắt đầu 07/11 (plan R5 quyết định 19). Cùng PR với BUG-R5-001.
  - ARC ghi một dòng ở `setParameter`.
  - UXD viết câu lỗi khi 422 không có `allowed` (DOM 12.7).
  - Nguồn: thẻ BE `FB-R5-BE-ARC-C0313-06` (Major).
- **Môi trường:**
  - như BUG-R5-002: `main` @ `e9e826e2`, mã sản phẩm giống `6414be25`;
  - chạy integration cục bộ, PostgreSQL dùng một lần, đồng hồ giả 06/11/2026 12:00.
  - Có từ R2: bộ kiểm có từ `c312b797` (16/10); bộ tính giá `for (const r of rules)` có từ `cf6c5575` (16/10). Giá ước tính web thêm từ `477552ca` (01/11).
- **Liên quan:**
  - BR-113;
  - `product/docs/tham-so-quy-tac.json` mục `min_stay` (danh sách luật);
  - operationId `setParameter`, `cancelScheduledParameter`, `calculateQuote`, `createReservation`;
  - nguồn: `rounds/round-05/reviews/BE-on-contract-0.3.13.md` thẻ 06;
  - luật đích: DOM `rounds/round-05/outputs/DOM/rules-v1.0.5.md` mục 12 (bản `e9e0e2e4`, BR 0.5.13);
  - oracle: `product/tests/fixtures/br-examples.json` **BR-113-06 … BR-113-30** (v0.5.13, `pendingFix: BUG-R5-003`, `calc: null`).
- **Chỗ lệch trong mã:**
  - Bộ kiểm khi lưu, `product/services/api/src/modules/platform/internal/parameter-rules.ts` 243–254 (`case 'min_stay'`):
    - số nguyên thì đòi 1–7;
    - còn lại chỉ kiểm `value.nights` nếu có.
    - Hệ quả: `2`, `{"nights":2}` và mọi mảng đều lọt qua. Mảng không có `.nights`, nên `[{"nights":0}]` cũng lọt.
  - `config_parameter_def` của `min_stay`: `value_schema = 'json'`, không có `bounds` (migration `0002`). Vì vậy chỉ còn bộ kiểm trên. `edit_roles = {owner,manager}`.
  - Bộ tính giá `reservations/public/pricing.ts` 303–317 (`minStayNights`) chạy `for (const r of rules)`. Giá trị là số hay đối tượng thì ném `TypeError: rules is not iterable` → `ProblemFilter` trả 500 `INTERNAL_ERROR`. Hàm này được gọi ở:
    - `sales/internal/quote-pricing.ts` 201–202 (`?? []` chỉ đỡ được `null`);
    - `reservations.service.ts` 688 (`create`);
    - `public-rate.ts` 212.
  - `platform/public/parameter.service.ts` 267–296 (`set`): `ON CONFLICT … DO UPDATE … WHERE effective_from > today` → dòng đã có hiệu lực hôm nay không ghi đè được (422 "value already effective").
  - `platform/internal/parameters.service.ts` 301–303 (`cancelScheduled`): dòng `effective_from ≤ today` → 409 `INVALID_TRANSITION`.
  - Desk `ParamDialog.tsx`: `min_stay` mở ô JSON, điền sẵn danh sách; Hiệu lực từ mặc định = hôm nay. Người dùng có thể thay cả ô bằng `2`.
  - Không có test nào kiểm `checkStructuredParameter('min_stay', …)`.
- **Tiền điều kiện / dữ liệu:** stack local, DS-E hoặc fixture; `min_stay` = danh sách 2 luật như production. Tài khoản `qa.mgr` hoặc `qa.owner`. **Chỉ làm trên local**, không làm trên staging hay production.
- **Các bước tái hiện:**
  1. Mốc trước khi lưu:
     - báo giá Trực tiếp căn 202, đến Thứ Sáu 13/11, 1 đêm → 422 `MIN_STAY_NOT_MET` (đúng luật);
     - đến Thứ Ba 10/11, 2 đêm → 200;
     - `POST /reservations` trực tiếp 10–12/11 qua được bước tối thiểu đêm (dừng ở 422 `DEPOSIT_INSUFFICIENT` vì số cọc thử).
  2. Giá trị lọt qua bộ kiểm (lưu cho ngày tương lai, không ảnh hưởng hôm nay):
     - `{"nights":2}` → 200;
     - `[{"nights":0}]` → 200;
     - `9` → 422 `PARAM_OUT_OF_RANGE`.
  3. `qa.mgr` mở Desk, màn Tham số, `min_stay`, bấm Sửa. Thay ô JSON bằng `2`, Hiệu lực từ = hôm nay (mặc định), Lưu → 200.
  4. Báo giá Thứ Ba 10/11, 2 đêm (lễ tân, rồi sale) → **500** `INTERNAL_ERROR`. Log máy chủ: `TypeError: rules is not iterable`. `POST /reservations` trực tiếp → **500**.
  5. Sửa trong ngày:
     - lưu lại danh sách đúng cho hôm nay → 422 `VALIDATION_FAILED` ở `effectiveFrom`;
     - Hủy lịch dòng hôm nay → 409 `INVALID_TRANSITION`.
  6. Lưu danh sách đúng cho ngày mai → 200. Báo giá lúc 23:00 cùng ngày nghiệp vụ → vẫn 500. Sang ngày nghiệp vụ sau, 07:00 → 200.
- **Kết quả thực tế:** bộ kiểm cho lưu giá trị làm sập báo giá và đơn mới. Sửa lại cũng không được trong ngày.
- **Kết quả mong đợi** (thẻ BE 06 đề xuất 1–4; **DOM chốt ở `rules-v1.0.5.md` 12.1–12.3**, sửa 06/11 khuya):
  - `min_stay` chỉ nhận mảng JSON, 0–20 luật. Mỗi luật chỉ có các khóa sau:
    - `nights`: nguyên, 1 ≤ `nights` ≤ min(7, `short_stay_max_nights`), bắt buộc;
    - `channels`: bắt buộc; `"all"` hoặc mảng không rỗng, không trùng thuộc `direct`, `agent`, `ota`. Không nhận `internal`, không nhận chuỗi lẻ như `"direct"`;
    - `arrivalWeekdays`: mã thứ `MON…SUN`, không trùng; không nhận số (cùng dạng BUG-R5-001);
    - `arrivalOnSpecialDates`: boolean.
  - Mỗi luật phải áp vào ít nhất một ngày. Khóa lạ → 422.
  - Chiều ngược: lưu `short_stay_max_nights` nhỏ hơn `nights` lớn nhất đang có → 422.
  - Sai dạng → 422 `PARAM_OUT_OF_RANGE`, giá trị đang hiệu lực không đổi.
  - `[]` được lưu, nghĩa là không có tối thiểu đêm (DOM 12.2). QA bỏ câu hỏi mở của bản trước.
  - Đọc phòng thủ ở ba chỗ (báo giá, tạo đơn, giá ước tính web): không bao giờ 500 vì `min_stay`.
    - Giá trị không phải mảng → coi như không có luật;
    - luật hỏng → bỏ luật đó, các luật đúng vẫn áp;
    - ghi log cảnh báo một lần cho mỗi giá trị.
- **Cách làm tạm (tới khi V5-25 lên):**
  - Không ai lưu ô `min_stay`.
  - Nếu buộc phải đổi trước khi V5-25 lên: báo ORC. Lưu với Hiệu lực từ **từ ngày mai trở đi**, không phải hôm nay, để còn Hủy lịch được nếu sai. Giá trị phải giữ dạng danh sách như hiện tại, chỉ đổi số `nights` hoặc thứ trong `arrivalWeekdays`.
  - Lỡ lưu sai cho hôm nay: báo ORC ngay. Lưu danh sách đúng cho ngày mai để sự cố dừng ở mốc đổi ngày nghiệp vụ. Muốn sửa sớm hơn phải sửa thẳng DB production, việc này cần chủ đầu tư duyệt.
- **Ca hồi quy đề xuất** (BE viết, QA duyệt). **Oracle chính là BR-113-06 … BR-113-30** (DOM 12.6): BE đọc theo id, và bỏ `pendingFix` khi đóng lỗi này.
  - Bảng ánh xạ ca QA → oracle:

    | Ca QA | Oracle |
    |---|---|
    | (a) lưu sai dạng → 422; giá trị production → nhận | 06–09, 11–28 |
    | (b) đọc phòng thủ, không ném lỗi | 29, 30 |
    | (c) lưu `2` → 422, báo giá không đổi | 07 |
    | (d) giá trị hỏng nằm sẵn trong DB → báo giá 200 | 29, 30 |
    | (e) đổi `nights` → báo giá dùng tối thiểu mới | không có dòng riêng; 13, 14 chỉ là biên khi lưu |
    | `[]` → không có tối thiểu đêm | 10 |

  - (a) unit `checkStructuredParameter('min_stay', …)`:
    - `2`, `{"nights":2}`, `[{"nights":0,"channels":"all","arrivalWeekdays":["FRI"]}]`, `[{"nights":2,"channels":"all","arrivalWeekdays":["FRX"]}]`, `[{"nights":2,"channels":"all","arrivalWeekdays":["FRI","FRI"]}]`, kênh ngoài danh mục → 422;
    - thêm theo DOM 12.6: luật thiếu `channels` → 422; `channels` có `internal` → 422;
    - giá trị production hiện tại → nhận.
  - (b) unit `minStayNights` với giá trị không phải mảng (số, đối tượng) → trả 0, không ném lỗi.
  - (c) integration `setParameter` `min_stay` = `2` → 422, giá trị đang hiệu lực không đổi. Báo giá Thứ Sáu 1 đêm vẫn 422 `MIN_STAY_NOT_MET`, Thứ Ba 2 đêm 200.
  - (d) integration: chèn thẳng giá trị hỏng vào DB thử, bỏ qua bộ kiểm.
    - Kết quả mong đợi: `calculateQuote` 200, `createReservation` không 500, giá ước tính web không 500.
    - Luật hỏng nằm cạnh luật đúng thì luật đúng vẫn áp (BR-113-30).
  - (e) integration: danh sách hợp lệ đổi `nights` 2 → 3 → báo giá Thứ Sáu 2 đêm → 422 `MIN_STAY_NOT_MET`, `minStayNights` = 3.
  - (f) rà các khóa dạng bậc khác (thẻ BE 06, đề xuất 5): `los_discount`, `cancel_policy_direct`, `special_dates`… Mỗi khóa có một ca "lưu dạng sai → 422". Khóa chưa kịp thì ghi backlog.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ lệch trong mã".
  - Chạy cục bộ 06/11 (QA): bước 1–6 cho kết quả đúng như ghi ở trên. Log `ProblemFilter` có `TypeError: rules is not iterable` ở bước 4 và bước 6 (23:00).
  - Đường giá ước tính web và tạo giữ chỗ từ báo giá suy ra từ mã. QA chưa chạy hai đường này.
- **Ghi chú test lại:** 16/11, QA, staging `sha-32c9bd2def9a` (CI `43805583212`), 16/11 13:35–13:58, `rounds/round-05/qa/v1.0.5-fb010-staging.md` mục L2.3. `qa.mgr` lưu cho 01/03/2027:
  - `2`, `{"nights":2}`, `"2"` → 422 `PARAM_OUT_OF_RANGE` (`value` `VALIDATION_FAILED`);
  - `[{"nights":0}]`, `nights` 8 → `value[0].nights` `VALUE_OUT_OF_RANGE`;
  - `null` → `REQUIRED`; `[null]` → `value[0]` `REQUIRED`;
  - giá trị đúng → 200, Hủy lịch → 204.
  - Báo giá và đơn trực tiếp sau đó vẫn chạy (`calculateQuote` 200, `createReservation` 201).
  - Đường "đọc phòng thủ" (giá trị hỏng đã lưu không làm báo giá lỗi) không tái hiện được trên staging, vì không còn lưu được giá trị hỏng. Phần này dựa UNIT/integration của `e0bdb3b8` (CI xanh trên `32c9bd2d`).
  - Phần máy chủ đạt, **đóng**. Câu báo trên Desk (V5-21, PR #166 chưa gộp) hiện "Giá trị phải từ {min} đến {max}.": ghi riêng là **BUG-R5-007**.

### BUG-R5-004 – `damage_catalog`: bộ kiểm khi lưu nhận mọi giá trị, một phần tử `null` làm folio, bill và danh mục phí trả 500

- **Mức:** P1. Trạng thái: **Đóng 16/11** (QA kiểm lại trên staging v1.0.5; câu báo trên Desk tách sang BUG-R5-007).
  - Theo những gì đội biết, lỗi chưa xảy ra:
    - giá trị đầu của production là bảng 3 món đúng dạng (`production-defaults.ts` 550–559);
    - release notes v1.0.4 dặn không bấm Lưu ở ô này;
    - nếu giá trị đang hiệu lực có phần tử `null` thì folio trên Desk đã báo lỗi từ lúc đó.
    - **Chưa ai kiểm chỉ đọc riêng khóa này trên production**, nhất là các dòng đã hẹn cho ngày sau (xem "Việc cho ORC").
  - MGR hoặc OWN lưu một bảng có phần tử `null` cho hôm nay (Hiệu lực từ mặc định là hôm nay) là thành **sự cố P0** ở luồng tiền tại quầy, với mọi đơn và mọi vai:
    - mở folio (`getFolio`), in bill (`getBill`), danh mục phí (`getChargeCatalog`) → 500;
    - ghi dòng dịch vụ (`addFolioLine`) → 500. Theo mã, `adjustFolioLine` cũng 500. Cả giao dịch rollback, không ghi gì;
    - theo mã Desk (QA chưa chạy trên Desk), các màn đọc `getFolio` hoặc `getBill` đều không mở được: nhận phòng, trả phòng, thu nợ sau trả phòng, hộp folio, ghi dịch vụ, bill ở khung đơn, hộp hủy đơn có dòng dịch vụ. Lúc khách trả phòng, lễ tân không thấy số còn phải thu và không in được bill.
  - Sự cố kéo **tới hết ngày nghiệp vụ**: lưu lại bảng đúng cho hôm nay → 422, hủy dòng hôm nay → 409, như BUG-R5-003.
    - Không có cách vòng trên Desk. Chỉ còn sửa thẳng DB production, việc này phải có quy trình và chủ đầu tư duyệt.
    - Không ai lưu bảng đúng cho ngày mai thì sự cố kéo sang cả ngày sau.
  - Không sai tiền, không mất dữ liệu: mọi lần ghi lỗi đều rollback. QA đếm `folio_line` trước và sau: không đổi.
  - Lý do xếp P1, cùng loại và cùng lý do với BUG-R5-003:
    - không P0 vì phải có OWN hoặc MGR lưu sai mới xảy ra, và có cách tránh (không lưu ô này);
    - không thấp hơn P1 vì khi xảy ra thì trả phòng, thu tiền, in bill dừng cả ngày mà không có cách vòng.
    - Gõ phải `null` ít gặp hơn gõ `2` ở `min_stay`. QA không hạ mức vì khả năng xảy ra thấp khi hậu quả là dừng luồng chính.
- **Vai chịu trách nhiệm:**
  - BE: V5-25 (ORC kéo vào 06/11). BE-C làm PR xếp chồng trên PR #96, không migration, không đổi hợp đồng.
  - Luật: DOM `rounds/round-05/outputs/DOM/rules-v1.0.5.md` 13.2 (dòng `damage_catalog`: bỏ dòng hỏng), 13.4 (biên khi lưu), ca T-13-5 (bản `6b5b8f34`); từ điển `product/docs/tham-so-quy-tac.json` mục `damage_catalog`, dòng Giới hạn.
  - UXD, FE-A: câu báo 422 trên Desk, trong V5-21 như BUG-R5-003.
  - Nguồn phát hiện: PO đọc mã (commit `86bb0680`; plan R5 dòng V5-25 mục `damage_catalog` và R5-B-05). ORC xác nhận ở `bill.service.ts`.
- **Môi trường:**
  - mã `main` @ `6b5b8f34`. Bốn tệp nêu ở "Chỗ lỗi trong mã" không đổi so với `6414be25` (production v1.0.4): `git diff` rỗng.
  - Có từ R2 Sprint 3, nên có trong mọi bản v1.0.0–v1.0.4:
    - `folio-lines.service.ts` `catalog` đọc bảng từ `bad6f599` (16/10);
    - `bill.service.ts` `catalogNames` và `getFolio` gọi nhãn từ `2923bf43` (17/10).
  - QA chạy integration cục bộ 06/11, cùng cách BUG-R5-002 và BUG-R5-003:
    - tệp test tạm đặt ngoài `test/` để không lẫn vào lần chạy của vai khác; đã xóa, không commit;
    - PostgreSQL 17 dùng một lần trong Docker, tài khoản thử của CI; đã xóa;
    - đồng hồ giả bắt đầu 15/10/2026 09:00 (T0 của test repo); dữ liệu giả: tenant fixture, bảng phí BR-512 của DS-E;
    - stub cho gói `nodemailer` còn thiếu trong workspace; đường thử không gửi email;
    - không gọi staging hay production.
- **Liên quan:**
  - BR-512; US-032 (danh mục phí);
  - operationId `setParameter`, `cancelScheduledParameter`, `getFolio`, `getBill`, `getChargeCatalog`, `addFolioLine`, `adjustFolioLine`;
  - cùng loại: BUG-R5-003;
  - lời dặn tạm: `product/docs/release-notes.md` dòng 193 (v1.0.4, "Giới hạn đã biết");
  - `rounds/round-05/plan.md` V5-25 (mục `damage_catalog`), R5-B-05.
- **Chỗ lỗi trong mã:**
  - Bộ kiểm khi lưu không có luật cho khóa này:
    - `platform/internal/parameter-rules.ts` `checkStructuredParameter`: không có `case 'damage_catalog'`, nên rơi vào `default` (chỉ kiểm thứ tự giờ);
    - `config_parameter_def`: `value_schema = 'json'`, `bounds` NULL (migration `0040`); `edit_roles = {owner,manager}`;
    - `platform/public/parameter.service.ts` 74–75: `checkValueSchema('json')` chỉ chặn `undefined`.
    - Vậy mọi giá trị JSON đều lưu được.
  - Hai chỗ đọc, cùng kiểu `for (const d of table) { … d.code … }`, không kiểm `d` có phải đối tượng không:
    - `folio/internal/bill.service.ts` 262–277 `catalogNames` (nhãn món hư hỏng trên folio và bill). Gọi từ `bill()` dòng 181 và `labelContext()` dòng 257. `labelContext` được `folio.controller.ts` `folioBody` (dòng 216) gọi cho `getFolio` (134), `addFolioLine` (272), `adjustFolioLine` (309);
    - `folio/internal/folio-lines.service.ts` 159–174 `catalog` (danh mục phí). Gọi từ `getChargeCatalog` và từ `add()` dòng 220, trước khi ghi dòng.
  - Phần tử `null` → `TypeError: Cannot read properties of null (reading 'code')` → `ProblemFilter` trả 500 `INTERNAL_ERROR`. Phần tử là số, chuỗi hay đối tượng thiếu khóa thì không ném lỗi, chỉ bị bỏ qua mà không báo ai.
  - Sửa trong ngày không được, cùng chỗ với BUG-R5-003: `parameter.service.ts` `set` (`ON CONFLICT … WHERE effective_from > today`) và `parameters.service.ts` `cancelScheduled` (dòng đã hiệu lực → 409).
  - Desk `ParamDialog.tsx`: ô JSON chỉ chạy `JSON.parse` (dòng 135); Hiệu lực từ mặc định là hôm nay (dòng 91).
  - Không có test nào lưu `damage_catalog` qua `setParameter`, hay đọc một bảng hỏng.
- **Tiền điều kiện / dữ liệu:**
  - **Chỉ làm trên stack local, dev/staging hoặc test tự động. Không làm trên production.**
  - `damage_catalog` = bảng phí BR-512 của DS-E (khăn tắm, ly, remote).
  - Một đơn trực tiếp đã nhận cọc, folio đang mở.
  - Tài khoản `qa.mgr` (lưu tham số), `qa.fd`, `qa.owner`.
- **Các bước tái hiện:**
  1. Mốc: FD gọi `getFolio`, `getBill`, `getChargeCatalog` → 200. Danh mục có `damage.bath_towel`, `damage.glass`, `damage.remote`.
  2. Bộ kiểm cho qua. Lưu cho một ngày tương lai, không đụng hôm nay, xong thì Hủy lịch (→ 204). Các giá trị sau đều **200**:
     - `[null]`; bảng 3 món thêm một phần tử `null`;
     - `priceVnd` âm; thiếu `priceVnd`; `priceVnd` dạng chuỗi; trùng `code`;
     - một đối tượng thay cho danh sách; `null` cho cả giá trị.
  3. `qa.mgr` mở Desk, màn Tham số, `damage_catalog`, bấm Sửa. Ô JSON điền sẵn bảng 3 món; thêm `, null` trước dấu `]`. Hiệu lực từ = hôm nay (mặc định), bấm Lưu → 200.
  4. Kết quả với FD, MGR và OWN:
     - `getFolio`, `getBill`, `getChargeCatalog` → **500** `INTERNAL_ERROR`. Log máy chủ: `TypeError: Cannot read properties of null (reading 'code')`;
     - FD ghi một dòng đồ uống (`addFolioLine`, `fnb`) → **500**, số dòng folio không đổi.
  5. Sửa trong ngày:
     - lưu lại bảng đúng cho hôm nay → 422 `VALIDATION_FAILED` ở `effectiveFrom`;
     - OWN Hủy lịch dòng hôm nay → 409 `INVALID_TRANSITION`.
  6. Lưu bảng đúng cho ngày mai → 200. Lúc 09:00 và 23:00 cùng ngày → vẫn 500. 07:00 ngày nghiệp vụ sau → 200; ghi dòng đồ uống → 201.
- **Kết quả thực tế:** bộ kiểm cho lưu một bảng làm folio, bill, danh mục phí và việc ghi dòng dịch vụ trả 500 với mọi đơn. Sửa lại cũng không được trong ngày.
- **Phát hiện thêm** (cùng gốc là thiếu bộ kiểm; không mở mã lỗi riêng, vì bộ kiểm theo DOM 13.4 chặn hết):
  - `priceVnd` âm lưu được. Danh mục phí hiện `damage.glass` giá −50.000 đ. Lễ tân ghi món này → 500.
    - Không sai tiền: DB chặn bằng ràng buộc `folio_line_sign_check`, không có dòng âm nào được ghi.
  - Thiếu `priceVnd`, hay `priceVnd` dạng chuỗi: món biến mất khỏi danh mục phí mà không báo ai.
- **Kết quả mong đợi** (DOM 13.2, 13.4, bản `6b5b8f34`; từ điển mục `damage_catalog`):
  - Bộ kiểm khi lưu chỉ nhận danh sách tối đa 100 món. Mỗi món đúng ba khóa:
    - `code` khớp `^[a-z0-9_]{1,40}$`, không trùng;
    - `name` không rỗng sau khi bỏ khoảng trắng hai đầu, tối đa 100 ký tự, không trùng (không phân biệt hoa thường);
    - `priceVnd` số nguyên 1.000–20.000.000;
    - khóa lạ → 422.
    - `[]` được nhận, nghĩa là chưa có bảng.
  - Sai dạng → 422 `PARAM_OUT_OF_RANGE` (hoặc mã ARC chốt), giá trị đang hiệu lực không đổi. Sai dạng gồm: phần tử `null`, số, chuỗi; đối tượng thay cho danh sách; `null` cho cả giá trị.
  - Lưu lại giá trị đang chạy (bảng 3 món của `production-defaults.ts`, DS-E) → 200.
  - Đọc phòng thủ ở hai chỗ đọc (`catalogNames`, `catalog`): không bao giờ 500 vì `damage_catalog`.
    - Phần tử hỏng → bỏ phần tử đó, các món đúng vẫn có.
    - Cả giá trị hỏng → coi như không có bảng. Lễ tân dùng "món ngoài bảng": quản lý định giá, có ảnh (BR-512).
    - Ghi log cảnh báo một lần cho mỗi giá trị: khóa, cơ sở, số phần tử bị bỏ. Không ghi giá trị, không dữ liệu khách (DOM 13.2).
  - Điều kiện đóng lỗi:
    - bộ kiểm khi lưu đã lên production; và
    - có đọc phòng thủ, **hoặc** câu SQL chỉ đọc trên production báo 0 dòng `damage_catalog` sai dạng (DOM 13.2, dòng đếm (b)).
    - DOM 13.2 xếp đọc phòng thủ của khóa này vào phần "còn lại" (R5-B-05), còn PO đề nghị làm cùng PR (plan V5-25). Nếu PR không có đọc phòng thủ, QA đóng lỗi theo SQL và chuyển ca (d)–(f) dưới đây sang R5-B-05.
- **Cách làm tạm (tới khi V5-25 lên):**
  - Theo release notes v1.0.4, "Giới hạn đã biết" (dòng 193): **không bấm Lưu thay đổi ở `damage_catalog`** tới khi đội báo đã sửa.
  - Buộc phải đổi (ví dụ khi chủ đầu tư gửi bảng đền bù, ESC-008):
    - nhắn đội trước;
    - chọn Hiệu lực từ **từ ngày mai trở đi** để còn Hủy lịch được;
    - giữ đúng dạng `{code, name, priceVnd}` cho từng món; không để phần tử trống, không gõ `null`.
  - Lỡ lưu sai cho hôm nay: báo ORC ngay. Lưu bảng đúng cho ngày mai để sự cố dừng ở mốc đổi ngày nghiệp vụ. Muốn sửa sớm hơn phải sửa thẳng DB production, việc này cần chủ đầu tư duyệt.
- **Việc cho ORC (chỉ đọc, không chặn):** kiểm giá trị đang hiệu lực **và các dòng đã hẹn** của `damage_catalog` trên production không có phần tử hỏng.
  - Cách 1: dòng đếm (b) của DOM 13.2 trong câu SQL chỉ đọc của V5-25 (`product/services/api/scripts/v5-25-parameter-shape-check.sql`).
  - Cách 2: INV hoặc MGR mở màn Tham số trên Desk, xem `damage_catalog`. Chỉ xem, không bấm Lưu.
  - Có phần tử hỏng ở một dòng đã hẹn → báo QA và PO ngay: sự cố sẽ bắt đầu ở ngày đó.
- **Ca test xác nhận khi sửa xong** (BE viết, QA duyệt; QA chạy lại trên staging ngay sau khi gộp):
  - (a) unit bộ kiểm `damage_catalog`, theo T-13-5 (DOM 13.5):
    - `priceVnd` 0 → 422; 20.000.000 → nhận; 20.001.000 → 422; 101 dòng → 422; trùng `code` → 422; tên "Ly" và "ly" → 422; `[]` → nhận;
    - thêm: `[null]`, bảng 3 món thêm `null`, phần tử số hay chuỗi, đối tượng thay cho danh sách, `null` cho cả giá trị, thiếu `priceVnd`, `priceVnd` dạng chuỗi, `priceVnd` âm, `code` có chữ hoa hay dấu, khóa lạ → 422.
  - (b) integration `setParameter`: lưu bảng có `null` cho hôm nay → 422. Giá trị đang hiệu lực không đổi; `getFolio`, `getBill`, `getChargeCatalog` vẫn 200.
  - (c) integration: lưu lại bảng 3 món của `production-defaults.ts`, và bảng của DS-E → 200 (T-13-6).
  - (d) đọc phòng thủ: chèn thẳng vào DB thử, bỏ qua bộ kiểm, bảng 3 món thêm `null`, `5`, `"x"`:
    - `getFolio`, `getBill`, `getChargeCatalog` → 200; danh mục còn đủ 3 món đúng;
    - ghi `damage.glass` → 201, đúng giá 50.000 đ;
    - có một dòng log cảnh báo, không có giá trị.
  - (e) chèn thẳng cả giá trị hỏng (một đối tượng; `null`): các đường trên → 200; danh mục không có món `damage.*`; ghi món ngoài bảng vẫn qua đường quản lý định giá (BR-512).
  - (f) chèn thẳng một món `priceVnd` âm: danh mục bỏ món đó; không đường nào 500.
  - (g) hồi quy: phần `getChargeCatalog`, `addFolioLine` món hư hỏng và `getBill` của `test/integration/payments-s3.test.ts` vẫn xanh.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ lỗi trong mã".
  - Chạy cục bộ 06/11 (QA): bước 1–6 và phần "Phát hiện thêm" cho kết quả đúng như ghi ở trên (mã HTTP và `Problem.code`).
    - Bước 3 gọi thẳng `PUT /parameters/damage_catalog` với body mà `ParamDialog` gửi. QA chưa chạy trên Desk.
    - Log `ProblemFilter` có 17 dòng `TypeError: Cannot read properties of null (reading 'code')` ở bước 4 và bước 6. Ca giá âm: `PostgresError 23514`, `constraint=folio_line_sign_check`.
    - Lần chạy đầu, Hủy lịch một dòng hẹn 20/10 trả 500. Nguyên nhân: trigger `config_parameter_delete_future_only` (migration `0084`) so với giờ thật của DB, còn app dùng đồng hồ giả 15/10. Đây là do cách dựng test, không phải lỗi sản phẩm. Lần chạy sau dùng ngày 01/12 → 204.
    - Log nằm ở scratchpad của QA, ngoài repo.
  - `adjustFolioLine` và các màn Desk ở mục "Mức" suy ra từ mã. QA chưa chạy hai phần này.
  - Không có dữ liệu khách thật.
- **Ghi chú test lại:** 16/11, QA, staging `sha-32c9bd2def9a` (CI `43805583212`), 16/11 13:35–13:58, `rounds/round-05/qa/v1.0.5-fb010-staging.md` mục L2.3. `qa.mgr` lưu cho 01/03/2027:
  - `[null]`, bảng 3 món + `null` → 422 `value[i]` `REQUIRED`;
  - giá âm → `VALUE_OUT_OF_RANGE`; thiếu giá → `REQUIRED`;
  - giá dạng chuỗi, đối tượng thay danh sách → `VALIDATION_FAILED`;
  - trùng `code` → `value[1].code` `DUPLICATE`; `null` → `REQUIRED`;
  - bảng đúng → 200, Hủy lịch → 204.
  - `getFolio`, `getBill`, `getChargeCatalog`, `addFolioLine` 200/201 suốt lượt.
  - Phần máy chủ đạt, **đóng**. Câu báo trên Desk: **BUG-R5-007**.

### BUG-R5-005 – Web khách, tab Yêu cầu: lời nhắn có số thẻ thì trang báo "lỗi máy chủ" thay vì câu hướng dẫn

- **Mức:** P3. Trạng thái: **Đã sửa, chờ xác nhận trên staging v1.0.5.**
  - Chỉ sai câu chữ với khách. Máy chủ vẫn chặn đúng: 422 trước khi ghi, không tạo yêu cầu, không chép sang việc buồng phòng hay phiếu bảo trì, không lưu số thẻ. Không mất tiền, không lộ dữ liệu.
  - Không xếp P2:
    - yêu cầu không có số thẻ vẫn gửi được bình thường;
    - khách ít khi gõ số thẻ vào lời nhắn;
    - câu sai vẫn chỉ đường "nhắn OTTIMO kèm mã".
  - Vẫn phải ghi và sửa, vì đây là câu khách thấy trên production: câu bảo "thử lại sau ít phút", mà gửi lại thì vẫn bị chặn, và khách không biết phải bỏ số thẻ đi.
- **Vai chịu trách nhiệm:**
  - FE (FE-B): đã sửa ở PR #107 (V5-46).
  - FE-B: mock lệch máy chủ, thẻ FB-R5-ARC-FE-107-01 (Minor, Open). Đây là lý do test đơn vị không bắt được lỗi này.
  - ARC: thống nhất câu chữ hợp đồng về `CARD_NUMBER_DETECTED` ở `createGuestRequest` trong danh sách 0.3.14. Bảng mã cấp trên (openapi dòng 154) và mô tả 422 của op (dòng 9447) đang nói hai cách (SEC review #107 mục 1, ghi chú).
  - Nguồn phát hiện: FE khi làm #107. ARC (`rounds/round-05/reviews/ARC-on-fe-prs-98-102-107.md` mục 3.1) và SEC (`rounds/round-05/reviews/SEC-on-fe-prs-98-102-107.md` mục 1, dòng "Đọc cả mã cấp trên") xác nhận và đề nghị QA ghi lỗi.
- **Môi trường:**
  - production v1.0.4 = `6414be25`. Các tệp nêu ở "Chỗ lỗi trong mã" giống hệt `3de4b139`, là commit cha của merge #107 (`git diff` rỗng). Phía máy chủ không đổi từ `6414be25` tới `main` @ `be0c0cfd`.
  - Có từ R2 Sprint 4 (`5987a627`, 17/10): trang và nhánh lỗi của máy chủ vào cùng commit này. Vậy lỗi có trong mọi bản v1.0.0–v1.0.4.
  - Bản sửa: PR #107, merge `1c155881` trên `main`. Commit này không nằm trong `v1.0.4`; sẽ lên cùng v1.0.5.
  - QA tái hiện trên mã nguồn, không trên production và không trên staging (cách làm ở "Bằng chứng").
- **Liên quan:**
  - V5-46; V-09 / R-PAY-07 (máy chủ không bao giờ lưu số thẻ);
  - operationId `createGuestRequest` (`POST /v1/guest/requests`);
  - FB-R5-ARC-FE-107-01; plan R5 dòng V5-46.
- **Chỗ lỗi trong mã:**
  - Máy chủ, `product/services/api/src/modules/guest-portal/internal/guest-requests.service.ts` `note()` dòng 391–394: `throw problem('CARD_NUMBER_DETECTED', { errors: [{ field: 'note', code: 'CARD_NUMBER_DETECTED' }] })`. Kết quả là 422 với **mã cấp trên `CARD_NUMBER_DETECTED`**, không phải `VALIDATION_FAILED`.
    - Test máy chủ đang khẳng định đúng dạng này: `test/integration/guest-requests-s4-bed.test.ts` dòng 342–357.
  - Web khách, `product/apps/guest-web/src/pages/RequestsPage.tsx` tại `3de4b139` (= v1.0.4), hàm `send` dòng 343–370:
    - chỉ đọc mã trường khi `e.code === 'VALIDATION_FAILED'` (dòng 351);
    - mã cấp trên `CARD_NUMBER_DETECTED` không vào nhánh đó, không phải lỗi mạng, nên rơi xuống nhánh cuối (dòng 369) → câu `gw.error_server`.
    - Nhánh `codes.includes('CARD_NUMBER_DETECTED')` (dòng 361) không bao giờ chạy với máy chủ thật.
  - Trang này không tự dò số thẻ trước khi gửi, nên mọi chuỗi giống số thẻ đều đi tới máy chủ.
  - Vì sao test không bắt được: mock `mocks/handlers.ts`, nhánh thẻ của `POST /v1/guest/requests`, trả `VALIDATION_FAILED` kèm mã trường, khác máy chủ thật (thẻ FB-R5-ARC-FE-107-01).
  - Phạm vi chỉ là tab Yêu cầu:
    - ô ghi chú lúc đến (check-in online) không bị: `CheckinFlow.tsx` tự chặn số thẻ trên máy (dòng 484), và khi máy chủ chặn thì đọc mã trường (dòng 325);
    - `git grep`: ngoài guest-web, không ứng dụng nào gọi `createGuestRequest`.
- **Tiền điều kiện / dữ liệu:** một lượt ở đang ở (in-house) có link khách, DS-E. Số thẻ dùng để thử chỉ là số thẻ thử công khai `4111 1111 1111 1111`, `4242 4242 4242 4242`. Không dữ liệu khách thật.
- **Các bước tái hiện:**
  1. Khách mở link, chọn tab Yêu cầu → Yêu cầu mới → Khác.
  2. Lời nhắn: `Thẻ 4111 1111 1111 1111 trả giúp`. Bấm Gửi.
  3. Máy chủ trả 422, `code: CARD_NUMBER_DETECTED`, `errors: [{ field: 'note', code: 'CARD_NUMBER_DETECTED' }]`. Không tạo yêu cầu.
  4. Xem câu báo trên trang.
- **Kết quả thực tế** (v1.0.4, `3de4b139`):
  - VI: "Hệ thống đang gặp sự cố. Thử lại sau ít phút; nếu vẫn lỗi, nhắn OTTIMO kèm mã {request_id}."
  - EN: "Something went wrong on our side. Try again in a few minutes; if it keeps happening, message OTTIMO with the code {request_id}."
  - Khách không biết lỗi do số thẻ. Gửi lại thì bị chặn lại, với cùng câu đó.
- **Kết quả mong đợi:**
  - Câu `gw.req.card_detected`: VI "Vui lòng không ghi số thẻ thanh toán.", EN "Please don't include a payment card number.", RU theo `strings-ru.json`.
  - Không có câu "lỗi máy chủ". Khách vẫn ở form, chữ còn trong ô để tự sửa; lần gửi sau dùng khóa idempotency mới.
  - Câu không nhắc lại số khách gõ (SEC).
- **Bản sửa** (PR #107, FE-B; UXD, SEC, ARC duyệt @ `e2ffd228`; merge `1c155881`):
  - `app/problem.ts`: hàm mới `sensitiveNumberOf()` đọc cả mã cấp trên lẫn mã trường, thẻ trước, giấy tờ sau;
  - `RequestsPage.tsx` dòng 351: vào nhánh lỗi chữ khi mã là `VALIDATION_FAILED` **hoặc** có mã số nhạy cảm; số thẻ → `gw.req.card_detected`;
  - test hồi quy trong repo: `product/apps/guest-web/src/__tests__/v5-46-id-number.test.tsx`, ca "guest-portal shape for a card number (top-level code CARD_NUMBER_DETECTED) → the card sentence, not "server error"".
- **Ca xác nhận trên staging v1.0.5** (QA chạy khi staging đã lên bản có `1c155881`; không làm trên production):
  - Ca S-005-1 – số thẻ trong lời nhắn, VI và EN:
    - link khách của một lượt DS-E đang ở, màn 390 px;
    - tab Yêu cầu → Yêu cầu mới → Khác, lời nhắn `Thẻ 4111 1111 1111 1111 trả giúp` (EN: `Card 4242 4242 4242 4242 please`) → Gửi;
    - mong đợi:
      - câu `gw.req.card_detected` đúng ngôn ngữ, không có câu `gw.error_server`;
      - tab Network: 422, `code` = `CARD_NUMBER_DETECTED`, thân lỗi không chứa `1111` hay `4242`;
      - `qa.fd` trên Desk: danh sách yêu cầu khách không có yêu cầu mới; không có việc buồng phòng hay phiếu bảo trì mới.
  - Ca S-005-2 – sau khi bỏ số thẻ: sửa lời nhắn thành `Cho tôi thêm 2 khăn tắm` → Gửi → 201, yêu cầu hiện trên Desk. `qa.fd` đóng yêu cầu thử theo cách dọn DS-E.
  - Đạt cả hai ca thì QA chuyển lỗi sang Đóng.
- **Việc cho ORC / PO (không chặn):** release notes v1.0.5 nêu một dòng: "Tab Yêu cầu của web khách: lời nhắn có số thẻ nay hiện đúng câu hướng dẫn (BUG-R5-005)" (ARC mục 3.1). Không cần báo INV trước.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ lỗi trong mã".
  - Chạy cục bộ 07/11 (QA), vitest trên mã của hai commit:
    - mỗi bản lấy bằng `git archive` (`3de4b139` và `1c155881`) vào thư mục riêng trong scratchpad, ngoài repo; dùng `node_modules` của repo. `design/copy` và `packages/` giống nhau ở hai commit;
    - một tệp test tạm của QA, không commit. MSW trả đúng thân lỗi của máy chủ thật, chép từ test máy chủ dòng 342–357. Không gọi staging hay production.
    - Kết quả:

      | Ca | `3de4b139` (= v1.0.4) | `1c155881` (#107) |
      |---|---|---|
      | VI, dạng máy chủ thật, `4111 1111 1111 1111` | "Hệ thống đang gặp sự cố. Thử lại sau ít phút; nếu vẫn lỗi, nhắn OTTIMO kèm mã req-qa-p3." → **lỗi** | "Vui lòng không ghi số thẻ thanh toán." → đạt; chữ còn trong ô |
      | EN, dạng máy chủ thật, `4242 4242 4242 4242` | "Something went wrong on our side. …" → **lỗi** | "Please don't include a payment card number." → đạt |
      | VI, mock mặc định (`VALIDATION_FAILED` + mã trường) | "Vui lòng không ghi số thẻ thanh toán." | như bên trái |

      Dòng cuối cho thấy vì sao test đơn vị cũ vẫn xanh.
    - Tệp test của repo `v5-46-id-number.test.tsx` tại `1c155881`: 10/10 ca qua.
    - Bộ dò máy chủ `containsCardNumber` (`shared/validation.ts`, chạy bằng `tsx`) nhận cả hai chuỗi thử là số thẻ (`true`). Hai lời nhắn thường `Cho tôi hỏi giờ ăn sáng`, `Phòng 302 cần thêm khăn` → `false`.
  - QA chưa chạy integration máy chủ (cần PostgreSQL). Dạng 422 lấy từ mã và từ test integration đang xanh trên CI.
  - Log nằm ở scratchpad của QA, ngoài repo. Không có dữ liệu khách thật.
- **Ghi chú test lại:** 07/11, QA, trên mã nguồn: đạt tại `1c155881` (bảng trên). **Chưa đóng**: chờ ca S-005-1, S-005-2 trên staging v1.0.5.

### BUG-R5-006 – `executeRefund`: luật số thẻ V-09 chặn nhầm mã chuyển khoản dài, MGR/OWN không ghi được lệnh chi hoàn

- **Mức:** P2. Trạng thái: **Đã sửa, chờ QA** (16/11: máy chủ đạt trên staging v1.0.5; còn kiểm câu Desk ở ô Mã giao dịch).
  - Đây là sai chức năng trên đường tiền, có cách làm tạm. Không phải lỗi bảo mật (SEC `rounds/round-05/responses/SEC-responses.md` mục 4.4).
  - Không mất tiền, không lộ dữ liệu: lệnh bị chặn thì không ghi gì. Số thẻ thật vẫn bị chặn đúng.
  - Không xếp P1: chỉ chặn một thao tác chi hoàn, không chặn nhận phòng, trả phòng hay thu tiền. Cách làm tạm rẻ, giữ được việc tìm trên sao kê.
  - Không xếp P3: thao tác tiền bị chặn, và câu báo trên Desk nói sai ô (xem "Chỗ lỗi trong mã"). Người dùng dễ sửa mã tùy ý cho qua, làm mã trong Desk không còn khớp sao kê.
  - Chưa có báo lỗi nào từ production (SEC 4.4, BE C0313-25).
  - Sửa trong v1.0.5 theo SEC phương án (a). Không hotfix v1.0.4.
- **Vai chịu trách nhiệm:**
  - BE, nhánh `r5-v09-reference` (v1.0.5): luật riêng cho ô mã tham chiếu, đặt trong `shared/validation.ts`, áp cho `executeRefund` và `PaymentCreate.bankReference` (PR-B3 dùng lại hàm này). SEC 4.4: áp vào `executeRefund` sớm nhất có thể, không cần chờ hết PR-B3.
  - SEC giữ luật (mục 4.1, 4.3). ARC sửa chữ ở 0.3.14 (thẻ FB-R5-BE-ARC-C0313-25).
  - FE, nhánh `r5-fe-bankref` (v1.0.5): gắn câu báo cho 422 ở ô mã, cả hộp chi hoàn và hộp ghi khoản thu (SEC 4.2). UXD đã có chữ (`dcfca8b1`).
  - ORC: báo INV cách làm tạm cho MGR/OWN trước khi bản sửa lên (SEC 4.4).
  - Nguồn phát hiện: BE (`rounds/round-05/reviews/BE-on-contract-0.3.13.md` mục 7.8.3, thẻ C0313-25); SEC trả lời và đề nghị ghi lỗi (mục 4).
- **Môi trường:**
  - mã `main` @ `be0c0cfd`. Các tệp nêu ở "Chỗ lỗi trong mã" giống `6414be25` (production v1.0.4): `git diff` rỗng.
  - Kiểm số thẻ ở ô mã chi hoàn có từ R2 Sprint 3 (`2923bf43`, 17/10). Vậy lỗi có trong mọi bản v1.0.0–v1.0.4.
  - QA chạy cục bộ bằng `tsx`, không stack, không DB, không gọi staging hay production (cách làm ở "Bằng chứng").
- **Liên quan:**
  - operationId `executeRefund` (`POST /v1/properties/{propertyId}/approval-requests/{approvalId}/actions/execute-refund`, OWN/MGR, A47); BR-522; E15-02 (mã bắt buộc khi chi chuyển khoản);
  - V-09 / R-PAY-07; SEC-BE-44;
  - `PaymentCreate.bankReference` (PR-B3, hợp đồng 0.3.13 bổ sung 1e, ARC-15);
  - thẻ FB-R5-BE-ARC-C0313-25; SEC-responses mục 4.
  - **Cập nhật 07/11 (QA, ORC giao sau ARC #111 và BE-D):**
    - hợp đồng 0.3.13 bổ sung 1f mục 1.26 (PR #111 @ `90adc56d`, gộp `ce404dd6`) ghi luật C0313-25: chỉ chặn khi **toàn bộ** giá trị, sau khi bỏ `.` `/` `_` `-`, là 13–19 chữ số qua Luhn. Đúng "Kết quả mong đợi" dưới đây; QA không đổi mức hay ca;
    - SEC ghi ngoại lệ này ở SR-PAY-10 (`441502cd`);
    - máy chủ v1.0.4 vẫn quét mọi đoạn số bên trong mã (SEC 4.4). Lỗi còn **Mở** tới khi PR `r5-v09-reference` gộp và ca hồi quy (a)–(g) xanh;
    - chữ hợp đồng 1.26 ghi câu UXD là "nhập 8 ký tự cuối", còn UXD (`dcfca8b1`) và ORC chốt "8 **chữ số** cuối". SEC đã đưa việc sửa chữ vào 0.3.14 (thẻ FB-R5-SEC-ARC-24). QA kiểm theo "8 chữ số cuối".
- **Chỗ lỗi trong mã:**
  - `product/services/api/src/modules/payments/internal/refunds.service.ts` `payOut`:
    - dòng 668–672: mẫu `^[A-Za-z0-9./_-]{1,64}$`;
    - dòng 673–678: `containsCardNumber(input.bankReference)` → 422 `CARD_NUMBER_DETECTED`, `field` = `bankReference`;
    - dòng 759–763: chi chuyển khoản (`bank_transfer`, `vietqr`, `card_pos`, kênh `transfer`) mà ô trống → 422 `REQUIRED`. Vậy không thể để trống cho qua.
  - `product/services/api/src/shared/validation.ts` dòng 42–58: `containsCardNumber` = luật V-09 gốc **hoặc** `looksLikeCard`. Luật gốc thử Luhn trên **mọi cửa sổ 13–19 chữ số, ở mọi vị trí** của mọi dãy số. Hợp với chữ tự do, nhưng với ô mã thì một mã có phần số dài từ 13 chữ số rất dễ có một cửa sổ qua Luhn.
  - Controller (`refunds.controller.ts` dòng 232) chỉ cắt khoảng trắng hai đầu.
  - Desk (theo mã, QA chưa chạy Desk): `MoneyPage.tsx` dòng 931, ô "Mã giao dịch" hiện lỗi trường qua `fieldErrors` → `fieldErrorText` (`app/problem.ts` 118–128). Không có khóa `field.CARD_NUMBER_DETECTED`, nên ra khóa `error.CARD_NUMBER_DETECTED`: "Ô ghi chú có dãy số giống số thẻ thanh toán. Xóa dãy số đó – OTTIMO không lưu số thẻ." Câu nói "Ô ghi chú" và bảo xóa dãy số, trong khi đây là ô mã giao dịch và bắt buộc.
    - Trên production v1.0.4, dưới ô mã đang hiện đúng câu của ô ghi chú này (ORC xác nhận 07/11). Sửa ở v1.0.5, nhánh FE `r5-fe-bankref`.
  - `PaymentCreate` trên v1.0.4 không bị:
    - chưa có `bankReference`: trường lạ bị từ chối (BE 7.8.2, ARC-15);
    - `posAuthCode` chỉ nhận tối đa 12 chữ và số (`payment.service.ts` 163–173), nên V-09 (từ 13 chữ số) không chặn nhầm một mã POS hợp lệ.
    - Nhưng PR-B3 thêm `bankReference` "như `executeRefund`". Nếu dùng lại `containsCardNumber` thì mang theo đúng lỗi này. Ở đó ô tùy chọn, nên lễ tân sẽ để trống, và khoản thu mất chặn trùng S4 mà không ai biết (BE C0313-25). Vậy bản sửa phải phủ cả hai đường (SEC 4.1).
  - Không test nào thử mã chuyển khoản dài toàn số ở `executeRefund`. Test repo dùng `FT26290001` (10 ký tự).
- **Tiền điều kiện / dữ liệu:**
  - **Chỉ làm trên stack local, staging hoặc test tự động. Không làm trên production.** Chỉ dùng chuỗi số ví dụ dưới đây, không dùng mã giao dịch thật.
  - Một yêu cầu hoàn `refund` `approved`, nơi nhận chuyển khoản; ảnh chứng từ `refund_proof`. Tài khoản `qa.mgr`.
- **Các bước tái hiện:**
  1. `qa.mgr` mở Desk, màn Tiền, mở yêu cầu hoàn đã duyệt → Chi chuyển khoản. Nhập số tiền, gắn ảnh.
  2. Ô Mã giao dịch: `2026110700000000` (16 chữ số ví dụ; cả chuỗi không qua Luhn). Bấm Lưu.
  3. Kết quả: 422 `CARD_NUMBER_DETECTED`, `errors[{ field: 'bankReference', code: 'CARD_NUMBER_DETECTED' }]`. Không ghi lệnh chi.
  4. Để trống ô → 422 `REQUIRED`.
  5. Nhập 8 chữ số cuối của mã giao dịch (`00000000`) → qua bước kiểm số thẻ.
- **Kết quả thực tế:** mã chuyển khoản không phải số thẻ vẫn bị chặn. Ô bắt buộc, nên MGR/OWN không ghi được lệnh chi, trừ khi sửa mã đi. Dưới ô mã, Desk hiện câu của ô ghi chú ("Ô ghi chú có dãy số giống số thẻ thanh toán. Xóa dãy số đó…").

  | Mã ví dụ | Mô tả | `executeTransfer` hiện nay | Luật SEC 4.1 (QA mô phỏng) |
  |---|---|---|---|
  | `4111111111111111`, `4111-1111-1111-1111` | Số thẻ thử công khai | 422 `CARD_NUMBER_DETECTED` | chặn (đúng) |
  | `2026110700000000` | 16 chữ số, cả chuỗi không qua Luhn, một cửa sổ bên trong qua Luhn | **422** (nhầm) | nhận |
  | `26110700000004` | 14 chữ số, như trên | **422** (nhầm) | nhận |
  | `FT26110700000000` | Chữ kèm 14 chữ số, một cửa sổ qua Luhn | **422** (nhầm) | nhận |
  | `2026110700000100` | 16 chữ số, không cửa sổ nào qua Luhn | qua | nhận |
  | `202611070001` | 12 chữ số | qua | nhận |
  | `00000000` | 8 chữ số cuối của mã bị chặn | qua | nhận |

  Tỉ lệ bị chặn trên 20.000 mã toàn số ngẫu nhiên mỗi độ dài (khớp mô phỏng của BE ở C0313-25):

  | Độ dài | 12 | 13 | 14 | 15 | 16 | 18 |
  |---|---|---|---|---|---|---|
  | V-09 hiện nay | 0,0 % | 10,2 % | 26,6 % | 46,5 % | **64,5 %** | 88,7 % |
  | Luật SEC 4.1 (QA mô phỏng) | 0,0 % | 10,2 % | 9,7 % | 9,9 % | 10,2 % | 10,3 % |

- **Kết quả mong đợi** (SEC 4.1–4.3):
  - Luật riêng cho ô mã tham chiếu (`bankReference` ở `executeRefund` và ở mọi đường `PaymentCreate` qua `recordInTx`). BE đặt tên hàm, ví dụ `isCardNumberReference`, cạnh `containsCardNumber`:
    1. giá trị đã qua mẫu `^[A-Za-z0-9./_-]{1,64}$` và đã bỏ khoảng trắng;
    2. bỏ `.` `/` `_` `-`;
    3. **toàn bộ** là 13–19 chữ số **và** qua Luhn → 422 `CARD_NUMBER_DETECTED`, `field` = `bankReference`;
    4. còn lại thì nhận. Không cộng `looksLikeCard`.
  - Mọi ô chữ tự do (ghi chú, lý do…) giữ nguyên `containsCardNumber`.
  - Không lưu, không log giá trị bị chặn. Thân 422 không lặp lại giá trị.
  - Desk: câu riêng cho 422 ở ô mã, ở hộp chi hoàn và hộp ghi khoản thu. Không gợi ý để trống. UXD đã viết khóa `pay.bank_reference_card_like` (`rounds/round-05/outputs/UXD/copy-v1.0.5.md` bản 1.8, mục 9.8; decision-log 07/11, commit `dcfca8b1`): VI "Mã này trông giống số thẻ thanh toán nên Desk không lưu. Nhập 8 chữ số cuối của mã giao dịch." FE gắn khóa này ở nhánh `r5-fe-bankref`.
  - Rủi ro còn lại SEC đã chấp nhận: mã toàn số 13–19 chữ số vẫn bị chặn nhầm khoảng 10 % (xác suất Luhn); số thẻ có chữ đứng trước sẽ lọt.
- **Cách làm tạm (tới khi bản sửa lên):** MGR/OWN gặp lỗi số thẻ ở ô mã chuyển khoản thì **nhập 8 chữ số cuối của mã giao dịch**.
  - Câu này ORC chốt 07/11 cho khớp chữ UXD trên Desk (`dcfca8b1`). Lấy chữ số, không lấy ký tự, để hai lần nhập cùng một mã luôn ra cùng giá trị dù người gõ có dấu gạch hay chấm (chặn trùng S4).
  - 8 chữ số không bao giờ là số thẻ, vẫn đủ để tìm trên sao kê.
  - Trên production, câu báo dưới ô mã hiện nay là câu của ô ghi chú ("Ô ghi chú có dãy số giống số thẻ thanh toán…"). Người dùng cứ làm theo cách này, không theo câu đó.
  - Không để trống (máy chủ không cho), không tự đổi sang mã khác.
  - ORC báo INV cách này trước khi v1.0.5 lên (SEC 4.4).
- **Ca hồi quy** (BE viết ở `r5-v09-reference`, QA duyệt; theo SEC 4.3; chạy cho cả `recordPayment` và `executeRefund`):
  - (a) `4111111111111111`, `4111-1111-1111-1111`, `4111.1111.1111.1111`, `4111_1111_1111_1111` → 422 `CARD_NUMBER_DETECTED`, `field` = `bankReference`; không có dòng khoản thu hay lệnh chi; thân lỗi không chứa `1111`;
  - (b) `FT26110700000000` (chữ kèm 14 chữ số, một cửa sổ qua Luhn) → 201;
  - (c) `2026110700000000` và `26110700000004` (cả chuỗi không qua Luhn, một cửa sổ bên trong qua) → 201. **Hai ca này đỏ trên mã hiện nay**;
  - (d) 12 chữ số `202611070001` → 201; 8 chữ số cuối của một mã bị chặn → 201;
  - (e) 16 chữ số qua Luhn cả chuỗi, ví dụ `1234567812345670` → 422 (rủi ro SEC đã chấp nhận);
  - (f) ô ghi chú chứa `4111 1111 1111 1111` → vẫn 422 (luật chung không đổi);
  - (g) hồi quy: các ca `bankReference` hiện có ở `test/integration/payments-s3.test.ts` (`FT26290001`…) vẫn xanh.
- **Ca xác nhận trên staging v1.0.5** (QA, sau khi bản sửa lên staging; không làm trên production):
  - trên một yêu cầu hoàn DS-E đã duyệt: mã `4111111111111111` → 422; mã `2026110700000000` → 201 và lệnh chi ghi đúng mã đó;
  - Desk hiện câu mới của UXD ở ô Mã giao dịch khi bị chặn.
- **Bằng chứng:**
  - Đọc mã: các dòng nêu ở "Chỗ lỗi trong mã".
  - Chạy cục bộ 07/11 (QA): một script `tsx` trong scratchpad, ngoài repo.
    - Gọi thẳng `RefundsService.executeTransfer` của repo với phụ thuộc giả và `tx` rỗng. Kiểm số thẻ (dòng 673) chạy trước mọi lệnh DB (dòng 681). Vì vậy 422 ở bảng trên là đúng hành vi máy chủ; "qua" nghĩa là lệnh đã tới bước DB (lỗi `tx` rỗng, đúng như dự kiến).
    - Cột "Luật SEC 4.1" là hàm QA tự viết theo mô tả của SEC để so sánh, không phải mã repo.
    - Tỉ lệ ngẫu nhiên dùng bộ sinh số có hạt cố định, 20.000 mẫu mỗi độ dài.
  - Câu trên Desk và các bước 1, 4 suy ra từ mã. QA chưa chạy trên Desk hay stack có DB.
  - Mọi mã trong mục này là chuỗi ví dụ hoặc số thẻ thử công khai, không phải mã giao dịch hay số thẻ thật.
- **Ghi chú test lại:** 16/11, QA, staging `sha-32c9bd2def9a` (CI `43805583212`), 16/11 13:35–13:58, `rounds/round-05/qa/v1.0.5-fb010-staging.md` mục L2.3. Yêu cầu hoàn 100.000 trên OTM-00403, OWN duyệt và chi, có step-up và chứng từ:
  - `executeRefund`: (a) `4111111111111111`, `4111-1111-1111-1111`, `4111.1111.1111.1111` → 422 `CARD_NUMBER_DETECTED` `field = bankReference`, thân lỗi không có `1111`;
  - (e) `1234567812345670` → 422;
  - (c) `2026110700000000` → **201** PT-000513, lệnh chi ghi đúng mã;
  - `recordPayment` chuyển khoản: (a) → 422; (b) `FT26110700000000` và (c) `26110700000004` → 201.
  - Máy chủ đạt cả hai đường. Câu Desk ở ô Mã giao dịch (FE #130, có trong bản cắt) chưa kiểm UI.
  - Trạng thái **Đã sửa, chờ QA**. Đóng khi kiểm xong câu Desk.

### BUG-R5-007 – Desk, màn Tham số: lưu giá trị sai dạng thì câu báo hiện nguyên "{min}" và "{max}"

- **Mức:** P2. Trạng thái: **Mới**.
  - Máy chủ chặn đúng, không ghi gì, không sai tiền (BUG-R5-003/004 đã đóng).
  - Nhưng người sửa tham số (OWN/MGR) chỉ thấy "Giá trị phải từ {min} đến {max}.": không có số và không nói dạng đúng. Họ không tự sửa được giá trị và sẽ thử lại hay gọi đội.
  - Không xếp P1: không chặn luồng nào khác, giá trị đang chạy giữ nguyên. Không xếp P3: release notes v1.0.5 đang hứa ngược lại ("Desk từ chối, nói rõ dạng đúng"), và đây là đường chính để INV chỉnh tham số theo bảng giá 01/11.
- **Vai chịu trách nhiệm:**
  - FE: V5-21, PR #166 "FE Gói 2 Desk V5-21 + V5-25 câu Desk (parameters)", còn mở. UXD đã có chữ ở `rounds/round-05/outputs/UXD/copy-v1.0.5.md` mục 2.3: `error.PARAM_OUT_OF_RANGE_SHAPE`, `_MIN`, `_MAX`, `_GROUPS`, `params.err_json`.
  - PO: sửa dòng "Tham số ở tối thiểu và đêm cuối tuần" trong `product/docs/release-notes.md` (v1.0.5) nếu cắt tag mà không có #166.
- **Môi trường:**
  - Desk staging `sha-32c9bd2def9a` (= `main` @ `32c9bd2d`, bản cắt v1.0.5 theo phạm vi A, decision-log 16/11), Chromium headless 1440 × 1000, `qa.mgr`;
  - 16/11 13:52.
  - Có từ v1.0.4 với các khóa trả `extras` rỗng (UXD 2.3), nhưng tới v1.0.5 mới là đường chính của `min_stay`, `damage_catalog`, `weekend_nights`. Ở v1.0.4, máy chủ nhận giá trị sai nên không có 422.
- **Liên quan:** BUG-R5-003, BUG-R5-004 (V5-25); V5-21; plan R5 mục 4a T20 ("câu V5-25 đi trong V5-21", bắt buộc); `apps/admin-web/src/pages/ParamDialog.tsx` dòng 161–162 (`PARAM_OUT_OF_RANGE` → `problemView`); `app/problem.ts` nhánh `PARAM_OUT_OF_RANGE` chỉ có 2 câu.
- **Tiền điều kiện:** Desk staging v1.0.5; tài khoản `qa.mgr`; không đụng giá trị hôm nay.
- **Các bước tái hiện:**
  1. `qa.mgr` mở **Tham số quy tắc**, tìm dòng `min_stay` (BR-113), bấm **Sửa**.
  2. Ô **Giá trị (JSON)** gõ `2`. Hiệu lực từ 01/03/2027. Lý do "QA kiểm câu báo lỗi". Bấm **Lưu thay đổi**.
  3. Làm lại với `damage_catalog` (BR-512), giá trị `[null]`.
- **Kết quả thực tế:**
  - Cả hai lần, `PUT …/parameters/<key>` → 422 `PARAM_OUT_OF_RANGE`, `errors` có trường và mã, `extras` không có `min`/`max`/`allowed`.
  - Dưới ô giá trị, Desk hiện "Giá trị phải từ {min} đến {max}." đúng nguyên chữ. Không lưu gì, lịch sử không đổi.
- **Kết quả mong đợi:**
  - Theo UXD 2.3: `extras` rỗng → `error.PARAM_OUT_OF_RANGE_SHAPE` ("Giá trị này chưa đúng dạng, hoặc chưa khớp với tham số đi kèm.").
  - Có `errors[].field` thì chỉ đúng phần tử (ví dụ `value[0]`).
  - Không bao giờ hiện `{min}`/`{max}` nguyên chữ.
- **Bằng chứng:**
  - Ảnh `rounds/round-05/qa/stg-img/bug-r5-007-min-stay-1440.png`. QA đã kiểm che: chỉ có màn Tham số, không có dữ liệu khách.
  - Phản hồi mạng: 2 × `422 min_stay` / `422 damage_catalog`.
- **Ca kiểm lại:** 6 dạng `extras` của UXD 2.3 (`{allowed}`, `{min,max}`, `{max}`, `{min}`, `{}`, `{allowed,min,max}`) trên Desk, VI và EN. Riêng `min_stay` = `2`, `damage_catalog` = `[null]`, `weekend_nights` = `["FRI","XYZ"]`.
- **Ghi chú test lại:** chưa có.

### BUG-R5-008 – Chỉ số đồng hồ: ghi lùi ngày đọc thì lách được luật "đọc trễ cần lễ tân trưởng và lý do"

- **Mức:** P2. Trạng thái: **Đóng 18/11**.
  - Kiểm soát INV/ARC chốt 17–18/11 (hợp đồng 11.2: đọc sau cửa sổ chỉ FDL+, bắt buộc `lateReason`, cảnh báo `READING_LATE` trên nháp) chỉ xét **ngày đọc do người nhập khai**, không xét ngày nhập thật.
  - FD nhập trễ bao nhiêu ngày cũng được, miễn khai ngày đọc nằm trong cửa sổ. Phiếu không có cảnh báo, OWN không thấy là nhập trễ.
  - Áp cho mọi loại lần đọc có cửa sổ: `checkin`, `room_change_*`, `period_start`, `period_end`.
  - Không xếp P1: không sai tiền tự động; audit vẫn có `createdAt`.
  - Không xếp P3: đây là kiểm soát chống nhập số cũ/số đoán mà INV yêu cầu, và chỉ số đầu kỳ quyết định hao hụt không tính khách.
- **Vai chịu trách nhiệm:** BE (`meter-readings.service.ts` `recordMeterReading`, hàm `gate`), ARC chốt luật. FE: hộp "Chỉ số nhận phòng" cho sửa ngày nhận phòng, nên lỗi lộ ngay trên Desk.
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. `qa.fd`, `qa.fdl`. Đơn OTM-00385 (căn 203, đến 05/11, dữ liệu OPS drill giả).
- **Các bước tái hiện:**
  1. Đơn dài hạn đang ở, ngày đến D = 05/11, chưa có lần đọc `checkin`. Hôm nay 18/11 (quá D + 1 + `lateMaxDays` 10).
  2. `qa.fd` tải ảnh `purpose=meter` của đơn, gửi `POST …/reservations/{id}/meter-readings` với `{kind:"checkin", readOn:"2026-11-16", …}` → 422 `READING_OUT_OF_WINDOW` kèm `lateUntil` 16/11, `lateNeedsRole front_desk_lead`. Đúng.
  3. Gửi lại y hệt nhưng `readOn: "2026-11-05"`.
- **Kết quả thực tế:** 201, `late=false`, `lateReason=null`, không cần FDL. `createdAt` 2026-11-18T07:53:38Z. QA đã hủy lần đọc này.
- **Kết quả mong đợi:**
  - Cửa sổ và hạn ghi trễ xét theo **ngày nghiệp vụ lúc nhập** (`pc.today`), không chỉ theo `readOn`. Nhập sau `windowTo` thì là ghi trễ dù `readOn` khai ngày nào: FD → 422 kèm `lateUntil`; FDL+ có `lateReason` → lưu, `late=true`, cảnh báo `READING_LATE`.
  - Hoặc ARC chốt cách khác (ví dụ `readOn` không được sớm hơn hôm nay quá `daysAfter`).
- **Bằng chứng:** QA script `stg012/m2.mjs` (scratchpad): các bước c, d, e, g; requestId 422 ở bước c: `065781a9-7210-475e-b39d-54bb568dc143`.
- **Ca kiểm lại:** (a) nhập hôm nay, `readOn` trong cửa sổ đã qua → FD 422 / FDL có lý do 201 `late=true`; (b) nhập trong cửa sổ, `readOn` trong cửa sổ → FD 201; (c) `period_end` nhập ngày 05 tháng sau với `readOn` ngày cuối tháng → như (a); (d) hộp nhập trên Desk báo đúng câu ghi trễ.
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, BE #194) – **Đạt → Đóng.**
  - Cùng đơn OTM-00385 (không còn lần đọc nhận phòng sống), nhập ngày 18/11.
  - FD với `readOn` 05/11 và 06/11 (trong cửa sổ cũ) → 422 `READING_OUT_OF_WINDOW`, không có `lateUntil`. Requestid `6adba831-9b0f-462c-9c8a-7b567cdf26f3`.
  - FDL **có lý do**, `readOn` 05/11 và 16/11 → cùng 422, vì ngày nhập đã qua `lateUntil` 16/11.
  - `readOn` 19/11 → 422 `DATE_INVALID`. Không lần đọc nào được ghi.
  - Hồi quy: FD nhập trong cửa sổ, `readOn` = hôm nay (OTM-00408, nhập lại sau khi hủy) → 201, `late=false`.
  - Desk hiện đúng câu "Đã quá hạn ghi trễ cho ngày đọc này (hạn chốt 06/11/2026). Vui lòng báo quản lý để xử lý."
  - Chưa kiểm được ca dương "nhập trong (windowTo, lateUntil] → FDL+ có lý do 201 `late`": trên staging không có đơn nào đang ở trong khoảng đó. Ca này có trong test BE của #194. Chạy lại ở lượt 30/11–01/12.

### BUG-R5-009 – Desk "Chốt công tơ": giữa tháng báo không có căn dài hạn, ẩn nút nhập chỉ số nhận phòng

- **Mức:** P2. Trạng thái: **Đóng 18/11**.
  - Hôm nay có 3 căn dài hạn đang ở, nhưng màn báo trống.
  - Đây là chỗ duy nhất có nút "Nhập chỉ số nhận phòng". Cửa sổ của lần đọc này chỉ ngày đến + 1 (sau đó phải nhờ lễ tân trưởng ghi trễ, hoặc lỡ luôn).
  - Không xếp P1: có đường vòng là đổi "Tháng chốt" sang tháng hiện tại.
- **Vai chịu trách nhiệm:** FE (`pages/longstay/MetersPage.tsx`, `readingMonthOn` trong `app/statements.ts`). UXD chốt câu trống và tháng mặc định.
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. `qa.fd`, Chromium 1440 px.
- **Các bước tái hiện:**
  1. Có đơn dài hạn nhận phòng hôm nay 18/11 (OTM-00408, OTM-00409).
  2. `qa.fd` mở menu **Chốt công tơ**.
- **Kết quả thực tế:** "Tháng chốt" = 10/2026; màn hiện "Không có căn dài hạn nào đang ở – Khi có khách dài hạn nhận phòng, căn sẽ hiện ở đây để chốt chỉ số." Đổi sang 11/2026 thì mới có 3 hàng (203, 103, 402) và nút "Nhập chỉ số nhận phòng" ở 402.
- **Nguyên nhân (đọc code):**
  - `readingMonthOn(today)` trả tháng trước cho mọi ngày trừ ngày cuối tháng.
  - Trang gọi `listBillingCandidates(month + 1)`. Ứng viên tháng 11 có `rooms: []` (kỳ điện nước 10/2026 không có căn nào), nên trang báo trống.
- **Kết quả mong đợi:**
  - Có đơn dài hạn cần lần đọc nhận phòng / đổi căn trong tháng hiện tại thì màn phải cho thấy: mặc định tháng hiện tại khi không ở cửa sổ cuối tháng (ngày 02 → ngày áp cuối), hoặc có khối riêng "Chỉ số nhận phòng cần nhập".
  - Câu trống không được nói "không có căn dài hạn" khi có.
- **Bằng chứng:** `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/meters-0.png` (mặc định 10/2026, trống), `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/meters-nov.png` (11/2026). Ảnh có tên rút gọn khách giả, không commit.
- **Ca kiểm lại:** ngày 02–29 tháng M: thấy căn có `openingKind=checkin` cần nhập; ngày cuối tháng và ngày 01: mặc định tháng chốt như hiện tại; không có đơn dài hạn: câu trống cũ.
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, FE #195) – **Đạt → Đóng.**
  - Mở "Chốt công tơ" ngày 18/11 → mặc định **11/2026**, hiện 3 căn. Đầu bảng có "Nhập cuối kỳ từ ngày 30/11/2026."; mỗi hàng có chip "Chưa tới kỳ chốt" thay ô nhập. Căn 203 có nút "Nhập chỉ số nhận phòng".
  - Xem 12/2026: khối "Chỉ số nhận phòng cần nhập – 11/2026" (203). Căn 103, 402 mở kỳ bằng `period_start` có **một dòng** "Chưa có đầu kỳ 12/2026. Nhập ở tháng 11/2026." kèm nút "Mở tháng 11/2026". Bấm nút → tháng 11/2026.
  - Xem 10/2026: "Tháng 10/2026 không có căn dài hạn nào cần chốt", vẫn có khối chỉ số nhận phòng của tháng hiện tại.
  - Ảnh (scratchpad): `stg012/shots2/meters-default.png`, `meters-dec.png`.

### BUG-R5-010 – Phiếu tháng: thiếu `totals.unreconciledVnd` trong phản hồi

- **Mức:** P3. Trạng thái: **Đóng 18/11**.
  - Desk hiện chưa đọc trường này, nên chưa sai gì trên màn hình.
  - Nhưng hợp đồng (11.3) và OpenAPI 0.3.14-draft có trường này; BE-190-08 ghi Done. Lễ tân và OWN cần biết phần đã "thu" qua VietQR mà ngân hàng chưa xác nhận.
- **Vai chịu trách nhiệm:** BE (có thể bộ tuần tự hóa phản hồi bỏ thuộc tính khai bằng `allOf` trong `BillingPeriodTotals`).
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. `qa.fd`.
- **Các bước tái hiện:**
  1. Phiếu TT-2611-103-R1: ghi thu tiền mặt 1.000.000, rồi VietQR 2.900.000 (`reconciliation pending`).
  2. `GET …/billing-periods/{id}`, `GET …/billing-periods?month=2026-11`, và phản hồi của `recordBillingPeriodPayment`.
- **Kết quả thực tế:** `totals` = `netVnd, vatVnd, roundingVnd, totalVnd, paidVnd, balanceVnd, disputed`, **không có** `unreconciledVnd`. Tương tự TT-2611-402 (VietQR 1.000.000 pending).
- **Kết quả mong đợi:** `unreconciledVnd` = 2.900.000 (TT-2611-103-R1) và 1.000.000 (TT-2611-402). Code `statements.service.ts` dòng ~1034 có tính trường này.
- **Bằng chứng:** script `stg012/st4.mjs`, `st5.mjs` (scratchpad).
- **Ca kiểm lại:** không có khoản pending → 0; có pending → đúng tổng; đảo khoản pending → trừ lại; `disputed` → vẫn tính.
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, BE #194) – **Đạt → Đóng.** `GET` phiếu TT-2611-103-R1 → `unreconciledVnd` 2.900.000; TT-2611-402 → 1.000.000; `disputed: false`. Danh sách phiếu không đổi hình dạng.

### BUG-R5-011 – Trang in phiếu tháng: xem trước A5 trên màn hình, bảng dòng lấn lề phải

- **Mức:** P3. Trạng thái: **Đóng 18/11**. Chỉ ở bản xem trên màn hình; PDF A5/A4 in đúng một trang, không lấn.
- **Vai chịu trách nhiệm:** FE (`StatementPrintPage.tsx`, `print.css`).
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. `qa.fd`, Chromium 1280 × 900, `/print/statements/{id}` của TT-2611-402.
- **Các bước tái hiện:** mở trang in (A5 mặc định), xem trên màn hình.
- **Kết quả thực tế:** đầu trang, tổng và khối QR canh lề phải ở khoảng x = 888 px. Bảng dòng (cột "Amount / Thành tiền", "4.901.000", "−10.500") kéo tới khoảng x = 928 px, lấn ra ngoài lề nội dung tờ.
- **Kết quả mong đợi:** bảng nằm trong lề nội dung như bản in.
- **Bằng chứng:** `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/print-Bnov-screen.png` (màn hình), `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/print-Bnov-A5.pdf.png` (PDF đúng). Ảnh có tên khách giả, không commit.
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, FE #195) – **Đạt → Đóng.**
  - TT-2611-402 xem A5 ở 1280 px: bảng dòng kết thúc ở x = 888 px, đúng lề nội dung (lượt 1: khoảng 928).
  - PDF A5 và A4 mỗi khổ 1 trang (TT-2611-402, TT-2611-203-R1).
  - Thêm ca giả phía trình duyệt (chặn phản hồi `print`, không ghi gì lên server): 10 dòng nhãn dài 3 hàng → tự sang A4, thanh công cụ báo "Đã chuyển sang A4 để vừa một trang" và "Phiếu dài hơn một trang – kiểm lại trước khi in" (UXD 195-01). Không cắt chữ.
  - Ảnh: `stg012/shots2/402-fake-unknown-screen.png`, `402-fake-long-screen.png`.

### BUG-R5-012 – Màn Tham số: 3 khóa phiếu tháng hiện JSON thô, sai nhóm

- **Mức:** P3. Trạng thái: **Đóng 18/11**.
  - Server kiểm biên đúng (422 `PARAM_OUT_OF_RANGE`), nên không lưu được giá trị sai.
  - Nhưng OWN phải đọc và sửa JSON (`{"waterVndPerM3":25000,"electricityVndPerKwh":4000}`, `monthly_statement_rules` dài). Ba khóa lại nằm ở nhóm "FOC, hoa hồng, phí kênh", khó tìm khi kế toán trả lời về VAT.
- **Vai chịu trách nhiệm:** FE (`paramCatalog.ts`: `group: 'money', unit: 'none'`) + UXD (cách hiện: "Điện 4.000 đ/kWh · Nước 25.000 đ/m³ (chưa VAT)", "VAT điện 8 % · nước 5 %").
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. `qa.owner`, `/settings/parameters`.
- **Kết quả mong đợi:** giá trị đọc được như các tham số khác; nhóm riêng "Phiếu tháng dài hạn" hoặc nhóm tiền phù hợp.
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, FE #195) – **Đạt → Đóng.**
  - Nhóm mới "Dài hạn – phiếu tháng" có 3 khóa. Giá trị đọc thành câu, không còn JSON:
    - "Điện 4.000 đ/kWh · Nước 25.000 đ/m³";
    - "VAT điện 8% · nước 5%";
    - "tiền thuê thu trước · hạn thanh toán ngày 5 · làm tròn xuống 1.000 đ · tháng lẻ thu khi nhận phòng · chốt công tơ 0 ngày trước – 1 ngày sau cuối tháng, ghi trễ tối đa 10 ngày".
  - Hộp sửa theo từng ô:
    - VAT: chọn 0/5/8/10%;
    - quy tắc: ô chọn và ô số có "Từ … đến …".
  - Giá −5 → không gửi lệnh, dưới ô hiện "Từ 1 đến 20.000".
  - Giá 4.200, hiệu lực 01/03/2027 → `PUT` đúng dạng `{electricityVndPerKwh:4200, waterVndPerM3:25000}`, bảng hiện lịch "từ 01/03". QA đã hủy lịch (204).

### BUG-R5-013 – Phiếu tháng nhận phòng in kỳ "Điện nước, dịch vụ" của tháng trước ngày đến

- **Mức:** P3. Trạng thái: **Đóng 18/11**. Không sai tiền (không có dòng nào trong kỳ đó), chỉ làm khách thắc mắc.
- **Vai chịu trách nhiệm:** DOM/UXD chốt cách hiện. Sau đó BE (`utilityPeriod` / `servicePeriod` cắt theo ngày đến, hoặc null) hoặc FE (ẩn ô khi không có dòng điện nước, dịch vụ).
- **Môi trường:** Desk staging sau CI `44256601452` (`main` @ `f871ab1e`, BE #190 + FE #189), 18/11/2026 14:45–15:05. TT-2611-402, TT-2611-103-R1 (khách đến 18/11).
- **Kết quả thực tế:** ô "Utilities & services / Điện nước, dịch vụ" in "01 – 31 Oct 2026 · 01/10 – 31/10/2026". API `utilityPeriod` và `servicePeriod` = 01–31/10.
- **Kết quả mong đợi:** phiếu tháng nhận phòng không in kỳ trước ngày đến (ẩn ô, hoặc ghi "—"). Phiếu các tháng sau giữ như hiện tại.
- **Bằng chứng:** `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/print-Bnov-A5.pdf.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/print-Anov2-A5.pdf.png` (tên khách giả, không commit).
- **Ghi chú test lại:** 18/11 lượt 2 (staging `5e98ec5a`, BE #194 + FE #195) – **Đạt → Đóng.**
  - Phiếu tháng nhận phòng mới của OTM-00385 (11/2026): `utilityPeriod` / `servicePeriod` = null ở nháp, sau phát hành (TT-2611-203-R1) và ở `print`. Trang in chỉ có "Kỳ thuê 05 – 30 Nov 2026", không còn ô "Điện nước, dịch vụ".
  - Hồi quy: nháp 12/2026 của OTM-00408 vẫn có kỳ 01–30/11.
  - Phiếu phát hành **trước** bản sửa (TT-2611-402) vẫn in 10/2026, vì kỳ đã lưu lúc phát hành. Đúng thiết kế "phiếu đã phát hành không đổi".
  - QA đã hủy TT-2611-203-R1 (folio OTM-00385 về 0).

### BUG-R5-014 – Nhận phòng bù dời ngày đến: 409 liệt kê cả đêm của chính đơn

- **Mức:** P3. Trạng thái: **Đóng 19/11**. Không sai dữ liệu: 409 đúng, không ghi gì. Lỗi ở nội dung báo lỗi, làm MGR hiểu nhầm.
- **Vai chịu trách nhiệm:** BE.
- **Môi trường:** Desk staging sau CI `44324784155` (`main` @ `93f48941`, BE #197 + FE #196), 19/11/2026 14:03. OTM-00412 (căn 202, ngày đến 09/11, `confirmed`). Căn 202 có OTM-00386 các đêm 06–07/11.
- **Bước:**
  1. MGR (thiết bị tin cậy) gọi `checkInBackdated` cho OTM-00412 với `arrivalDate` 05/11.
- **Kết quả thực tế:** 409 `ROOM_UNAVAILABLE` (đúng). `conflicts` có 2 mục:
  - OTM-00386, đêm 06–07/11 (đúng);
  - căn 202, các đêm từ 09/11 trở đi. Đây là các đêm của chính OTM-00412.
- **Kết quả mong đợi:** `conflicts` chỉ có lượt khác (OTM-00386), như các đường đổi căn / dời ngày khác.
- **Nguyên nhân (đọc code):** `checkin.service.ts` `moveArrival` gọi `occupancy.update(...)` **không** truyền `excludeSegmentIds: [seg.id]`. Các chỗ gọi khác trong `reservations.service.ts` (dòng ~3765, ~4701) và nhánh dời của chính `checkin.service.ts` (dòng ~1306) đều truyền.
- **Đề xuất sửa:** thêm `excludeSegmentIds: [seg.id]` vào lời gọi trong `moveArrival`. Thêm 1 ca test: dời sớm vào đêm bận thì `conflicts` không chứa mã đơn đang nhận phòng.
- **Bằng chứng:** phản hồi 409 trong lượt chạy (script `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/cb.mjs`). Không chụp ảnh.
- **Ghi chú test lại:** 19/11 L4 (staging `4d47af0d`, BE #199) – **Đạt → Đóng.** OTM-00415 (căn 101, đến 18/11): `checkInBackdated` với `arrivalDate` 16/11 → 409 `ROOM_UNAVAILABLE`, `conflicts` chỉ có OTM-00403 (đêm 16/11), không còn đêm của chính đơn. QA đã hủy OTM-00415.


### BUG-R5-015 – MGR thấy nút "Khách đã trả ngoài app" nhưng server trả 403

- **Mức:** P3. Trạng thái: **Đóng 19/11**. Không lách được quyền (server chặn đúng). Chỉ là nút hiện ra rồi báo lỗi.
- **Vai chịu trách nhiệm:** BE (`availableActions` của `BillingPeriod`). FE không đổi: Desk đang hiện nút theo `availableActions`.
- **Môi trường:** như BUG-R5-014. TT-2611-202 của OTM-00412 (nhận phòng bù 19/11).
- **Bước:**
  1. MGR ghi "đã thu ngoài Desk" toàn bộ TT-2611-202 → `paid`.
  2. MGR đảo khoản đó (`reversePayment`) → phiếu về `issued`.
  3. MGR `GET` phiếu: `availableActions` = `record_payment, settle_outside_desk, print, void`.
  4. MGR gọi `settle-outside-desk` 3.000.000, `receivedOn` 10/11.
- **Kết quả thực tế:** bước 4 → 403 `FORBIDDEN_ACTION` "owner only". Đúng luật SEC-BE-197-02: phiếu đã có khoản bị đảo thì chỉ OWN được ghi. Nhưng bước 3 vẫn báo hành động này cho MGR, nên Desk hiện nút. Điều này suy ra từ `goLive.ts` `canSettleOutsideDesk`; QA chưa chụp ảnh trạng thái này.
- **Kết quả mong đợi:** `settle_outside_desk` chỉ có cho MGR khi `assertManagerGoLiveScope` cho qua:
  - đơn có `checkin_backdated_on` và kỳ thuê chứa ngày đến;
  - không có khoản bị đảo;
  - không có khoản thu thật sau ngày nhập bù;
  - còn phần thuê chưa thu.

  OWN thấy như hiện nay.
- **Đề xuất sửa:** tính `availableActions` cho MGR bằng cùng hàm điều kiện. ARC 197-02 cũng đã nêu "giảm 403 thừa". Thêm 1 ca test.
- **Bằng chứng:** phản hồi API trong lượt chạy (`/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/bg.mjs`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/so.mjs`).
- **Ghi chú test lại:** 19/11 L4 (staging `4d47af0d`, BE #199 + FE #198) – **Đạt → Đóng.** TT-2611-202 có khoản bị đảo, `partially_paid`: MGR `availableActions` = `record_payment, print`, drawer MGR chỉ có "Ghi đã thu"; OWN vẫn có `settle_outside_desk`; MGR gọi thẳng → 403 "owner only". Băng `od.owner_only` kiểm bằng 403 giả lập (L4.1 ca 6). QA đã ghi lại khoản của OWN, phiếu về `paid`.


### BUG-R5-016 – Hotline trên phiếu in liền một dãy số

- **Mức:** P3. Trạng thái: **Đóng 19/11**. Chữ khách đọc trên chứng từ, không sai số.
- **Vai chịu trách nhiệm:** FE (định dạng khi hiển thị), UXD chốt dạng (ví dụ `+84 900 000 222`, hoặc giữ đúng dạng OWN gõ).
- **Môi trường:** như BUG-R5-014.
- **Bước:**
  1. OWN lưu liên hệ cơ sở với hotline `+84 900 000 222`. Server lưu dạng chuẩn hóa `+84900000222`, đúng §12.3.
  2. Mở trang in TT-2611-202. Mở Tham số → "Xem trước chân phiếu".
- **Kết quả thực tế:** chân phiếu in "Questions? Contact us · Cần hỗ trợ, vui lòng liên hệ +84900000222". Phần xem trước cũng in liền.
- **Kết quả mong đợi:** số hiện theo nhóm, dễ đọc, dễ gọi (UXD chốt). Giá trị lưu vẫn chuẩn hóa để bộ lọc `SENSITIVE_DATA_DETECTED` so khớp.
- **Bằng chứng:** `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots/print-Xnov-screen.png`, `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots3/contact-qa.owner.png`. Địa chỉ, hotline là số thử, tên khách giả; không commit.
- **Ghi chú test lại:** 19/11 L4 (staging `4d47af0d`, FE #198) – **Đạt → Đóng.** Hotline lưu `+84900000222`, hiện "+84 900 000 222" ở "Xem trước chân phiếu" (S24) và chân trang in TT-2611-202, thẻ `.mono` font JetBrains Mono. QA đã trả liên hệ cơ sở về `null`.

### BUG-R5-017 – Bảng giá dọn dài hạn: lần lưu thứ hai trong ngày bị chặn, câu báo không nói lý do

- **Mức:** P2. Trạng thái: **Đóng 20/11**.
  - Không sai tiền ngay: phần căn chưa có giá vẫn ghi 100.000, đúng fallback.
  - Nhưng ngày go-live, OWN làm theo guide 7.1 ("nhập từng căn") thì chỉ lần lưu đầu có hiệu lực. Các căn nhập sau, hoặc một giá gõ nhầm, phải chờ tới hôm sau. Trong thời gian đó, lễ tân phải ghi dòng phần chênh hoặc khách bị tính sai.
  - Desk không nói lý do, nên OWN dễ nghĩ giá nhập sai.
- **Vai chịu trách nhiệm:**
  - PO/OPS: sửa go-live guide 7.1, ghi "nhập đủ 10 căn trong **một** lần lưu; sửa sau đó thì hiệu lực từ ngày mai".
  - FE + UXD: lỗi 422 ở `effectiveFrom` có `detail` "value already effective" thì hiện câu rõ, ví dụ "Hôm nay đã lưu một lần. Chọn ngày hiệu lực từ ngày mai."
  - ARC: chốt có cho bảng này ghi đè trong ngày không. Hiện chỉ `public_booking_requests_enabled` có `sameDayOverride`.
- **Môi trường:** Desk staging `main` @ `8b570d41` (BE #200 + FE #201), ngày nghiệp vụ 19/11/2026, tài khoản `qa.owner`.
- **Bước:**
  1. OWN mở Tham số → "Dài hạn – phiếu tháng" → "Giá dọn thêm khách dài hạn theo căn" → Sửa. Nhập 103, 202 = 150.000; 401, 402 = 200.000; "Hiệu lực từ" hôm nay; ghi lý do; Lưu thay đổi → 200.
  2. Mở lại Sửa (hộp điền sẵn 4 căn). Nhập 302 = 200.000, ghi lý do, Lưu thay đổi.
- **Kết quả thực tế:**
  - Desk gửi `PUT` với 5 căn, `effectiveFrom: 2026-11-19`.
  - Máy chủ trả 422 `VALIDATION_FAILED`, `errors[].field` = `effectiveFrom`, `detail` "value already effective – add a row with a later effectiveFrom".
  - Desk hiện "Giá trị này chưa hợp lệ – kiểm tra lại." dưới "Hiệu lực từ". Bảng không đổi; căn 302 vẫn 100.000 tới hết ngày.
- **Kết quả mong đợi:** một trong hai cách, ARC chốt.
  - (a) Bảng này cho OWN/MGR sửa trong ngày, như công tắc khẩn, có audit giá cũ. Yêu cầu khách đã gửi vẫn giữ giá đã chụp.
  - (b) Giữ luật một dòng mỗi ngày. Khi đó Desk nói rõ lý do và gợi ý ngày mai, còn guide 7.1 dặn nhập đủ trong một lần.
- **Bằng chứng:** `/private/tmp/claude-501/-Users-anhvh-Desktop-hotel-app/36df3adc-c586-471c-a039-340d2b696728/scratchpad/stg012/shots3/L5-second-save.png`. Mã: `services/api/src/modules/platform/public/parameter.service.ts` (dòng ~289–296, `sameDayOverride` chỉ cho công tắc khẩn). Không commit ảnh.
- **Ghi chú:** QA dọn bảng về `{}` bằng một dòng hiệu lực từ 20/11, vì cũng không trả về `{}` trong ngày được (`fb-inv-012-staging.md` L5.2).
- **Ghi chú test lại:** 20/11 L6 (staging `b250cd37`, BE #203 + FE #202). **Đạt → Đóng.**
  - OWN lưu bảng 3 lần trong ngày, hiệu lực hôm nay; lần nào cũng 200 và toast "Đã lưu …, áp dụng ngay." / "Saved …, in force now.". MGR cũng lưu được.
  - Lịch sử chỉ có một dòng 20/11. Audit có `before.value` và `sameDayOverride: true`.
  - Giá mới vào danh mục phí và web khách ngay. Yêu cầu gửi trước lúc đổi giữ 160.000 và được ghi folio đúng 160.000.
  - Khóa khác (`weekend_uplift_pct`) lưu lần 2 → 422 `effectiveFrom: ALREADY_IN_FORCE`. Desk hiện câu mới và nút "Chọn ngày mai" / "Use tomorrow's date"; bấm nút thì ngày thành 21/11.
  - Go-live guide 7.1 đã sửa ("nhập đủ cả 10 căn", "sửa lại trong ngày được").

### BUG-R5-018 – Bấm lại menu khi trang đang tải sinh mục lịch sử trùng (react-router 7)

- **Mức:** P3. Trạng thái: **Mới**.
  - Không sai dữ liệu. Nhưng lễ tân trên mạng yếu hay bấm lại khi màn hình đứng (FB-R5-ARC-BE-01). Sau đó nút Back phải bấm 2–3 lần mới rời trang, dễ tưởng Back hỏng.
- **Vai chịu trách nhiệm:** FE. ARC xem cùng FB-R5-ARC-BE-01 (chỉ báo đang tải / preload chunk).
- **Môi trường:** Desk staging `main` @ `2a0aab41` (react-router-dom 7.18.7), Chromium, giả lập Slow 4G (1,44 Mbps, RTT 562,5 ms), cache lạnh, `qa.owner`.
- **Bước:**
  1. Mở `/overview`, chờ tải xong.
  2. Bấm "Sơ đồ phòng" 3 lần, cách nhau 250 ms (chunk Rack cần khoảng 1,2 s để tải).
  3. Chờ trang hiện, rồi bấm Back của trình duyệt.
- **Kết quả thực tế:** `history.length` tăng 3 (2 → 5). Back lần 1 và lần 2 vẫn ở `/rack`; lần 3 mới về `/overview`.
- **Kết quả mong đợi:** bấm lại cùng mục chỉ thay mục hiện tại (`replace`), như khi không throttle. Không throttle thì `history.length` chỉ tăng 1 và Back 1 lần về `/overview`.
- **Nguyên nhân (QA suy luận, FE xác nhận):**
  - `NavLink`/`Link` chỉ tự `replace` khi đích trùng `location` hiện tại.
  - v7 bọc cập nhật location trong `startTransition`. Trong lúc chunk đang tải, `location` của React vẫn là trang cũ, nên các lần bấm sau đều `push`.
  - Phím `R` (`AppShell.tsx:109`) gọi `navigate(rack.path)`, luôn `push`, kể cả khi đang ở `/rack`. Phần này có từ trước v7.
- **Đề xuất:**
  - Phím `R` và NavLink so với `window.location.pathname` (hoặc đích đang chờ), rồi `replace` khi trùng.
  - Hoặc làm FB-R5-ARC-BE-01 (chặn bấm lại khi đang chuyển trang).
- **Bằng chứng:** `fb-inv-014-staging.md` K1.2 và K1.5. Script và ảnh ở scratchpad QA, không commit.

### BUG-R5-019 – Test API chập chờn: BUG-R2-036 / BR-609-01 (xóa ảnh khi tick đúng mốc +24 h)

- **Mức:** P3. Trạng thái: **Mới**. Không ảnh hưởng sản phẩm, nhưng làm đỏ CI ngẫu nhiên và che lỗi thật.
- **Vai chịu trách nhiệm:** BE (test `services/api/test/integration/registration-flow.test.ts`).
- **Môi trường:** CI `47971002278` (PR FB-INV-014, `065dcb9e`), lượt 1, job `format · lint · audit · test · build`. Lượt 2 cùng commit đạt.
- **Kết quả thực tế:** `registration-flow.test.ts:688` – `expect(at.t01Images).toBeGreaterThanOrEqual(1)` trượt: "expected 0 to be greater than or equal to 1" (304 ms). Cả lượt: 1 trượt / 5.325 đạt.
- **Kết quả mong đợi:** tick lúc `2026-10-16T02:00:00Z` (đúng xác nhận + 24 h) luôn xóa ảnh bị từ chối.
- **Nguyên nhân (QA đoán, BE kiểm):**
  - Test đặt `confirmedAt = T0` cho `consent_record`, nhưng `mark-confirmed` lấy giờ từ đồng hồ của app.
  - Nếu đồng hồ giả trôi vài ms trước lúc xác nhận, mốc "+24 h" nằm sau `02:00:00.000`. Tick đúng phút đó khi ấy chưa tới hạn, nên `t01Images` = 0.
  - Đề xuất: đọc `confirmed_at` thật từ DB rồi tick tại `confirmed_at + 24 h`, hoặc tick sau mốc 1 giây. Kèm một ca biên đúng ms nếu luật yêu cầu "≥".
- **Bằng chứng:** log job CI lượt 1 (GitHub Actions), dòng `FAIL test/integration/registration-flow.test.ts > … BUG-R2-036`.

### BUG-R5-020 – Tệp events ghi cả lượt chuyển hướng HTTP→HTTPS (P2, FB-INV-014)
- **Phát hiện:** ORC, S6 sáng 09/12. Lượt cộng ngày 08/12 chạy lúc 00:16, thoát 1 (`bad_line 5`) và gửi cảnh báo.
- **Hiện tượng:** `events.log` có các dòng `GET /` trả 308, `HTTP/1.1`, host `ottimo.vn`, không query, ở nhiều giờ khác nhau. Có vẻ đó là lượt chuyển hướng tự động từ cổng 80 sang HTTPS. Đặc tả chỉ cho tệp này nhận tín hiệu `/e/1/…` hợp lệ.
- **Mức độ:** không lộ dữ liệu. Dòng chỉ có các khóa đã lọc (`request{proto, method, host, uri}`, `ts` cắt tới giờ), không IP, không header. Số đếm vẫn đúng vì script loại các dòng này. Nhưng mỗi đêm script thoát 1 và gửi cảnh báo, che mất lỗi thật.
- **Hướng sửa (OPS, SEC review):** cho lượt chuyển hướng cổng 80 ghi vào logger `main` hoặc không ghi (`log_name`/`log_skip` cho site `http://`). Thêm ca vào `infra/ci/check-caddy-landing.sh`: GET `http://` → 308, tệp events không thêm dòng.
- **Nguyên nhân thật (OPS 09/12, tái hiện bằng Docker từ Caddyfile thật, caddy 2.11.7 như image CI):** Caddy gán logger theo **tên host, không theo cổng** (`logs.logger_names`: `ottimo.vn → [main, events]`). Lượt chuyển hướng HTTP→HTTPS **tự động** trên :80 do Caddy tự sinh (server :80 riêng) không đi qua `log_name main` của site HTTPS, nên được ghi vào **cả hai** logger của host: một dòng ở stdout (`main`, IP /24) và một dòng trong tệp `events`. Mọi đường dẫn bị ảnh hưởng (query bị cắt đúng như bộ lọc). Các `redir` 301 trong site HTTPS (`/en`, `/en/…`, `/book/`, `/vi/book/`) và site www **không** bị: chúng chạy sau `log_name main` hoặc ở host khác. Bản Caddyfile cũ chạy trong check mới cho đúng hiện tượng: 4 dòng 308 vào tệp events, `aggregate.jq` báo `bad_line 4`.
- **Cách sửa (`infra/caddy/Caddyfile.landing`):** viết rõ site `http://{$LANDING_HOST}` thay cho chuyển hướng tự động: `log main` (cùng bộ lọc) + `log_name main` + `redir https://{$LANDING_HOST}{uri} 308`. Có site `http://` riêng thì Caddy không sinh chuyển hướng tự động cho host đó; server :80 chỉ có logger `main`, nên tệp `events` không thể nhận dòng nào từ :80. Trả lời giữ nguyên (308, cùng path và query); ACME HTTP-01 vẫn được trả trước. Log `main` giữ nguyên (stdout, IP /24, query `?[q]`). Regex/allowlist, `landing_events_on/off` và kiểm tra route của `deploy-landing.sh` (ARC 209-04/11, một `log_name events`) không đổi. Khác biệt nhỏ: dòng 308 của `http://www…` giờ ghi bằng logger mặc định `http.log.access` (cùng bộ lọc, stdout), trước là `log0`.
- **Ca kiểm mới (`infra/ci/check-caddy-landing.sh` mục 5b, container "on" mở thêm :80):** đúng ca 08/12 (`GET /`, HTTP/1.1, Host không cổng, không query) → 308; `http://…/` → 308; `http://…/rooms?utm_source=x` → 308; POST tín hiệu hợp lệ qua `http://` → 308; `http://www…/` → 308; `https://www…/rooms` → 301; `redir` `/en`, `/en/rooms`, `/book/`, `/vi/book/` → 301. Sau mỗi ca tệp events không thêm dòng; dòng 308 nằm ở stdout logger `main`, IP /24, không query. Check đỏ trên Caddyfile cũ (6 FAIL), xanh trên bản sửa (143 ok).
- **Trạng thái:** Closed – PR #214 (SEC ĐẠT), cài staging 11:3x và production 12:00 ngày 09/12, kiểm đạt. Cài production: `rounds/round-05/outputs/OPS/report.md` §23.11.
