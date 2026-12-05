// Dumps what the emoji picker reads from emoji_data.g.dart: per category, each
// entry's unified code points, search words and the code points shown for skin
// tones 1..5. Run from packages/raft_ui:
//   DUMP_OUT=/abs/out.json ../../tool/flutter test ../../tool/data_dumps/emoji_dump.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
// ignore: implementation_imports
import 'package:raft_ui/src/emoji_data.g.dart';

void main() {
  test('dump', () {
    final out = [
      for (final MapEntry(:key, :value) in raftEmojiByCategory.entries)
        [
          key,
          [
            for (final e in value)
              [
                e.unified,
                e.words,
                [for (var tone = 1; tone <= 5; tone++) e.unifiedWithTone(tone)],
              ],
          ],
        ],
    ];
    File(Platform.environment['DUMP_OUT']!).writeAsStringSync(jsonEncode(out));
  });
}
