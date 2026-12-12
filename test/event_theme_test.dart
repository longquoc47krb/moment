import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment/domain/event_theme/event_theme.dart';

void main() {
  group('phaseFor', () {
    final now = DateTime(2026, 12, 11, 9);
    test('boundaries', () {
      expect(phaseFor(DateTime(2027, 2, 6), now), CountdownPhase.far);
      expect(phaseFor(DateTime(2027, 1, 10, 10), now), CountdownPhase.far);
      expect(phaseFor(DateTime(2027, 1, 10, 9), now), CountdownPhase.near);
      expect(phaseFor(DateTime(2026, 12, 18, 10), now), CountdownPhase.near);
      expect(phaseFor(DateTime(2026, 12, 18, 8), now), CountdownPhase.soon);
      expect(phaseFor(DateTime(2026, 12, 12, 10), now), CountdownPhase.soon);
      expect(phaseFor(DateTime(2026, 12, 12, 8), now), CountdownPhase.imminent);
      expect(phaseFor(DateTime(2026, 12, 11, 20), now), CountdownPhase.today);
    });
    test(
      'the event day is "today" even after the hour; the next day is past',
      () {
        expect(phaseFor(DateTime(2026, 12, 11, 7), now), CountdownPhase.today);
        expect(phaseFor(DateTime(2026, 12, 10, 23), now), CountdownPhase.past);
        expect(phaseFor(DateTime(2025, 1, 1), now), CountdownPhase.past);
      },
    );
    test('intensity grows towards the event and is calm afterwards', () {
      final order = [
        CountdownPhase.far,
        CountdownPhase.near,
        CountdownPhase.soon,
        CountdownPhase.imminent,
        CountdownPhase.today,
      ];
      for (var i = 1; i < order.length; i++) {
        expect(
          phaseIntensity(order[i]),
          greaterThan(phaseIntensity(order[i - 1])),
        );
      }
      expect(
        phaseIntensity(CountdownPhase.past),
        lessThan(phaseIntensity(CountdownPhase.far)),
      );
    });
  });

  group('MotionProfile', () {
    MotionProfile p({
      bool enabled = true,
      MotionLevel level = MotionLevel.medium,
      bool reduce = false,
      bool save = false,
    }) => MotionProfile.resolve(
      enabled: enabled,
      level: level,
      reduceMotion: reduce,
      powerSave: save,
    );
    test('levels scale density', () {
      expect(p(level: MotionLevel.low).density, lessThan(p().density));
      expect(p(level: MotionLevel.high).density, greaterThan(p().density));
      expect(p().animate, isTrue);
    });
    test('disabled and reduce-motion render a still frame', () {
      expect(p(enabled: false).animate, isFalse);
      expect(p(reduce: true).animate, isFalse);
    });
    test('battery saver forces the low profile', () {
      final s = p(level: MotionLevel.high, save: true);
      expect(s.density, p(level: MotionLevel.low).density);
      expect(s.fps, p(level: MotionLevel.low).fps);
    });
  });

  group('detectThemeId', () {
    test('matches Vietnamese titles regardless of diacritics', () {
      expect(detectThemeId('Kỳ nghỉ Tết'), 'tet');
      expect(detectThemeId('Tết Nguyên Đán 2027'), 'tet');
      expect(detectThemeId('Quốc khánh 2/9'), 'national_day');
      expect(detectThemeId('Giáng sinh với gia đình'), 'christmas');
      expect(detectThemeId('Noel'), 'christmas');
      expect(detectThemeId('Valentine 14/2'), 'valentine');
      expect(detectThemeId('Sinh nhật mẹ'), 'birthday');
      expect(detectThemeId('Lễ tốt nghiệp'), 'graduation');
      expect(detectThemeId('Đám cưới Lan'), 'wedding');
      expect(detectThemeId('Du lịch Đà Lạt'), 'travel');
      expect(detectThemeId('Kỳ nghỉ hè'), 'travel');
    });
    test('does not over-match', () {
      expect(detectThemeId('Deadline dự án'), isNull);
      expect(detectThemeId('Cuối tuần'), isNull);
      expect(detectThemeId('Streetwear'), isNull);
    });
  });

  group('resolveTheme', () {
    const colors = [0xFF112233, 0xFF445566];
    EventTheme r({
      String? id,
      String? json,
      String title = 'Họp',
      String def = themeAuto,
    }) => resolveTheme(
      themeId: id,
      themeJson: json,
      title: title,
      fallbackColors: colors,
      defaultId: def,
    );
    test('auto detects from the title, otherwise Liquid Glass', () {
      expect(r(title: 'Sinh nhật mẹ').id, 'birthday');
      expect(r(title: 'Họp').id, themeDefault);
      expect(r(title: 'Họp').light, colors);
    });
    test('an explicit choice wins, including the Liquid Glass default', () {
      expect(r(id: 'wedding', title: 'Sinh nhật').id, 'wedding');
      expect(r(id: themeDefault, title: 'Sinh nhật').id, themeDefault);
    });
    test('global default applies to events without their own choice', () {
      expect(r(def: 'christmas').id, 'christmas');
      expect(r(id: 'tet', def: 'christmas').id, 'tet');
    });
    test('unknown or retired ids fall back to Liquid Glass', () {
      expect(r(id: 'no-such-theme').id, themeDefault);
      expect(r(id: themeNone, title: 'Sinh nhật').id, themeDefault);
    });
    test('custom theme uses its spec and the given colours', () {
      final spec = const CustomThemeSpec(
        object: 'rocket',
        weather: CustomWeather.snow,
        light: CustomLight.bokeh,
      );
      final t = r(id: themeCustom, json: spec.toJson());
      expect(t.light, colors);
      expect(t.dark.length, colors.length);
      expect(t.objects.single.sprite, 'rocket');
      expect(t.particles.single.sprite, 'snowflake');
      expect(t.scenes, {SceneKind.bokeh});
    });
  });

  group('CustomThemeSpec', () {
    test('round-trips and tolerates garbage', () {
      const spec = CustomThemeSpec(
        object: 'star',
        weather: CustomWeather.hearts,
        light: CustomLight.glow,
      );
      final back = CustomThemeSpec.fromJson(spec.toJson());
      expect(back.object, 'star');
      expect(back.weather, CustomWeather.hearts);
      expect(back.light, CustomLight.glow);
      for (final bad in [
        null,
        '',
        'not json',
        '[1,2]',
        '{"object":"evil","weather":"x"}',
      ]) {
        final s = CustomThemeSpec.fromJson(bad);
        expect(s.object, isNull);
        expect(s.weather, CustomWeather.none);
      }
    });
  });

  group('registry', () {
    test('ids are unique and exclude reserved words', () {
      final ids = builtInThemes.map((t) => t.id).toList();
      expect(ids.toSet().length, ids.length);
      expect(ids, isNot(contains(themeAuto)));
      expect(ids, isNot(contains(themeNone)));
      expect(ids, isNot(contains(themeCustom)));
      expect(ids, isNot(contains(themeDefault)));
    });
    test('the eight default themes exist', () {
      expect(builtInThemes.map((t) => t.id).toSet(), {
        'tet',
        'travel',
        'valentine',
        'national_day',
        'christmas',
        'birthday',
        'graduation',
        'wedding',
      });
    });
    test('every sprite a theme uses is bundled', () {
      final all = {
        for (final t in builtInThemes) ...t.sprites,
        ...customObjectSprites,
        'snowflake',
        'cherry_blossom',
        'red_heart',
        'sparkles',
      };
      for (final s in all) {
        expect(File('assets/emoji/$s.png').existsSync(), isTrue, reason: s);
      }
    });
    test('themes are readable and bounded', () {
      for (final t in builtInThemes) {
        expect(t.light.length, inInclusiveRange(2, 3), reason: t.id);
        expect(t.dark.length, t.light.length, reason: t.id);
        final total = t.particles.fold<int>(0, (a, p) => a + p.count);
        // Even at "today" intensity and "high" density this stays a few dozen.
        expect(
          total * phaseIntensity(CountdownPhase.today) * 1.5,
          lessThan(100),
          reason: t.id,
        );
        for (final o in t.objects) {
          expect(o.x, inInclusiveRange(0, 1));
          expect(o.y, inInclusiveRange(0, 1));
          expect(o.size, lessThan(0.4), reason: '${t.id} object too large');
        }
        expect(t.name, isNotEmpty);
        expect(t.description, isNotEmpty);
      }
    });
  });
}
