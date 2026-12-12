# Moment — báo cáo bàn giao cho agent kế tiếp

Cập nhật: 2026-12-12. Đọc file này đầu tiên, sau đó mở code. Mọi mục "Đã xong"
đều có test; mục "Chưa kiểm chứng" nghĩa là chưa thấy chạy trên máy thật.

## 1. Sản phẩm

Moment: app Android (Flutter) quản lý thời gian cá nhân — **Đếm ngược**,
**Nhắc hẹn**, **Công việc (To-do)**, **Lịch Âm–Dương Việt Nam** — kèm thông báo
và 10 widget màn hình chính. Offline-first, giao diện "ColorOS Glass".

Quy tắc của chủ dự án (giữ nguyên):
- Không dữ liệu sản phẩm giả; không nút không hoạt động; tái sử dụng component.
- Chạy `flutter analyze` và `flutter test` sau mỗi giai đoạn; báo cáo trung thực,
  không tuyên bố xong khi chưa test.
- **Bộ icon Fluent Emoji (3D, MIT) chỉ dùng cho biểu tượng sự kiện / đếm ngược /
  nhắc hẹn.** Mọi icon khác của app là Material icons.
- Ngôn ngữ giao diện: tiếng Việt. Người dùng giao tiếp bằng tiếng Việt.

## 2. Môi trường (Windows)

```
export JAVA_HOME="D:/Long/tools/jdk17" PATH="/d/Long/tools/jdk17/bin:/d/Long/tools/flutter/bin:$PATH"
```
- Flutter 3.50.3 / Dart 3.14.3 tại `D:\Long\tools\flutter`; JDK 17 tại `D:\Long\tools\jdk17`.
- Android SDK `%LOCALAPPDATA%\Android\Sdk` (NDK 28.2.13676358). `adb` ở
  `$LOCALAPPDATA/Android/Sdk/platform-tools/adb.exe` (không có trên PATH).
- Điện thoại thật: OPPO/ColorOS PKB110, Android 17, wireless debugging
  `192.168.1.72:<port>` (port đổi mỗi lần bật; cần ghép nối lại nếu mất kết nối).
- Build: `flutter build apk --release` (~80 s, ~67 MB) → `adb install -r`.
- Sinh code Drift: `dart run build_runner build --delete-conflicting-outputs`.
- Cập nhật golden: `flutter test --update-goldens` (xem ảnh trước khi commit).
- Repo: https://github.com/longquoc47krb/moment (nhánh `main`).

Phiên bản chính: Riverpod 3, GoRouter 18, Drift 2.36 (`schemaVersion` 2),
`flutter_local_notifications` 23 (API tham số có tên), `home_widget` 0.10,
`workmanager` 0.10.10, AGP 9.3.1, Kotlin 2.4.20, `compileSdk 37`.
Workaround Gradle đã có trong `android/gradle.properties` và `build.gradle.kts`
(`kotlin.incremental=false`, lint `checkReleaseBuilds=false`, core desugaring).

## 3. Kiến trúc

```
lib/
  domain/          Thuần Dart, không phụ thuộc Flutter UI
    entities/      Countdown, Task, Reminder, PersonalCalendarEvent, Category…
    lunar/         Thuật toán âm lịch (solarToLunar, lunarToSolar, Can Chi, tiết khí)
    holidays.dart  Ngày lễ dương/âm
    recurrence.dart, queries.dart (foldVietnamese…)
    notifications/notification_planner.dart   Kế hoạch thông báo thuần (test được)
    event_theme/event_theme.dart              Mô hình theme nền động (xem §6)
    repositories/  Interface
  data/            Drift: db/app_database.dart (+ .g.dart sinh), repositories, providers.dart
  core/            theme, widgets dùng chung, router, settings, notifications,
                   widgets_sync (snapshot cho widget Android), event_theme (renderer)
  features/        dashboard, countdown, tasks, reminders, calendar, settings,
                   widgets (gallery + previews), onboarding, splash, shell
android/app/src/main/kotlin/com/moment/moment/
  MainActivity.kt          MethodChannel "moment/system" → isPowerSaveMode
  WidgetData.kt            Parse snapshot JSON, định dạng, Links, WidgetConfig
  MomentWidgets.kt         10 AppWidgetProvider + RefreshReceiver
  TextArt.kt, WidgetSpecs.kt  chữ widget vẽ thành ảnh bằng font FC Barcelona (launcher bỏ qua fontFamily); WidgetSpecs sinh từ layout
  CountdownConfigureActivity.kt
```

