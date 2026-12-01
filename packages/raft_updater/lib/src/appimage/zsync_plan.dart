import 'dart:typed_data';

import 'zsync_control.dart';

class ByteRange {
  const ByteRange(this.start, this.end);
  final int start, end;
  int get length => end - start;
  @override
  String toString() => '[$start, $end)';
}

class SeedCopy {
  const SeedCopy(this.targetOffset, this.seedOffset, this.length);
  final int targetOffset, seedOffset, length;
}

class ZsyncPlan {
  ZsyncPlan._(this.control, this.downloads, this.copies);

  factory ZsyncPlan.build(
    ZsyncControl control,
    Int64List source, {
    int gap = 64 * 1024,
  }) {
    final size = control.blockSize;
    final merged = <ByteRange>[];
    for (var i = 0; i < control.blockCount; i++) {
      if (source[i] >= 0) continue;
      final start = i * size, end = start + control.blockLength(i);
      if (merged.isNotEmpty && start - merged.last.end <= gap) {
        merged[merged.length - 1] = ByteRange(merged.last.start, end);
      } else {
        merged.add(ByteRange(start, end));
      }
    }
    final copies = <SeedCopy>[];
    var cursor = 0;
    for (var i = 0; i < control.blockCount; i++) {
      final start = i * size;
      while (cursor < merged.length && merged[cursor].end <= start) {
        cursor++;
      }
      if (source[i] < 0 ||
          (cursor < merged.length && merged[cursor].start <= start)) {
        continue;
      }
      final length = control.blockLength(i);
      final last = copies.isEmpty ? null : copies.last;
      if (last != null &&
          last.targetOffset + last.length == start &&
          last.seedOffset + last.length == source[i]) {
        copies[copies.length - 1] = SeedCopy(
          last.targetOffset,
          last.seedOffset,
          last.length + length,
        );
      } else {
        copies.add(SeedCopy(start, source[i], length));
      }
    }
    return ZsyncPlan._(control, merged, copies);
  }

  final ZsyncControl control;
  final List<ByteRange> downloads;
  final List<SeedCopy> copies;
  int get downloadBytes => downloads.fold(0, (s, r) => s + r.length);
  int get reusedBytes => copies.fold(0, (s, c) => s + c.length);

  List<ByteRange> pieces(int piece) => [
    for (final range in downloads)
      for (var at = range.start; at < range.end; at += piece)
        ByteRange(at, at + piece < range.end ? at + piece : range.end),
  ];
}
