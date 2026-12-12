import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/event_theme/background_clock.dart';
import 'package:moment/core/event_theme/event_background.dart';
import 'package:moment/core/event_theme/sprite_cache.dart';
import 'package:moment/domain/event_theme/event_theme.dart';

Future<void> _loadFonts() async {
  final f = FontLoader('Roboto');
  final data = File(
    '${Platform.environment['LOCALAPPDATA']}/../../Windows/Fonts/arial.ttf',
  );
  if (data.existsSync()) {
    f.addFont(Future.value(ByteData.sublistView(data.readAsBytesSync())));
    await f.load();
  }
}

Widget _grid(MotionProfile profile, CountdownPhase phase, {bool dark = false}) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
    home: Scaffold(
      body: Wrap(
        children: [
          for (final t in [
            plainGradientTheme(const [0xFF7C9BF7, 0xFF5577EE, 0xFFA99AF4]),
            ...builtInThemes,
          ])
            SizedBox(
              width: 360,
              height: 170,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: EventBackground(
                  theme: t,
                  phase: phase,
                  profile: profile,
                  radius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      t.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFonts();
    await SpriteCache.instance.ensure({
      for (final t in builtInThemes) ...t.sprites,
    });
  });

  test('every theme sprite decodes', () {
    for (final t in builtInThemes) {
      for (final s in t.sprites) {
        expect(SpriteCache.instance.has(s), isTrue, reason: '${t.id}/$s');
      }
    }
  });

  for (final phase in CountdownPhase.values) {
    testWidgets('all themes paint in phase ${phase.name}, light and dark', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 1750);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      for (final dark in [false, true]) {
        await tester.pumpWidget(_grid(MotionProfile.still, phase, dark: dark));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('theme gallery golden (still, soon)', (tester) async {
    tester.view.physicalSize = const Size(1440, 1750);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_grid(MotionProfile.still, CountdownPhase.soon));
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/14_event_themes_soon.png'),
    );
  });

  testWidgets('theme gallery golden (still, today, dark)', (tester) async {
    tester.view.physicalSize = const Size(1440, 1750);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _grid(MotionProfile.still, CountdownPhase.today, dark: true),
    );
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/15_event_themes_today_dark.png'),
    );
  });

  testWidgets('the clock runs only while a background animates', (
    tester,
  ) async {
    final clock = BackgroundClock.instance;
    expect(clock.listeners, 0);
    const live = MotionProfile(animate: true, density: 1, fps: 30);
    await tester.pumpWidget(_grid(live, CountdownPhase.soon));
    expect(clock.listeners, builtInThemes.length + 1);
    expect(clock.running, isTrue);
    final t0 = clock.seconds;
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(clock.seconds, greaterThan(t0));
    await tester.pumpWidget(_grid(MotionProfile.still, CountdownPhase.soon));
    expect(clock.listeners, 0);
    expect(clock.running, isFalse);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('no theme draws only the child', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: EventBackground(
          theme: null,
          phase: CountdownPhase.far,
          profile: MotionProfile.still,
          child: Text('hi'),
        ),
      ),
    );
    expect(find.text('hi'), findsOneWidget);
  });
}
