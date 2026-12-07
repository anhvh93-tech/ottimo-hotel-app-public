# FB-INV-014 – Đo lượt truy cập website, hành vi người xem, nhân khẩu học khách

- Ngày: 08/12/2026
- Người gửi: INV · Ghi: ORC
- Loại: tính năng (website + báo cáo)
- Ưu tiên: P2
- **Trạng thái: Đang làm (INV "Làm luôn" 08/12)**

## Nguyên văn
> có cách nào để tracking lượng người truy cập, hành vi họ xem gì, demographic của họ là ntn ko

## Hiểu của ORC (đã trình INV 08/12)
- Ngày 26/10 INV đã chọn **ESC-034 = C** (bản C+), SEC đã duyệt thiết kế (`rounds/round-03/reviews/SEC-on-web-analytics.md`), nhưng **chưa làm**: ottimo.vn hiện chưa đo gì.
- **Phần 1 – Đo website ottimo.vn (C+):**
  - Bộ đếm ẩn danh, cộng theo ngày, chạy trên máy chủ OTTIMO. Không cookie, không banner, không bên thứ ba.
  - Đo: lượt xem theo ngôn ngữ và thiết bị; nguồn (UTM / tên miền giới thiệu); mục được xem; ảnh hạng phòng được mở; các lượt bấm Plan your stay, Zalo, gọi, Maps.
  - Theo thiết kế DATA (`rounds/round-03/outputs/DATA/web-analytics-proposal.md` 2.3–2.4) và các điều kiện SEC (mục 5 của review).
  - Kèm Google Search Console: INV/OWN thêm DNS TXT ở Mắt Bão.
- **Phần 2 – Nhân khẩu học khách thật từ Desk:**
  - Báo cáo tổng hợp: quốc tịch, nhóm tuổi (nếu Desk có ngày sinh), ngắn/dài hạn, kênh đặt.
  - Không tên, không mã đơn, không số doanh thu.
  - Ngưỡng nhóm nhỏ để không lộ từng người. Kết quả chỉ trình INV, không vào repo.
- Nhân khẩu học **người xem web** (tuổi, giới tính): INV xem ở Facebook / Zalo OA Insights. Không dùng GA4 Google Signals, vì cần cookie + banner + luật sư.
- Phạm vi: **chỉ ottimo.vn**. utmg.vn để sau nếu INV muốn.
- Phát hành: kênh landing riêng (`landing-v*`), không đụng Desk. Lên staging và production đều cần INV OK.