Quy ước: ngày/giờ lấy qua `clockProvider` (test ghi đè `testNow = 2026-12-11 09:00`);
tick phút/giây qua `minuteTickProvider`/`secondTickProvider`.

## 4. Trạng thái theo giai đoạn

| Giai đoạn | Nội dung | Trạng thái |
|---|---|---|
| 1–2 | Design system, dashboard, countdown/task/reminder, DB, lịch âm, tìm kiếm | Xong, có test |
| 3 | Engine thông báo | Xong; người dùng xác nhận thông báo hiện trên máy thật |
| 4 | 10 widget Android + gallery + sync Dart↔Kotlin | Code + test xong; **chưa thấy widget thật chạy** |
| Theme nền động | Xem §6 | Một phần (xem §6) |
| 5 | Thống kê, backup/restore, quản lý danh mục, README, ký release | **Chưa làm** |

### Thông báo (Phase 3)
`NotificationPlanner` (thuần) → `NotificationSync` (debounce, hàng đợi) →
`NotificationService`. ID ổn định (FNV), payload JSON, snooze, WorkManager resync
12 giờ, boot receiver của plugin. Kênh mức HIGH (banner nổi phụ thuộc cài đặt
"Banner" của ColorOS cho từng app). `POST_NOTIFICATIONS` phải do app tự xin
(`pm grant` bị chặn).
Chưa kiểm chứng: hành động thông báo khi app đóng, WorkManager, khôi phục sau reboot.

### Widget (Phase 4)
Dart ghi snapshot JSON vào prefs của HomeWidget (`widget_snapshot.dart`, 100 ngày
từ mùng 1 tháng hiện tại); Kotlin RemoteViews chỉ lọc/định dạng theo giờ hiện tại.
Deep link `moment://…`. Hoàn thành việc từ widget qua `HomeWidgetBackgroundIntent`.
`RefreshReceiver` xử lý DATE_CHANGED/TIME_SET/TIMEZONE_CHANGED/BOOT_COMPLETED/
MY_PACKAGE_REPLACED; `updatePeriodMillis=1800000`.
`lib/features/widgets/widget_previews.dart` vẽ lại 10 widget bằng Flutter (màu lấy
từ `res/values{,-night}/colors.xml`) từ dữ liệu thật; **chỉ là bản xem trước**, widget
thật do RemoteViews dựng. Golden: `test/goldens/16_widgets_light.png`,
`17_widgets_dark.png`.
Ảnh preview trong bộ chọn widget của launcher (`android:previewImage`, thay cho
`previewLayout` vốn chỉ hiện layout rỗng): `res/drawable-nodpi/w_preview_*.png`, sinh bằng
`flutter test tool/generate_widget_previews_test.dart` (chữ giữ chỗ trung tính, bảng màu sáng).
Chạy lại lệnh này khi đổi giao diện widget. Chưa xem trong bộ chọn thật của ColorOS.
**Nền theme cho widget đếm ngược (small/wide)**: `lib/core/widgets_sync/widget_art.dart` vẽ sẵn
PNG theo theme (2 cỡ × sáng/tối × 1 hoặc 3 khung) vào `files/widget_art/c<id>_<s|w>_<l|d>_<n>.png`;
snapshot mang `art`/`frames`; Kotlin (`CountdownWidget.applyArt`) hiện ảnh tĩnh hoặc `ViewFlipper`
3 khung chuyển mờ mỗi 5 s (launcher tự chạy, app không thức). Chỉ vẽ lại khi theme/phase/cài đặt đổi
(sidecar `.stamp`); phase chỉ cập nhật khi app đồng bộ (mở app/đổi dữ liệu). Thiếu file → quay về
gradient. Test: `test/widget_art_test.dart`. Widget khác (all-in-one…) chưa có nền theme.
Hạn chế: chỉ widget đếm ngược cấu hình theo từng instance; widget lịch tháng chưa
chuyển tháng; widget **chưa có nền theo theme sự kiện**.

## 5. Icon / emoji
`lib/core/widgets/emoji.dart`: enum `Emoji` (21 mục) + `countdownEmojis` (16),
`emojiAt(index)`, `EmojiIcon`. PNG 256×256 trong `assets/emoji/` (cả sprite của theme
nền động, 49 file; giấy phép ở `assets/emoji/LICENSE.txt`). Tham chiếu theo tên file
(stem). `test/emoji_assets_test.dart` kiểm tra mọi `Emoji` có asset.

