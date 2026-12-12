import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets/emoji.dart';

void main() {
  test('every Emoji has a bundled PNG', () {
    for (final e in Emoji.values) {
      expect(File(e.asset).existsSync(), isTrue, reason: e.asset);
    }
  });

  test('file names are unique and countdown set has 69 distinct emoji (the first 16 keep their saved indices)', () {
    expect(Emoji.values.map((e) => e.file).toSet().length, Emoji.values.length);
    expect(countdownEmojis.length, 69);
    expect(countdownEmojis.toSet().length, 69);
  });

  test('emojiAt clamps out-of-range indices', () {
    expect(emojiAt(-3), countdownEmojis.first);
    expect(emojiAt(99), countdownEmojis.last);
  });

  test('license notice ships with the images', () {
    expect(
      File('assets/emoji/LICENSE.txt').readAsStringSync(),
      contains('MIT'),
    );
  });
}
