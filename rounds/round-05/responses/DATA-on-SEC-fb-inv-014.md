# DATA – Phản hồi review SEC đặc tả FB-INV-014

- Người trả lời: DATA. Ngày: 08/12/2026. Round 5 – bước Phản hồi & sửa.
- Review: `rounds/round-05/reviews/SEC-on-fb-inv-014-spec.md` (ĐẠT CÓ ĐIỀU KIỆN, 0 Blocker, 3 Major, 4 Minor, 3 Suggestion).
- Đã sửa:
  - `product/infra/server/guest-demographics-monthly.sql`;
  - `rounds/round-05/fb-inv-014/DATA-spec.md` (đầu tệp, A3, A5, B1, B3, C1, C2, C3, D1, D2, E2, mục 6, 7).
- Wrapper `bin/guest-demographics.sh` **không** do DATA viết: OPS làm song song trên nhánh riêng. Mục 3 dưới đây là hợp đồng biến `psql -v` để OPS khớp.
- Tệp này không chứa số liệu production, dữ liệu khách hay IP.

## 1. Bảng trạng thái thẻ

| Thẻ | Mức | Phần DATA | Trạng thái (phần DATA) | Tóm tắt |
|---|---|---|---|---|
| FB-R5-SEC-DATA-01 | Major | SQL + đặc tả D2 | **Done** – chờ SEC đọc lại SQL | Thay "ẩn ô + ẩn ô thứ hai" bằng **gộp `other_small`** theo nguyên đoạn SEC (`ranked`/`merged`/`shown`), `other_small` đứng cuối chiều. **Một `basis` mỗi lần chạy** (biến `basis`, mặc định `in_house`). `website_source` chỉ in khi `direct:website` in riêng (CTE `website_ok`/`kept`). Ý (d) chiều lồng nhau: ghi rủi ro còn lại ở D2. 3 ca test SEC đưa vào E2 cho OPS; DATA đã chạy thử cả 3 trên Postgres tạm (mục 2). |
| FB-R5-SEC-DATA-02 | Major | (a) chú thích SQL, (b) dòng kiểm, (c)(d) đặc tả | **Done phần DATA**; phần OPS (wrapper, SHA) và ORC (cho phép từng lần chạy) Open | (a) Đầu tệp đổi thành `ottimo_readonly` (BYPASSRLS, NOLOGIN, `SET ROLE` bởi wrapper), READ ONLY, sau dòng gác; bỏ chữ "superuser". (b) **Dòng kiểm có trong SQL** – đúng chỗ của nó vì `property.code` chỉ duy nhất trong một tổ chức (`property_org_code_key UNIQUE(organization_id, code)`), nên chỉ DB biết có đúng một dòng. Mở rộng so với đoạn SEC: kiểm luôn `basis`, dạng tháng, `to ≥ from`, ≤ 24 tháng (lớp hai sau wrapper). Dùng `count(*)` trong số chia như SEC dặn; kết quả `\gset` nên không in gì khi đạt. (c)(d) Đặc tả D2 ghi: `psql -X`, chỉ stdout, không tệp/`tee`/`script`/`state/`/log/`journald`/thư/sao lưu; SHA ghim trước lần chạy production đầu; INV cho phép trong chat từng lần; repo chỉ ghi "đã chạy, ngày, khoảng tháng, cơ sở, EXIT". |
| FB-R5-SEC-DATA-03 | Major | SQL + đặc tả D1/D2 | **Done** – chờ SEC đọc lại SQL; phần SEC (`data-risk-assessment.md` P08) và INV (ESC-053) Open | `age_band`: `WHEN g.date_of_birth IS NULL OR g.crm_consent <> 'granted' THEN 'unknown'` (`crm_consent` là NOT NULL, mặc định `not_asked`, nên `<>` không lọt NULL). Loại người có tuổi < 16 tại ngày mốc khỏi `attrs` (mọi chiều, kể cả `total`): `WHERE g.date_of_birth IS NULL OR age(mp.ref_date, g.date_of_birth) >= interval '16 years'`. Ngày mốc gom vào một cột `ref_date` để nhóm tuổi và phép loại dùng cùng một mốc. D2 ghi câu ORC kèm khi trình: "Nhóm tuổi chỉ tính cho khách đã đồng ý lưu hồ sơ; còn lại là unknown." |
| FB-R5-SEC-DATA-04 | Minor | Đặc tả C1, C2 | **Done** | 6 ô KO/ZH/RU của C1, C2 thay bằng nguyên văn bảng mục 1 của `CPY-on-fb-inv-014-copy.md`, ghi "Bản chốt CPY, SEC duyệt 08/12". Thêm: FE-LP chép từ bảng này, test `copy` so từng ký tự; lựa chọn RU "идентифицировать вас" không cần SEC đọc lại; ý IP chỉ gắn vào câu đếm. |
| FB-R5-SEC-DATA-05 | Minor | Phần DATA: trừ lượt smoke | **Done phần DATA**; phần OPS Open | C3 bước 6: ghi ngày giờ lần POST thử; DATA trừ đúng 1 khỏi `pv/home/en/direct/d` của ngày đó trong tóm tắt tuần đầu (B3 thêm dòng), CSV không sửa tay. Đặc tả C3 cũng ghi yêu cầu OPS: lệnh bật `on` tự kiểm nhãn đang chạy = nhãn đã đăng (5 ngôn ngữ) + có `footer.counting`; quay lui đặt `off` trước. |
| FB-R5-SEC-DATA-06 | Minor | B1 bước 2 | **Done phần DATA**; phần OPS (matcher Caddy, 2 ca 404) Open | Dòng `204` + `POST` có `uri` thô không khớp regex A2 (ví dụ `%2F`, `%70`) ⇒ cờ `bad_line`, không bỏ im lặng. AC4 của OPS thêm ca này. |
| FB-R5-SEC-DATA-07 | Minor | (thuộc FE-LP) | Không có việc DATA; ghi vào đặc tả A5 | A5 ghi: `addInitScript` chỉ trong mã test; `track.ts` không có công tắc nào ngoài GPC và `webdriver`; `check:dist` kiểm chuỗi cấm (FE-LP đặt danh sách). |
| FB-R5-SEC-DATA-S1 | Suggestion | B1 bước 5 | **Done – DATA nhận** | Thêm cờ `dominant_pv`: tổ hợp `pv` > 5 × trung vị 7 ngày trước **của chính nó** và ≥ 50; ngày trước không có tổ hợp thì tính 0; cần ≥ 7 ngày dữ liệu; xem lại ngưỡng sau 4 tuần. B3 loại ngày có cờ này khỏi so sánh; AC4 OPS thêm ca. |
| FB-R5-SEC-DATA-S2 | Suggestion | A3, mục 6 | **Done** | Ghi "15 nhóm, 17 tên `event`" ở A3 và mục 6. |
| FB-R5-SEC-DATA-S3 | Suggestion | (lần đổi thông báo tới) | **Đã ghi, chưa làm – đúng như SEC đề xuất** | C3 thêm "Danh sách sửa cho lần đổi thông báo tới": `intro` của `privacy.ts` → "…covers the booking request form and how we count visits to this website". Đi cùng ESC-053; không đổi ở nhãn này. |