## 6. Tính năng "Animated Event Background – Countdown"

Đặc tả gốc (rút gọn): nền động riêng cho từng sự kiện, 8 theme mặc định (Tết, Du lịch,
Valentine, Quốc khánh 2/9, Giáng sinh, Sinh nhật, Tốt nghiệp, Đám cưới) + theme tùy
chỉnh (màu, ảnh nền, vật thể, thời tiết, ánh sáng). Cường độ theo giai đoạn đếm
ngược; hiệu năng Android (không animate nặng, giới hạn hạt, tạm dừng khi ra nền,
giảm khi tiết kiệm pin, tùy chọn Reduce Motion, không video lớn mặc định); có Event
Theme Manager (xem trước, theme mặc định cho sự kiện mới, công tắc tắt, mức
Thấp/Vừa/Cao); dùng lại được trên Card, Detail và Widget (widget: tĩnh hoặc rất nhẹ);
không cần AI/Internet cho hiệu ứng mặc định.

### Đã xong (có test)
- **Domain** `lib/domain/event_theme/event_theme.dart`: `phaseFor` (far >30d, near
  7–30d, soon 1–6d, imminent <24h, today, past), `phaseIntensity`, `MotionProfile.resolve`
  (tắt/Reduce Motion → khung tĩnh; tiết kiệm pin → Thấp), `ParticleSpec`, `ObjectSpec`,
  `EventTheme`, `SceneKind`, `builtInThemes` (8), `CustomThemeSpec`/`buildCustomTheme`,
  `detectThemeId` (theo từ khóa tiêu đề tiếng Việt), `resolveTheme`. Thêm theme = thêm
  một entry vào `builtInThemes`, không sửa UI.
- **Dữ liệu**: `Countdown.themeId` (null = tự động, `none` = tắt, `custom` dùng
  `themeJson`) và `themeJson`; Drift schema v2 có migration `onUpgrade`.
- **Renderer** `lib/core/event_theme/`:
  - `sprite_cache.dart` (giải mã sprite 160 px, cache toàn cục),
  - `background_clock.dart` (MỘT Ticker dùng chung, đếm tham chiếu, giới hạn fps,
    tắt khi app không ở foreground),
  - `theme_painter.dart` (CustomPainter, vị trí là hàm thuần của thời gian t, hạt có seed),
  - `event_background.dart` (widget, fade 500 ms khi đổi theme, scrim đọc chữ
    `BackgroundScrim.side/center`, `drawBase=false` khi có ảnh người dùng),
  - `event_theme_providers.dart`: `animationsEnabledProvider`, `motionLevelProvider`,
    `defaultThemeProvider`, `powerSaveProvider` (MethodChannel), `themeForCountdown`.
- **Tích hợp**: `CountdownBackground` (`features/countdown/countdown_card.dart`) đã dùng
  hệ thống này → **Countdown Card (list + dashboard hero) và Countdown Detail** đều có
  nền theo theme. Ảnh người dùng nằm dưới, chỉ vẽ hạt/vật thể đè lên.
- Test: `test/event_theme_test.dart`, `test/event_background_test.dart` (mọi theme × mọi
  phase × sáng/tối, vòng đời clock), goldens `14_event_themes_soon.png`,
  `15_event_themes_today_dark.png`. Test UI chạy với animation tắt
  (`event_anim_enabled=false` trong `pumpApp`) vì clock chạy liên tục làm
  `pumpAndSettle` không kết thúc; sprite được nạp trước để golden ổn định.

### CHƯA làm (việc tiếp theo, theo thứ tự đề xuất)
1. **Trang Event Theme Manager / Picker** có Preview trực tiếp (chip chọn phase để xem
   từng giai đoạn) + trình sửa theme tùy chỉnh (màu, vật thể từ `customObjectSprites`,
   thời tiết `CustomWeather`, ánh sáng `CustomLight`, ảnh cá nhân). Dùng
   `EventBackground` + `MotionProfile` sẵn có.
2. **Form đếm ngược** (`countdown_form_page.dart`): chọn theme cho từng sự kiện, lưu
   `themeId`/`themeJson`; giá trị khởi tạo lấy từ `defaultThemeProvider`.
3. **Cài đặt** (`settings_page.dart`): công tắc bật/tắt hiệu ứng, mức Thấp/Vừa/Cao,
   theme mặc định cho sự kiện mới. Provider đã có sẵn, chỉ thiếu UI.
