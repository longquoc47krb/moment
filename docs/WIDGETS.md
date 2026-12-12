# Báo cáo widget – Moment

Ứng dụng có **11 widget** Android. Danh sách khai báo ở `lib/core/widgets_sync/widget_catalog.dart`, phần Kotlin ở `android/app/src/main/kotlin/com/moment/moment/MomentWidgets.kt`, layout ở `res/layout/w_*.xml`.

## Nguyên tắc chung

- **Dữ liệu thật của người dùng**: widget không hiển thị dữ liệu mẫu. Chưa có dữ liệu thì hiện trạng thái rỗng và chạm để tạo mới.
- **Giao diện chỉ có bản sáng.** Không có bản tối cho widget (đã bỏ tài nguyên `night`), kể cả khi máy ở chế độ tối.
- **Hai kiểu nền:**
  - *Widget Đếm ngược*: ảnh nền theo theme sự kiện (Tết, Du lịch, Giáng sinh, Aurora…). Dart vẽ sẵn ảnh PNG, widget chỉ hiển thị. Widget 2×2 có thêm lớp tối mờ và viền kính mỏng để số dễ đọc; **widget 4×2 không có lớp tối** – ảnh nền hiện nguyên. Theme có chuyển động thì vẽ 3 khung hình và đổi qua lại (ViewFlipper).
  - *Các widget còn lại*: **nền trong suốt thật** (`drawable/widget_bg.xml`) – không tô màu, chỉ có viền sáng 1dp và một vệt highlight mờ ở phần trên; hình nền điện thoại xuyên qua.
- **Giới hạn của nền kính:** widget Android (RemoteViews) không làm mờ hay khúc xạ được, nên không giống kính trong app. Chữ màu sáng có bóng mờ; trên hình nền điện thoại rất sáng thì chữ có thể khó đọc.
- **Phông chữ:** giống app – FC Barcelona (thường/đậm) cho chữ, FC Barcelona Condensed cho số lớn. Launcher ColorOS **bỏ qua** `android:fontFamily` trong RemoteViews, nên chữ được **vẽ sẵn thành ảnh** bằng `TextArt.kt` (đọc font từ `res/font`) rồi gán vào `ImageView`. Thông số từng dòng chữ (cỡ, màu, đậm, số dòng) nằm ở `WidgetSpecs.kt`, sinh từ các layout `w_*.xml`. Hệ quả: chữ không tự co theo kích thước widget, dòng dài bị cắt `…` theo bề rộng ước lượng; số lớn (`tight`) được cắt sát nét chữ để to hơn.
- **Cập nhật:** `updatePeriodMillis` 30 phút (hệ thống Android/ColorOS có thể giãn ra) và khi app đồng bộ dữ liệu.
- **Chạm vào widget** mở app bằng đường dẫn `moment://…` (bảng dưới).

## Danh sách

Tên hiển thị trong trình chọn widget của launcher: "Moment · Đếm ngược 2x2", "Đếm ngược 4x2", "Công việc nhỏ", "Công việc 3x2", "Công việc lớn", "Nhắc hẹn", "Tất cả trong một", "Thêm nhanh", "Lịch âm nhỏ", "Lịch âm vừa", "Lịch âm tháng".