## 2. Kiểm chứng SQL đã sửa

Chạy trên Postgres 16 tạm trong Docker (máy DATA), lược đồ rút gọn đúng tên cột của `property`, `channel`, `guest`, `reservation`, `reservation_guest`, dữ liệu giả. Container đã xóa sau khi chạy; không có tệp nào vào repo.

| Ca | Kết quả |
|---|---|
| Tổng 10: RU 6, VN 1, KR 3 (SEC R5-01 (a), S = 4) | `RU 6`, `other_small 4` – không in VN/KR, không còn `<3` |
| Hai ô 1 + RU 5 (R5-01 (b)) | `other_small 7` (gộp tới ≥ 3, cả chiều) |
| Người 14 tuổi có `granted` | Không có ở chiều nào; `total` = 10 (không 11) |
| Hồ sơ `not_asked` có ngày sinh | `age_band = unknown` |
| `direct:website` = 1 trong tháng | Nằm trong `other_small` của `channel`; không có chiều `website_source` |
| `direct:website` = 4, nguồn google 3 + qr 1 | `website_source`: `other_small 4` |
| Tháng tổng 2 | Chỉ dòng `total = <3` |
| Chạy 5 tháng, không đặt `basis` | Một giá trị `basis` duy nhất: `in_house` |
| `basis=arrival` | Một giá trị `basis` duy nhất: `arrival` |
| Mã cơ sở sai; mã trùng ở hai tổ chức; `basis=both`; tháng `2026-13`; `to < from`; 25 tháng; mã `DLT' OR 1=1 --`; thiếu `to_month` | Thoát 3, chỉ một dòng lỗi, không in bảng |
| 24 tháng | Chạy được |