4. **Widget Android**: nền tĩnh theo theme (Dart render PNG → Kotlin đọc), hoặc
   ít nhất gradient/emoji theo theme. Chưa làm.
5. Test: repository round-trip `themeId`/`themeJson`; test provider; golden cho
   picker; kiểm tra thủ công hiệu năng/pin trên máy thật.
6. Không làm video nền (cố ý; ghi rõ trong tài liệu người dùng nếu cần).

### Vấn đề thẩm mỹ đã biết
- Nút ghim/sửa/menu trên AppBar trang chi tiết là icon tối trên nền theme đỏ → khó
  thấy (có từ trước, chưa sửa).
- Hạt/sao đôi khi rơi qua dòng đếm giờ (chữ vẫn đọc được).
- Cành mai đã giới hạn kích thước (`min(short, 200)`); cần mắt người xem lại trên máy thật.

## 7. Kiểm thử

`flutter test` → **140 test qua**; `flutter analyze` → 0 error/warning (còn ~50 info:
`material.dart` bị deprecated, vài `curly_braces_in_flow_control_structures`).
Golden ảnh chụp ở `test/goldens/` (01–17). Font thật được đăng ký trong test
(`AppTheme.fontFamily = 'MomentTestRoboto'`); widget mới có chữ phải dùng
`AppTheme.fontFamily` nếu tự dựng `TextStyle`.

Đã kiểm trên máy thật: cài và chạy bản release, dashboard + trang chi tiết hiển thị
nền theme Tết (chế độ tối), thông báo hiện.
**Chưa kiểm trên máy thật**: widget thật; hiệu năng/nhiệt/pin của nền động; hành vi
khi bật tiết kiệm pin; thông báo khi app đóng; reboot; chọn ảnh nền.

## 8. Bài học / bẫy
- **Không** viết Python `open(p,'w').write(f(open(p).read()))` — mở 'w' cắt file trước
  khi đọc (đã làm mất 2 file một lần). Đọc trước, ghi sau. Dự án nay có git; hãy
  commit thường xuyên.
- `flutter_local_notifications` 23 dùng tham số có tên; `Emoji` PNG không dùng
  `cacheWidth` (làm khác khóa cache → emoji trống trong golden).
- Provider singleton toàn cục (`SpriteCache`, `BackgroundClock`) → test phải nạp trước
  hoặc tắt animation.
- `adb install` trên ColorOS treo chờ người dùng bấm xác nhận trên máy.
- Màn hình điện thoại có thể đang khóa khi chụp/launch; đừng thao tác thêm trên máy khi
  thấy thông báo cá nhân của người dùng.

## 9. Việc còn lại ngoài theme nền động (Phase 5)
Màn Thống kê; backup/restore; UI quản lý danh mục; bảng cache lịch âm/ngày lễ trong
DB; widget lịch tháng chuyển tháng; cấu hình theo instance cho các widget khác; cảnh
báo `workmanager_android` về KGP; README thật (hiện là mẫu mặc định của Flutter); ký
release (keystore, `key.properties` — đã có trong `.gitignore`, **không commit**);
kiểm thử đầy đủ trên máy thật.

## 10. Cách tiếp tục nhanh
1. `flutter pub get`, `flutter test`, `flutter analyze` để xác nhận nền xanh.
2. Làm §6 mục 1–3 (UI chọn theme + cài đặt) — phần lớn logic đã có.
3. Cập nhật golden, **xem ảnh**, rồi build APK và cài lên máy để kiểm chứng.
4. Cập nhật file này sau mỗi mốc.

## Update: Liquid Glass default, per-event effects, widgets 2x2 / 4x2, Travel scene

