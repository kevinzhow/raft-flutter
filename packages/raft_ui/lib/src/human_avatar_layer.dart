import 'dart:typed_data';

class RaftHumanAvatarLayer {
  const RaftHumanAvatarLayer(this.layer, this.option, this.z, this.runs);

  final String layer, option;

  final int z;
  final String runs;

  Uint8List grid(int size) {
    final out = Uint8List(size * size);
    var at = 0;
    var i = 0;
    while (i < runs.length) {
      final unit = runs.codeUnitAt(i);
      if (unit == 0x2f) {
        i++;
        continue;
      }
      final role = unit - 0x41;
      var count = 0;
      i++;
      while (i < runs.length) {
        final d = runs.codeUnitAt(i) - 0x30;
        if (d < 0 || d > 9) break;
        count = count * 10 + d;
        i++;
      }
      if (role != 0) out.fillRange(at, at + count, role);
      at += count;
    }
    return out;
  }
}