Chưa chạy trên lược đồ đầy đủ và DS-E: thuộc test wrapper của OPS/QA (E2, AC8).

SHA-256 của SQL lúc DATA giao (để OPS/SEC đối chiếu, **chưa phải giá trị ghim**; SEC ghim sau khi đọc lại cùng wrapper):
`1ef0a605a4247f5b7f7baefd4b6b989257563347852d82a28e9035c20e4b5962  product/infra/server/guest-demographics-monthly.sql`

## 3. Hợp đồng biến `psql -v` cho wrapper OPS

| Biến | Wrapper truyền từ | Dạng | Bắt buộc | Ghi chú |
|---|---|---|---|---|
| `property` | `--property` | `^[A-Z0-9]{2,8}$` | Có | SQL dừng nếu không đúng một dòng `property` có mã này |
| `from_month` | `--from` | `YYYY-MM` | Có | |
| `to_month` | `--to` | `YYYY-MM`, tính cả tháng này | Có | `to ≥ from`, tối đa 24 tháng tính cả hai đầu |
| `basis` | `--basis` | `in_house` \| `arrival` | Không | Không đặt ⇒ SQL dùng `in_house` (`\if :{?basis}`). Khuyên wrapper luôn truyền tường minh |

Ghi chú cho OPS:
- Gọi đúng mẫu: `psql -X -v ON_ERROR_STOP=1 -v property=… -v from_month=… -v to_month=… -v basis=… -f guest-demographics-monthly.sql` (hoặc stdin), với `PGOPTIONS="-c default_transaction_read_only=on -c role=ottimo_readonly"` và dòng gác chạy trước.
- SQL dùng lệnh psql `\if`, `\gset` ⇒ cần psql ≥ 10 (container Postgres 16 đạt).
- Dòng kiểm ghi kết quả vào biến psql `guard_ok` bằng `\gset`, **không in gì** khi đạt. Khi không đạt: `ERROR:  division by zero` trên stderr, mã thoát 3.
- Đầu ra stdout (không `-q`) có thêm các thẻ lệnh `BEGIN`, `SET`, `SET`, `ROLLBACK` quanh bảng, như `us155-smoke-counts.sql`. Dùng `-q` nếu muốn chỉ còn bảng.
- Bảng có đúng 5 cột `month | basis | dimension | value | guests`. `guests` là số ≥ 3, hoặc `<3` chỉ ở dòng `total` của tháng có tổng < 3. Giá trị `value` có thể là `other_small`.

## 4. ESC và giả định

- **Không mở ESC mới.** ESC-053 (SEC mở) chờ INV; SQL chạy theo **phương án A** (mặc định đội đề xuất): nhóm tuổi chỉ cho hồ sơ có P05.
  - INV chọn B: chỉ bỏ điều kiện `crm_consent` khỏi CASE `age_band` **sau khi** nhãn thông báo khách lưu trú mới đã đăng; SEC đọc lại và ghim SHA mới. Phép loại < 16 tuổi giữ nguyên.
  - INV chọn C: SEC phải xem lại; DATA không tự đổi.
- [GIẢ ĐỊNH] Tuổi < 16 tính tại ngày mốc (ngày đầu tháng với `in_house`, ngày đến với `arrival`). Với `in_house` đó là tuổi nhỏ nhất trong tháng, nên người tròn 16 giữa tháng vẫn bị loại tháng đó: chiều chặt.
- [GIẢ ĐỊNH] Người không có ngày sinh vẫn được đếm (không biết tuổi). Vai `child` vẫn không đọc. Nếu SEC muốn loại cả người đi cùng không có ngày sinh thì là một dòng `WHERE`, nhưng sẽ làm mất nhiều khách lớn tuổi hợp lệ; DATA đề xuất giữ.
- [GIẢ ĐỊNH] Giữ dòng kiểm trong SQL (không chuyển sang wrapper) vì chỉ DB biết mã cơ sở có duy nhất hay không; wrapper vẫn kiểm regex trước.