- Default theme is Liquid Glass (`SceneKind.liquidGlass`); `resolveTheme` never returns null. Per-event overrides `animationEnabled` / `animationIntensity` (Drift schema v3).
- "Background & Effects" editor: `lib/features/countdown/background_effects.dart`; global section "Hiệu ứng nền" in Settings.
- Countdown widgets now have separate layouts: `w_countdown_small.xml` (2x2: big centred number, NGÀY CÒN LẠI, "title · dd/MM/yyyy"; HÔM NAY / ĐÃ DIỄN RA states) and `w_countdown_wide.xml` (4x2: number | title + weekday date | artwork area). Taps on 4x2: number zone -> `moment://countdowns/all`, info zone -> `moment://countdown/<id>/edit`, rest -> detail. Auto-sized text via `autoSizeTextType`. Scrim drawables `w_glass_scrim*.xml` keep text readable over artwork.
- Travel theme: new `SceneKind.sea` (horizon, drifting islands, ripples) and a vector side-profile airliner (`_drawAirliner`) flying left->right, wrapping off-screen with contrail.
- Not verified on device: widget artwork/ViewFlipper, new 2x2/4x2 layouts on the home screen, battery/perf (phone was locked at the last attempt). Not done: Phase 5, custom theme editor, themed art for non-countdown widgets, a "description" line on 4x2 (no such field in the data model), widget blur (RemoteViews cannot blur).
- Tests: 151 passing; regenerate goldens with `flutter test --update-goldens test/screenshots_test.dart`.

## Update: Liquid Glass material library
- `lib/core/glass/glass_materials.dart`: `GlassMaterial` (base, elevated, frosted, clear, tint) + `GlassSpecs.of(material, dark:)` with per-mode fill gradient opacity, blur, rim brightness, highlight and shadow; `GlassSpecs.body` gives frost-white/ice-blue (light) and deep-navy/charcoal (dark), optionally dyed by an accent.
- `GlassCard` (lib/core/widgets/glass.dart) now renders from these specs: gradient fill, 1px gradient rim, specular highlight, two-layer shadow; new params `material`, `tint`. Existing call sites unchanged. Goldens regenerated.
- Verified on device (OPPO PKB110): real 2x2 countdown widget with Travel art, 3-frame fade, "Hôm nay" gallery preview, picker preview in ColorOS. A plain `<View>` in a widget layout makes the whole widget fail ("An error occurred when loading widget"): RemoteViews only inflates whitelisted classes; use ImageView.
- Not done: dedicated Typography/Gradient token files, light-sweep/morphing animations on cards, Glance migration (RemoteViews kept), 4x2 widget not yet placed on the home screen for a device check.

## Update: one countdown widget can pin several events
- `WidgetConfig.countdownsFor/setCountdowns` (pref `cds_<id>`, comma separated; legacy `cd_<id>` still read). `CountdownConfigureActivity` is now a multi-select list (max 5; none = nearest event). Reconfigure by long-pressing the widget (`widgetFeatures=reconfigurable`); ColorOS skips the picker when first adding (`configuration_optional`).
- 2+ pinned events: `w_countdown_multi.xml` holds a ViewFlipper (6 s) and `CountdownWidget.page()` adds one full countdown layout per event (artwork limited to 1 still frame per page to keep the RemoteViews bitmap budget small). 1 event: unchanged (3-frame art).
- `widgetArtMax` raised 6 -> 12 so more events get artwork.
- Device check: the picker lists the 4 real events and multi-select works. NOT verified: the rotating widget itself on the home screen (could not locate it without paging through the user's launcher).

## Update: real Liquid Glass (port of Vitro)
- `shaders/liquid_glass.frag` (GLSL port of github.com/itshedimisawi/vitro, Apache-2.0; see docs/THIRD_PARTY.md) + `lib/core/glass/liquid_glass_layer.dart` (`LiquidGlassProgram`, `LiquidGlassStyle.regular/clear`, `LiquidGlassLayer`). Loaded in `main()`.
- `GlassCard(blur: true)` (bottom nav) uses it when `ImageFilter.isShaderFilterSupported` (Impeller); otherwise a plain blur. Tests run on the fallback, so goldens do not show the shader.
- Not ported: shape blending, shadow pass, tone sampling (light/dark follows the theme), touch response, scroll edge effect.
- Device check: dark glass material and directional rim visible on the nav bar. Refraction of coloured content under the bar NOT observed yet (no coloured content scrolls under the bar on current screens).

## Update: real glass on bottom sheet, FAB, hero card and detail header
- `LiquidGlassLayer` now fills its parent (plain widget); callers wrap it in `Positioned.fill` inside a Stack. Returning `Positioned` from it crashed in release (ParentData cast) and showed Flutter's grey error box when used under `Padding`.
- Bottom sheet (`GlassBottomSheet`), `MomentFab` (tinted glass), `CountdownBackground(glass: true)` on the dashboard hero card and the detail header (a glass pane inset 8px over the event scene).
- Device-verified: bottom sheet (scene refracts/blurs through it) and FAB. Hero/detail pane: first version rendered as a grey box because of the Positioned bug above; fixed build NOT yet seen on the phone (screen locked).