| # | Widget | Kích thước | Nội dung | Chạm vào |
|---|--------|-----------|----------|----------|
| 1 | Đếm ngược 2x2 | 2×2 | Số ngày còn lại (cỡ chữ tự co), nhãn, "tên · ngày" | Mở chi tiết sự kiện; chưa có sự kiện → tạo đếm ngược |
| 2 | Đếm ngược 4x2 | 4×2 | Trái: số lớn + nhãn. Giữa: tên sự kiện + thứ, ngày. Phải: hình theme | Vùng số → danh sách đếm ngược; vùng tên/ngày → sửa sự kiện; phần còn lại → chi tiết |
| 3 | Công việc nhỏ | 2×2 | Số việc chưa xong, việc kế tiếp, nút hoàn thành | Mở việc kế tiếp (không có → tạo việc); nút ✓ hoàn thành ngay |
| 3b | Công việc 3×2 | 3×2 | Hai việc hôm nay kèm giờ, tiến độ x/y, ô tròn hoàn thành | Tiêu đề → tạo việc; phần còn lại → tab Công việc; ô tròn hoàn thành ngay |
| 4 | Công việc lớn | 4×4 | Việc hôm nay, hạn chót, thanh tiến độ | Ô tròn hoàn thành việc; hàng việc mở chi tiết; tiêu đề tạo việc mới |
| 5 | Nhắc hẹn | 4×2 | Cuộc hẹn kế tiếp, giờ, địa điểm | Mở nhắc hẹn; chưa có → tạo nhắc hẹn |
| 6 | Tất cả trong một | 4×4 | Khối đếm ngược, danh sách việc hôm nay, nhắc hẹn kế tiếp | Mỗi khối mở mục tương ứng hoặc tạo mới |
| 7 | Thêm nhanh | 2×1 | Ba nút: Việc, Hẹn, Đếm | Mở form tạo công việc / nhắc hẹn / đếm ngược |
| 8 | Lịch âm nhỏ | 2×2 | Thứ, ngày dương (to, nổi bật), ngày và tháng âm, năm âm (chữ nhỏ) | Mở tab Lịch |
| 9 | Lịch âm vừa | 4×2 | Ngày dương lớn, ngày âm, Can Chi, ngày lễ sắp tới | Mở tab Lịch |
| 10 | Lịch âm tháng | 4×4 | Lưới tháng với ngày âm, mùng 1, rằm, ngày lễ, sự kiện | Mở tab Lịch |

## Widget Đếm ngược – chi tiết

- **Ghim nhiều sự kiện:** một widget có thể ghim tối đa **5** sự kiện và luân phiên mỗi 6 giây (ViewFlipper). Không chọn sự kiện nào → hiển thị sự kiện gần nhất.
- **Chọn sự kiện:** màn cấu hình (`CountdownConfigureActivity`) cho chọn nhiều sự kiện, nút "Xong". Trên ColorOS, lần đầu thêm widget máy bỏ qua màn này; đổi lại bằng cách nhấn giữ widget → cấu hình lại.
- **Ảnh nền theo theme** nằm trong `files/widget_art`, tạo bởi Dart (`widget_art.dart`); tối đa 12 ảnh mỗi lần.

## Ảnh xem trước

Trình chọn widget của hệ điều hành dùng ảnh `drawable-nodpi/w_preview_*.png`, tạo bằng `flutter test tool/generate_widget_previews_test.dart`. Màn "Widget" trong app dùng cùng bộ vẽ (`widget_previews.dart`), và có golden test.

## Đã kiểm chứng và chưa kiểm chứng

**Đã kiểm chứng trên điện thoại (OPPO, ColorOS):**
- Đếm ngược 2×2 và 4×2 trên màn hình chính (nền Du lịch, đổi 3 khung hình), màn chọn nhiều sự kiện, ảnh xem trước trong trình chọn của ColorOS.
- Lịch âm nhỏ, vừa và tháng: nền trong suốt, chữ sáng có bóng, phông FC Barcelona hiển thị đúng; tên mới "Lịch âm vừa", "Lịch âm nhỏ" hiện đúng trong launcher.
- Widget Đếm ngược 2×2 hiển thị phông FC Barcelona.

**Chưa kiểm chứng trên máy thật:**
- Phông chữ vẽ bằng `TextArt` của các widget Công việc, Nhắc hẹn, Tất cả trong một, Thêm nhanh (chưa đặt lên màn hình chính).
- Đã chụp lại sau lần chỉnh gần nhất: số ngày dương của Lịch âm nhỏ và số đếm ngược 2×2 to hơn rõ rệt, khoảng cách tới dòng bên dưới ngắn lại (số đếm ngược 2×2 sát mép trên, máy bay phía sau chồng lên đầu số). Bản 4×2 sau khi bỏ lớp tối và cắt sát số: đã cài nhưng chưa chụp.
- Biểu tượng launcher và màn splash của hệ điều hành với icon mới.
- Widget Đếm ngược luân phiên nhiều sự kiện trên màn hình chính.
- Độ dễ đọc của chữ trên các hình nền điện thoại khác nhau.

**Vấn đề còn tồn tại:**
- Máy bay trong nền Du lịch của widget 4×2 vẫn cắt qua đầu số đếm ở một số khung hình.
- Các widget ngoài Đếm ngược chưa có nền theo theme sự kiện (chỉ có nền trong suốt chung).
