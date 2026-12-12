import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/entities/entities.dart';
import '../../domain/event_theme/event_theme.dart';
import '../event_theme/event_theme_providers.dart';
import '../event_theme/sprite_cache.dart';
import '../event_theme/theme_painter.dart';

/// Android widgets are RemoteViews and cannot run a Canvas, so a countdown's
/// event theme reaches them as pre-rendered pictures: one still frame when
/// animation is off, or three frames the launcher cross-fades slowly.

/// Which settings decide whether and how the artwork is drawn.
class WidgetArtSettings {
  const WidgetArtSettings({required this.defaultTheme, required this.animated});
  final String defaultTheme;
  final bool animated;
}

/// 3 fading frames when this event animates, otherwise one still picture.
int widgetArtFrames(Countdown c, WidgetArtSettings s) =>
    s.animated && (c.animationEnabled ?? true) ? 3 : 1;

/// Max countdowns that get artwork (the snapshot carries more).
const widgetArtMax = 12;

/// Name shared with the Kotlin side: files are `<id>_<size>_<mode>_<frame>.png`
/// with size s|w and mode l|d, in `files/widget_art/`.
String widgetArtId(Countdown c, WidgetArtSettings s) => 'c${c.id}';

const _frameTimes = [2.0, 6.5, 11.0];
const _small = ui.Size(300, 300);
const _wide = ui.Size(600, 300);
const _radius = 44.0;

/// Draws one frame of [theme] to PNG bytes with the widget's rounded corners.
Future<Uint8List> renderWidgetArtFrame({
  required EventTheme theme,
  required CountdownPhase phase,
  required bool dark,
  required ui.Size size,
  required double t,
}) async {
  final rect = ui.Offset.zero & size;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.clipRRect(
    ui.RRect.fromRectAndRadius(rect, const ui.Radius.circular(_radius)),
  );
  ThemePainter(
    theme: theme,
    phase: phase,
    density: 1,
    dark: dark,
    stillSeconds: t,
  ).paint(canvas, size);
  // Keeps the white title and number readable on bright themes.
  canvas.drawRect(
    rect,
    ui.Paint()
      ..shader = ui.Gradient.linear(
        ui.Offset.zero,
        ui.Offset(size.width, 0),
        const [ui.Color(0x66000000), ui.Color(0x00000000)],
        const [0.0, 0.8],
      ),
  );
  final image = await recorder.endRecording().toImage(
    size.width.round(),
    size.height.round(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

abstract interface class WidgetArtRenderer {
  Future<void> sync(
    List<Countdown> countdowns,
    DateTime now,
    WidgetArtSettings settings,
  );
}

/// Writes the pictures into the app's files directory, only re-rendering a
/// countdown when its theme, phase or animation setting changed.
class FileWidgetArtRenderer implements WidgetArtRenderer {
  const FileWidgetArtRenderer({this.directory});
  final Directory? directory;

  @override
  Future<void> sync(
    List<Countdown> countdowns,
    DateTime now,
    WidgetArtSettings settings,
  ) async {
    final base = directory ?? await getApplicationSupportDirectory();
    final dir = Directory('${base.path}/widget_art')
      ..createSync(recursive: true);
    final keep = <String>{};
    for (final c in countdowns.take(widgetArtMax)) {
      final id = widgetArtId(c, settings);
      keep.add(id);
      final theme = themeForCountdown(c, settings.defaultTheme);
      final phase = phaseFor(c.targetAt, now);
      final stamp =
          '${theme.id}|${theme.light.join(',')}|${theme.sprites.length}|'
          '${theme.scenes.map((e) => e.name).join(',')}|${phase.name}|'
          '${widgetArtFrames(c, settings)}|v1';
      final stampFile = File('${dir.path}/$id.stamp');
      if (stampFile.existsSync() && stampFile.readAsStringSync() == stamp) {
        continue;
      }
      await SpriteCache.instance.ensure(theme.sprites);
      for (final dark in [false, true]) {
        for (var f = 0; f < widgetArtFrames(c, settings); f++) {
          for (final wide in [false, true]) {
            final bytes = await renderWidgetArtFrame(
              theme: theme,
              phase: phase,
              dark: dark,
              size: wide ? _wide : _small,
              t: _frameTimes[f],
            );
            File(
              '${dir.path}/${id}_${wide ? 'w' : 's'}_${dark ? 'd' : 'l'}_$f.png',
            ).writeAsBytesSync(bytes);
          }
        }
      }
      stampFile.writeAsStringSync(stamp);
    }
    // Drop artwork of countdowns that are gone or no longer themed.
    for (final f in dir.listSync().whereType<File>()) {
      final name = f.uri.pathSegments.last;
      final id = name.split(RegExp(r'[_.]')).first;
      if (!keep.contains(id)) f.deleteSync();
    }
  }
}

/// Used where files cannot be written (tests).
class NoWidgetArtRenderer implements WidgetArtRenderer {
  const NoWidgetArtRenderer();
  @override
  Future<void> sync(List<Countdown> c, DateTime n, WidgetArtSettings s) async {}
}
