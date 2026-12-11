import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:moment/core/widgets/emoji.dart';

void main() {
  test('every Emoji has a bundled PNG', () {
    for (final e in Emoji.values) {
      expect(File(e.asset).existsSync(), isTrue, reason: e.asset);
    }
  });

  test('file names are unique and countdown set has 16 distinct emoji', () {
    expect(Emoji.values.map((e) => e.file).toSet().length, Emoji.values.length);
    expect(countdownEmojis.length, 16);
    expect(countdownEmojis.toSet().length, 16);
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
