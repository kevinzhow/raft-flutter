// Prints searchPinyin for every code point U+4DFF..U+A000 (the table's range
// U+4E00..U+9FFF and one on each side), one line each, `-` for null.
//   dart tool/data_dumps/pinyin_dump.dart > out.txt
import 'package:raft_flutter/features/search_pinyin_data.dart';

void main() {
  final out = StringBuffer();
  for (var code = 0x4dff; code <= 0xa000; code++) {
    out.writeln(searchPinyin(String.fromCharCode(code)) ?? '-');
  }
  print(out);
}
