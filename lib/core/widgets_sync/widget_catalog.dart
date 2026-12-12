/// Every Android widget the app ships. [androidName] is the Kotlin provider
/// class in `com.moment.moment`.
class WidgetSpec {
  const WidgetSpec({
    required this.androidName,
    required this.title,
    required this.size,
    required this.description,
    required this.lunar,
  });
  final String androidName;
  final String title;
  final String size;
  final String description;
  final bool lunar;
}

const widgetCatalog = <WidgetSpec>[
  WidgetSpec(
    androidName: 'CountdownSmallWidget',
    title: 'Đếm ngược nhỏ',
    size: '2x2',
    description: 'Tên sự kiện và số ngày còn lại. Chọn sự kiện khi thêm.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'CountdownWideWidget',
    title: 'Đếm ngược rộng',
    size: '4x2',
    description: 'Tên sự kiện, số ngày còn lại và ngày diễn ra.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'TodoSmallWidget',
    title: 'Công việc nhỏ',
    size: '2x2',
    description: 'Số việc chưa xong, việc kế tiếp và nút hoàn thành nhanh.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'TodoMediumWidget',
    title: 'Công việc 3x2',
    size: '3x2',
    description: 'Hai việc hôm nay kèm giờ, tiến độ; chạm ô tròn để hoàn thành.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'TodoLargeWidget',
    title: 'Công việc lớn',
    size: '4x4',
    description: 'Việc hôm nay, hạn chót, tiến độ; chạm ô tròn để hoàn thành.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'ReminderWidget',
    title: 'Nhắc hẹn',
    size: '4x2',
    description: 'Cuộc hẹn kế tiếp, giờ và địa điểm.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'AllInOneWidget',
    title: 'Tất cả trong một',
    size: '4x4',
    description: 'Đếm ngược, việc hôm nay và nhắc hẹn kế tiếp.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'QuickAddWidget',
    title: 'Thêm nhanh',
    size: '2x1',
    description: 'Tạo nhanh công việc, nhắc hẹn hoặc đếm ngược.',
    lunar: false,
  ),
  WidgetSpec(
    androidName: 'LunarSmallWidget',
    title: 'Lịch Âm Dương Mini',
    size: '2x2',
    description: 'Thứ, ngày dương, ngày và tháng âm, năm âm.',
    lunar: true,
  ),
  WidgetSpec(
    androidName: 'LunarMediumWidget',
    title: 'Lịch Âm Dương',
    size: '4x2',
    description: 'Ngày dương lớn, ngày âm, Can Chi và ngày lễ sắp tới.',
    lunar: true,
  ),
  WidgetSpec(
    androidName: 'LunarLargeWidget',
    title: 'Lịch Tháng Âm Dương',
    size: '4x4',
    description: 'Lịch tháng với ngày âm, mùng 1, rằm, ngày lễ, sự kiện.',
    lunar: true,
  ),
];
