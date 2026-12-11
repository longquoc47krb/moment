import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

/// Decodes the theme sprites (`assets/emoji/<stem>.png`) once and keeps them
/// as small GPU images. 160 px is plenty: sprites are drawn at 20–110 dp.
class SpriteCache {
  SpriteCache._();
  static final instance = SpriteCache._();

  static const decodeWidth = 160;

  final _images = <String, ui.Image>{};
  final _loading = <String, Future<void>>{};

  ui.Image? operator [](String stem) => _images[stem];
  bool has(String stem) => _images.containsKey(stem);

  /// Loads every missing sprite in [stems]. Failures are swallowed: a theme
  /// with a missing sprite simply draws without it.
  Future<void> ensure(Iterable<String> stems, {AssetBundle? bundle}) {
    final b = bundle ?? rootBundle;
    return Future.wait([for (final s in stems.toSet()) _load(s, b)]);
  }

  Future<void> _load(String stem, AssetBundle bundle) {
    if (_images.containsKey(stem)) return Future.value();
    return _loading[stem] ??= () async {
      try {
        final data = await bundle.load('assets/emoji/$stem.png');
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(),
          targetWidth: decodeWidth,
        );
        final frame = await codec.getNextFrame();
        _images[stem] = frame.image;
      } catch (_) {
        // Leave it absent.
      } finally {
        _loading.remove(stem);
      }
    }();
  }
}
