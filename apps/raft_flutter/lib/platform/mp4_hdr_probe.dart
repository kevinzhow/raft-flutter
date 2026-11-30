import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

class Mp4ColorInfo {
  const Mp4ColorInfo({this.transfer, this.dolbyVision = false});
  final int? transfer;
  final bool dolbyVision;
  bool get hdr => transfer == 16 || transfer == 18 || dolbyVision;
  @override
  String toString() =>
      'Mp4ColorInfo(transfer: $transfer, dolbyVision: $dolbyVision)';
}

class Mp4Boxes {
  static int _u32(Uint8List b, int o) =>
      (b[o] << 24) | (b[o + 1] << 16) | (b[o + 2] << 8) | b[o + 3];

  static String _type(Uint8List b, int o) =>
      String.fromCharCodes(b.sublist(o + 4, o + 8));

  static ({int size, int header, String type})? header(
    Uint8List bytes,
    int offset, {
    required int total,
  }) {
    if (offset + 8 > bytes.length) return null;
    var size = _u32(bytes, offset), hdr = 8;
    final type = _type(bytes, offset);
    if (size == 1) {
      if (offset + 16 > bytes.length) return null;
      size = (_u32(bytes, offset + 8) << 32) | _u32(bytes, offset + 12);
      hdr = 16;
    } else if (size == 0) {
      size = total - offset;
    }
    return size < hdr ? null : (size: size, header: hdr, type: type);
  }

  static const _containers = {'moov', 'trak', 'mdia', 'minf', 'stbl'};
  static const _videoEntries = {
    'hvc1',
    'hev1',
    'dvh1',
    'dvhe',
    'avc1',
    'avc3',
    'av01',
    'dav1',
    'vp09',
    'encv',
  };

  static Mp4ColorInfo? colorOfMoov(Uint8List moov) {
    Mp4ColorInfo? found;
    void walk(int start, int end) {
      for (var off = start; found == null && off + 8 <= end;) {
        final box = header(moov, off, total: end);
        if (box == null || off + box.size > end) return;
        final bodyStart = off + box.header, bodyEnd = off + box.size;
        if (_containers.contains(box.type)) {
          walk(bodyStart, bodyEnd);
        } else if (box.type == 'stsd') {
          for (var e = bodyStart + 8; found == null && e + 8 <= bodyEnd;) {
            final eb = header(moov, e, total: bodyEnd);
            if (eb == null || e + eb.size > bodyEnd) break;
            if (_videoEntries.contains(eb.type)) {
              found = _entryColor(moov, e + eb.header + 78, e + eb.size);
            }
            e += eb.size;
          }
        }
        off += box.size;
      }
    }

    final top = header(moov, 0, total: moov.length);
    if (top == null || top.type != 'moov') return null;
    walk(top.header, moov.length);
    return found;
  }

  static Mp4ColorInfo _entryColor(Uint8List b, int start, int end) {
    int? transfer;
    var dolby = false;
    for (var off = start; off + 8 <= end;) {
      final box = header(b, off, total: end);
      if (box == null || off + box.size > end) break;
      final body = off + box.header;
      if (box.type == 'colr' &&
          box.size >= box.header + 11 &&
          String.fromCharCodes(b.sublist(body, body + 4)) == 'nclx') {
        transfer = (b[body + 6] << 8) | b[body + 7];
      } else if (box.type == 'dvcC' ||
          box.type == 'dvvC' ||
          box.type == 'dvwC') {
        dolby = true;
      }
      off += box.size;
    }
    return Mp4ColorInfo(transfer: transfer, dolbyVision: dolby);
  }
}

final _rangeTotalRe = RegExp(r'/(\d+)$');

Future<Mp4ColorInfo?> probeMp4Color(
  Dio dio,
  Uri url, {
  CancelToken? cancel,
  int headBytes = 64 * 1024,
  int maxMoovBytes = 4 * 1024 * 1024,
}) async {
  Future<(Uint8List, int?)?> range(int start, int length) async {
    final res = await dio.getUri<ResponseBody>(
      url,
      cancelToken: cancel,
      options: Options(
        responseType: ResponseType.stream,
        headers: {'range': 'bytes=$start-${start + length - 1}'},
        receiveTimeout: const Duration(seconds: 10),
        validateStatus: (s) => s == 206,
      ),
    );
    final cr = res.headers.value('content-range');
    final m = cr == null ? null : _rangeTotalRe.firstMatch(cr);
    final total = m == null ? null : int.parse(m[1]!);
    final buf = BytesBuilder(copy: false);
    await for (final chunk in res.data!.stream) {
      buf.add(chunk);
      if (buf.length >= length) break;
    }
    return (buf.takeBytes(), total);
  }

  try {
    final head = await range(0, headBytes);
    if (head == null) return null;
    final total = head.$2 ?? 0;
    var offset = 0, windowStart = 0, window = head.$1;
    for (var step = 0; step < 8; step++) {
      final box = Mp4Boxes.header(window, offset - windowStart, total: total);
      if (box == null) {
        if (total <= 0 || offset >= total) return null;
        final next = await range(offset, 4096);
        if (next == null) return null;
        window = next.$1;
        windowStart = offset;
        continue;
      }
      if (step == 0 && box.type != 'ftyp') return null;
      if (box.type == 'moov') {
        if (box.size > maxMoovBytes) return null;
        final local = offset - windowStart;
        if (local + box.size <= window.length) {
          return Mp4Boxes.colorOfMoov(
            Uint8List.sublistView(window, local, local + box.size),
          );
        }
        final moov = await range(offset, box.size);
        return moov == null || moov.$1.length < box.size
            ? null
            : Mp4Boxes.colorOfMoov(moov.$1);
      }
      offset += box.size;
      if (total > 0 && offset >= total) return null;
      if (offset - windowStart + 16 > window.length) {
        final next = await range(offset, 4096);
        if (next == null) return null;
        window = next.$1;
        windowStart = offset;
      }
    }
  } on Object {
    return null;
  }
  return null;
}
