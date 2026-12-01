import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

@immutable
class ZsyncControl {
  const ZsyncControl._({
    required this.fileName,
    required this.url,
    required this.length,
    required this.blockSize,
    required this.sequenceMatches,
    required this.rsumBytes,
    required this.checksumBytes,
    required this.sha1,
    required this.blockCount,
    required this.weak,
    required this.strong,
  });

  final String fileName, url, sha1;
  final int length,
      blockSize,
      sequenceMatches,
      rsumBytes,
      checksumBytes,
      blockCount;
  final Uint32List weak;
  final Uint8List strong;

  static ZsyncControl parse(Uint8List bytes) {
    var end = -1;
    for (var i = 0; i + 1 < bytes.length && i < 16384; i++) {
      if (bytes[i] == 10 && bytes[i + 1] == 10) {
        end = i;
        break;
      }
    }
    if (end < 0) throw const FormatException('The .zsync file has no header.');
    final fields = <String, String>{};
    for (final line in utf8.decode(bytes.sublist(0, end)).split('\n')) {
      final colon = line.indexOf(': ');
      if (colon > 0) {
        fields[line.substring(0, colon)] = line.substring(colon + 2);
      }
    }
    if (fields.containsKey('Z-URL') || fields.containsKey('Z-Map2')) {
      throw const FormatException(
        'Compressed .zsync targets are not supported.',
      );
    }
    final length = int.tryParse(fields['Length'] ?? '');
    final blockSize = int.tryParse(fields['Blocksize'] ?? '');
    final lengths = (fields['Hash-Lengths'] ?? '')
        .split(',')
        .map(int.tryParse)
        .toList();
    final sha1 = (fields['SHA-1'] ?? '').toLowerCase();
    final url = fields['URL'];
    if (length == null ||
        length <= 0 ||
        blockSize == null ||
        blockSize < 512 ||
        blockSize & (blockSize - 1) != 0 ||
        lengths.length != 3 ||
        lengths.contains(null) ||
        url == null ||
        url.isEmpty ||
        !RegExp(r'^[0-9a-f]{40}$').hasMatch(sha1)) {
      throw const FormatException('The .zsync header is incomplete.');
    }
    final sequence = lengths[0]!, rsum = lengths[1]!, checksum = lengths[2]!;
    if (sequence < 1 ||
        sequence > 2 ||
        rsum < 1 ||
        rsum > 4 ||
        checksum < 1 ||
        checksum > 16) {
      throw const FormatException('The .zsync hash lengths are unsupported.');
    }
    final blocks = (length + blockSize - 1) ~/ blockSize;
    final rowBytes = rsum + checksum, tableStart = end + 2;
    if (bytes.length - tableStart != blocks * rowBytes) {
      throw const FormatException('The .zsync block table has the wrong size.');
    }
    final weak = Uint32List(blocks), strong = Uint8List(blocks * checksum);
    for (var i = 0; i < blocks; i++) {
      final row = tableStart + i * rowBytes;
      var value = 0;
      for (var j = 0; j < rsum; j++) {
        value = (value << 8) | bytes[row + j];
      }
      weak[i] = value;
      strong.setRange(i * checksum, (i + 1) * checksum, bytes, row + rsum);
    }
    return ZsyncControl._(
      fileName: fields['Filename'] ?? '',
      url: url,
      length: length,
      blockSize: blockSize,
      sequenceMatches: sequence,
      rsumBytes: rsum,
      checksumBytes: checksum,
      sha1: sha1,
      blockCount: blocks,
      weak: weak,
      strong: strong,
    );
  }

  int get weakMask => rsumBytes == 4 ? 0xffffffff : (1 << (8 * rsumBytes)) - 1;
  int blockLength(int index) =>
      index == blockCount - 1 ? length - index * blockSize : blockSize;
}
