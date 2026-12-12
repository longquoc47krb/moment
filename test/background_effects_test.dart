import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets/glass.dart';
import 'package:moment/domain/event_theme/event_theme.dart';

import 'helpers.dart';

Finder inSheet(Finder f) =>
    find.descendant(of: find.byType(GlassBottomSheet), matching: f);

Future<void> openForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Thêm nhanh'));
  await settle(tester);
  await tester.tap(inSheet(find.text('Đếm ngược')));
  await settle(tester);
}

Finder get _carousel => find
    .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.horizontal)
    .first;

Future<void> pickTheme(WidgetTester tester, String id) async {
  final f = find.byKey(ValueKey('theme-$id'));
  await tester.scrollUntilVisible(f, 120, scrollable: _carousel);
  await tester.ensureVisible(f);
  await tester.pump();
  await tester.tap(f);
  await tester.pump();
}

Future<void> setTitle(WidgetTester tester, String text) async {
  await tester.drag(find.byType(Scrollable).first, const Offset(0, 4000));
  await tester.pump();
  await tester.enterText(find.byType(TextFormField).first, text);
  await tester.pump();
}

/// Scrolls [f] into view and clear of the top bar.
Future<void> reveal(WidgetTester tester, Finder f) async {
  await tester.scrollUntilVisible(
    f,
    300,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.drag(find.byType(Scrollable).first, const Offset(0, -260));
  await tester.pump();
}

void main() {
  testWidgets('the section shows Auto, Liquid Glass and every event theme', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1080, 4200));
    await settle(tester);
    await openForm(tester);
    await reveal(tester, find.text('Background & Effects'));
    expect(find.byKey(const ValueKey('theme-$themeDefault')), findsOneWidget);
    for (final t in builtInThemes) {
      await tester.scrollUntilVisible(
        find.byKey(ValueKey('theme-${t.id}')),
        120,
        scrollable: _carousel,
      );
    }
    expect(find.text('Tết Nguyên Đán'), findsNothing); // scrolled past
    expect(find.text('Đặt lại mặc định'), findsOneWidget);
  });

  testWidgets('the auto suggestion follows the title', (tester) async {
    await pumpApp(tester, size: const Size(1080, 4200));
    await settle(tester);
    await openForm(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Giáng sinh nhà');
    await tester.pump();
    await reveal(tester, find.text('Background & Effects'));
    expect(find.text('Đề xuất theo tên sự kiện: Giáng sinh'), findsOneWidget);
    await setTitle(tester, 'Họp tuần');
    await reveal(tester, find.text('Background & Effects'));
    expect(find.text('Đề xuất theo tên sự kiện: Liquid Glass'), findsOneWidget);
  });

  testWidgets('choices are saved on the event and can be reset', (
    tester,
  ) async {
    final app = await pumpApp(tester, size: const Size(1080, 4200));
    await settle(tester);
    await openForm(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Chuyến đi');
    await reveal(tester, find.text('Background & Effects'));

    await pickTheme(tester, 'valentine');
    await tester.tap(find.text('Hiệu ứng chuyển động'));
    await tester.pump();
    await tester.tap(find.text('Cao'));
    await tester.pump();
    // Preview at a chosen phase does not touch the saved data.
    await tester.tap(find.text('Hôm nay').first);
    await tester.pump();

    await tester.tap(find.text('Lưu'));
    await settle(tester);
    var rows = await tester.runAsync(
      () => app.db.select(app.db.countdowns).get(),
    );
    expect(rows!.single.themeId, 'valentine');
    expect(rows.single.animationEnabled, isFalse);
    expect(rows.single.animationIntensity, 'high');
    expect(rows.single.title, 'Chuyến đi');
  });

  testWidgets('reset restores automatic theme and app-wide animation', (
    tester,
  ) async {
    final app = await pumpApp(tester, size: const Size(1080, 4200));
    await settle(tester);
    await openForm(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Chuyến đi');
    await tester.scrollUntilVisible(
      find.text('Background & Effects'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.tap(find.text('Thấp'));
    await tester.pump();
    await reveal(tester, find.text('Đặt lại mặc định'));
    await tester.tap(find.text('Đặt lại mặc định'));
    await tester.pump();
    await tester.tap(find.text('Lưu'));
    await settle(tester);
    final rows = await tester.runAsync(
      () => app.db.select(app.db.countdowns).get(),
    );
    expect(rows!.single.themeId, isNull);
    expect(rows.single.animationEnabled, isNull);
    expect(rows.single.animationIntensity, isNull);
  });

  testWidgets('screenshot of the Background & Effects section', (tester) async {
    await loadTestFonts();
    await pumpApp(tester, size: const Size(1080, 2400));
    await settle(tester);
    await openForm(tester);
    await tester.enterText(find.byType(TextFormField).first, 'Giáng sinh nhà');
    await tester.scrollUntilVisible(
      find.text('Background & Effects'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/18_background_effects.png'),
    );
  });
}
