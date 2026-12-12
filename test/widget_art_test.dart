import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets_sync/widget_art.dart';
import 'package:moment/core/widgets_sync/widget_snapshot.dart';
import 'package:moment/domain/entities/entities.dart';
import 'package:moment/domain/event_theme/event_theme.dart';

final _now = DateTime(2026, 12, 11, 9);

Countdown _c(int id, String title, {String? themeId}) => Countdown(
  id: id,
  title: title,
  description: '',
  targetAt: DateTime(2027, 2, 6),
  isLunar: false,
  lunarLeap: false,
  iconIndex: 0,
  gradientIndex: 0,
  isPinned: false,
  isArchived: false,
  displayMode: CountdownDisplayMode.largeNumber,
  createdAt: _now,
  themeId: themeId,
);

const _on = WidgetArtSettings(defaultTheme: themeAuto, animated: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every countdown gets an artwork id (Liquid Glass at least)', () {
    expect(widgetArtId(_c(1, 'Tết'), _on), 'c1');
    expect(widgetArtId(_c(2, 'Họp tuần'), _on), 'c2');
  });

  test('a per-event switch turns the fading frames off', () {
    final off = _c(1, 'Tết').copyWith(animationEnabled: () => false);
    expect(widgetArtFrames(_c(1, 'Tết'), _on), 3);
    expect(widgetArtFrames(off, _on), 1);
  });

  test('the snapshot references artwork and the frame count', () {
    Map<String, Object?> snap(WidgetArtSettings? a) => buildWidgetSnapshot(
      now: _now,
      countdowns: [_c(1, 'Tết'), _c(2, 'Họp tuần')],
      tasks: const [],
      reminders: const [],
      events: const [],
      art: a,
    );
    final list = (snap(_on)['countdowns']! as List).cast<Map>();
    expect(list[0]['art'], 'c1');
    expect(list[0]['frames'], 3);
    expect(list[1]['art'], 'c2');
    final still =
        (snap(
                  const WidgetArtSettings(
                    defaultTheme: themeAuto,
                    animated: false,
                  ),
                )['countdowns']!
                as List)
            .cast<Map>();
    expect(still[0]['frames'], 1);
    final none = (snap(null)['countdowns']! as List).cast<Map>();
    expect(none[0].containsKey('art'), isFalse);
  });

  test(
    'renders every size, mode and frame, then skips unchanged themes',
    () async {
      final tmp = Directory.systemTemp.createTempSync('moment_art');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final renderer = FileWidgetArtRenderer(directory: tmp);
      final cds = [_c(1, 'Tết')];
      await renderer.sync(cds, _now, _on);

      final dir = Directory('${tmp.path}/widget_art');
      final pngs = dir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png'))
          .toList();
      expect(pngs.length, 12); // 2 sizes × 2 modes × 3 frames
      for (final f in pngs) {
        expect(f.readAsBytesSync().sublist(1, 4), [0x50, 0x4E, 0x47]);
      }

      final probe = File('${dir.path}/c1_s_l_0.png');
      final before = probe.lastModifiedSync();
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await renderer.sync(cds, _now, _on);
      expect(
        probe.lastModifiedSync(),
        before,
        reason: 'unchanged → not redrawn',
      );

      // A new phase redraws.
      await renderer.sync(cds, DateTime(2027, 1, 20), _on);
      expect(probe.lastModifiedSync().isAfter(before), isTrue);

      // Removing the countdown removes its files.
      await renderer.sync(const [], _now, _on);
      expect(dir.listSync().whereType<File>(), isEmpty);
    },
  );

  test('a still setting renders one frame per size and mode', () async {
    final tmp = Directory.systemTemp.createTempSync('moment_art');
    addTearDown(() => tmp.deleteSync(recursive: true));
    await FileWidgetArtRenderer(directory: tmp).sync(
      [_c(1, 'Tết')],
      _now,
      const WidgetArtSettings(defaultTheme: themeAuto, animated: false),
    );
    final pngs = Directory('${tmp.path}/widget_art')
        .listSync()
        .where((f) => f.path.endsWith('.png'));
    expect(pngs.length, 4);
  });
}
