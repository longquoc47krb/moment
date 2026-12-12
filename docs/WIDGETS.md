# Báo cáo widget – Moment

Ứng dụng có **10 widget** Android. Danh sách khai báo ở `lib/core/widgets_sync/widget_catalog.dart`, phần Kotlin ở `android/app/src/main/kotlin/com/moment/moment/MomentWidgets.kt`, layout ở `res/layout/w_*.xml`.

## Nguyên tắc chung

- **Dữ liệu thật của người dùng**: widget không hiển thị dữ liệu mẫu. Chưa có dữ liệu thì hiện trạng thái rỗng và chạm để tạo mới.
- **Giao diện chỉ có bản sáng.** Không có bản tối cho widget (đã bỏ tài nguyên `night`), kể cả khi máy ở chế độ tối.
- **Hai kiểu nền:**
  - *Widget Đếm ngược*: ảnh nền theo theme sự kiện (Tết, Du lịch, Giáng sinh, Liquid Glass…). Dart vẽ sẵn ảnh PNG, widget chỉ hiển thị. Theme có chuyển động thì vẽ 3 khung hình và đổi qua lại (ViewFlipper).
  - *Các widget còn lại*: **nền trong suốt thật** (`drawable/widget_bg.xml`) – không tô màu, chỉ có viền sáng 1dp và một vệt highlight mờ ở phần trên; hình nền điện thoại xuyên qua.
- **Giới hạn của nền kính:** widget Android (RemoteViews) không làm mờ hay khúc xạ được, nên không giống kính trong app. Chữ màu tối, nếu hình nền điện thoại tối hoặc nhiều chi tiết thì chữ sẽ khó đọc.
- **Cập nhật:** `updatePeriodMillis` 30 phút (hệ thống Android/ColorOS có thể giãn ra) và khi app đồng bộ dữ liệu.
- **Chạm vào widget** mở app bằng đường dẫn `moment://…` (bảng dưới).

## Danh sách

| # | Widget | Kích thước | Nội dung | Chạm vào |
|---|--------|-----------|----------|----------|
| 1 | Đếm ngược nhỏ | 2×2 | Số ngày còn lại (cỡ chữ tự co), nhãn, "tên · ngày" | Mở chi tiết sự kiện; chưa có sự kiện → tạo đếm ngược |
| 2 | Đếm ngược rộng | 4×2 | Trái: số lớn + nhãn. Giữa: tên sự kiện + thứ, ngày. Phải: hình theme | Vùng số → danh sách đếm ngược; vùng tên/ngày → sửa sự kiện; phần còn lại → chi tiết |
| 3 | Công việc nhỏ | 2×2 | Số việc chưa xong, việc kế tiếp, nút hoàn thành | Mở việc kế tiếp (không có → tạo việc); nút ✓ hoàn thành ngay |
| 4 | Công việc lớn | 4×4 | Việc hôm nay, hạn chót, thanh tiến độ | Ô tròn hoàn thành việc; hàng việc mở chi tiết; tiêu đề tạo việc mới |
| 5 | Nhắc hẹn | 4×2 | Cuộc hẹn kế tiếp, giờ, địa điểm | Mở nhắc hẹn; chưa có → tạo nhắc hẹn |
| 6 | Tất cả trong một | 4×4 | Khối đếm ngược, danh sách việc hôm nay, nhắc hẹn kế tiếp | Mỗi khối mở mục tương ứng hoặc tạo mới |
| 7 | Thêm nhanh | 2×1 | Ba nút: Việc, Hẹn, Đếm | Mở form tạo công việc / nhắc hẹn / đếm ngược |
| 8 | Lịch Âm Dương Mini | 2×2 | Thứ, ngày dương, ngày và tháng âm, năm âm | Mở tab Lịch |
| 9 | Lịch Âm Dương | 4×2 | Ngày dương lớn, ngày âm, Can Chi, ngày lễ sắp tới | Mở tab Lịch |
| 10 | Lịch Tháng Âm Dương | 4×4 | Lưới tháng với ngày âm, mùng 1, rằm, ngày lễ, sự kiện | Mở tab Lịch |

## Widget Đếm ngược – chi tiết

- **Ghim nhiều sự kiện:** một widget có thể ghim tối đa **5** sự kiện và luân phiên mỗi 6 giây (ViewFlipper). Không chọn sự kiện nào → hiển thị sự kiện gần nhất.
- **Chọn sự kiện:** màn cấu hình (`CountdownConfigureActivity`) cho chọn nhiều sự kiện, nút "Xong". Trên ColorOS, lần đầu thêm widget máy bỏ qua màn này; đổi lại bằng cách nhấn giữ widget → cấu hình lại.
- **Ảnh nền theo theme** nằm trong `files/widget_art`, tạo bởi Dart (`widget_art.dart`); tối đa 12 ảnh mỗi lần.

## Ảnh xem trước

Trình chọn widget của hệ điều hành dùng ảnh `drawable-nodpi/w_preview_*.png`, tạo bằng `flutter test tool/generate_widget_previews_test.dart`. Màn "Widget" trong app dùng cùng bộ vẽ (`widget_previews.dart`), và có golden test.

## Đã kiểm chứng và chưa kiểm chứng

**Đã kiểm chứng trên điện thoại (OPPO, ColorOS):**
- Đếm ngược 2×2 và 4×2 trên màn hình chính (nền Du lịch, đổi 3 khung hình), màn chọn nhiều sự kiện, ảnh xem trước trong trình chọn của ColorOS.

**Chưa kiểm chứng trên máy thật:**
- Nền trong suốt mới và giao diện chỉ-sáng của các widget Công việc, Nhắc hẹn, Tất cả trong một, Thêm nhanh, Lịch (mới kiểm tra bằng ảnh xem trước và test; điện thoại đang khóa khi chuyển giao).
- Widget Đếm ngược luân phiên nhiều sự kiện trên màn hình chính.
- Độ dễ đọc của chữ trên các hình nền điện thoại khác nhau.

**Vấn đề còn tồn tại:**
- Máy bay trong nền Du lịch của widget 4×2 vẫn cắt qua đầu số đếm ở một số khung hình.
- Các widget ngoài Đếm ngược chưa có nền theo theme sự kiện (chỉ có nền trong suốt chung).
