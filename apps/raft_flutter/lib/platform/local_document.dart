import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

enum LocalDocumentKind { markdown, csv, text }

const localPreviewMaxBytes = 2 * 1024 * 1024;
const _inlineBytes = 256 * 1024;
const localCsvMaxRows = 20000;
const localCsvMaxColumns = 50;
const _xls = [
  '.xlsx',
  '.xls',
  '.xlt',
  '.xla',
  '.xlm',
  '.xlc',
  '.xlw',
  '.xlsm',
  '.ods',
];
const _ole = [0xd0, 0xcf, 0x11, 0xe0, 0xa1, 0xb1, 0x1a, 0xe1];

LocalDocumentKind? localDocumentKind(Map<String, dynamic> metadata) {
  final name = '${metadata['filename'] ?? ''}'.toLowerCase();
  final mime = '${metadata['mimeType'] ?? ''}'
      .toLowerCase()
      .split(';')
      .first
      .trim();
  bool ext(List<String> v) => v.any(name.endsWith);
  if (ext(_xls) ||
      mime ==
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet') {
    return null;
  }
  if (ext(const ['.md', '.markdown']) ||
      mime == 'text/markdown' ||
      mime == 'text/x-markdown') {
    return LocalDocumentKind.markdown;
  }
  if (name.endsWith('.csv') ||
      mime == 'text/csv' ||
      mime == 'application/csv') {
    return LocalDocumentKind.csv;
  }
  return LocalDocumentKind.text;
}

class LocalDocumentUnreadable implements Exception {
  const LocalDocumentUnreadable();
  @override
  String toString() => 'LocalDocumentUnreadable';
}

class LocalDocument {
  const LocalDocument({
    required this.data,
    required this.truncated,
    required this.shown,
    required this.totalBytes,
  });

  final Map<String, dynamic> data;
  final bool truncated;
  final int shown, totalBytes;
}

Future<LocalDocument> readLocalDocument(
  File file,
  LocalDocumentKind kind, {
  int maxBytes = localPreviewMaxBytes,
}) async => await file.length() <= _inlineBytes
    ? _read(file.path, kind.index, maxBytes)
    : Isolate.run(() => _read(file.path, kind.index, maxBytes));

LocalDocument _read(String path, int ki, int max) {
  final h = File(path).openSync();
  final Uint8List b;
  final int total;
  try {
    total = h.lengthSync();
    b = h.readSync(total < max ? total : max);
  } finally {
    h.closeSync();
  }
  var end = b.length;
  final trunc = total > end;
  if (trunc) {
    final floor = end > 65536 ? end - 65536 : 0;
    for (var i = end - 1; i >= floor; i--) {
      if (b[i] == 0x0a) {
        end = i + 1;
        break;
      }
    }
  }
  final pre = Uint8List.sublistView(b, 0, end);
  if (_bin(pre)) throw const LocalDocumentUnreadable();
  final String text;
  try {
    text = const Utf8Decoder(allowMalformed: false).convert(pre);
  } on FormatException {
    throw const LocalDocumentUnreadable();
  }
  final s = text.startsWith('\uFEFF') ? text.substring(1) : text;
  if (s.trim().isEmpty) throw const LocalDocumentUnreadable();
  return switch (LocalDocumentKind.values[ki]) {
    LocalDocumentKind.text => LocalDocument(
      data: {'kind': 'text', 'text': s},
      truncated: trunc,
      shown: _lines(s),
      totalBytes: total,
    ),
    LocalDocumentKind.markdown => LocalDocument(
      data: {'kind': 'markdown', 'markdown': s.trim()},
      truncated: trunc,
      shown: _lines(s),
      totalBytes: total,
    ),
    LocalDocumentKind.csv => _csv(s, trunc, total),
  };
}

int _lines(String s) => '\n'.allMatches(s).length + (s.endsWith('\n') ? 0 : 1);

bool _bin(Uint8List b) {
  if (b.length >= 8) {
    var i = 0;
    while (i < 8 && b[i] == _ole[i]) {
      i++;
    }
    if (i == 8) return true;
  }
  final n = b.length < 8192 ? b.length : 8192;
  for (var i = 0; i < n; i++) {
    final v = b[i];
    if (v == 0 || v < 0x09 || (v > 0x0d && v < 0x20 && v != 0x1b)) return true;
  }
  return false;
}

String _delim(String t) {
  final nl = t.indexOf('\n'), first = nl < 0 ? t : t.substring(0, nl);
  var best = ',', most = -1;
  for (final c in const [',', '\t', ';']) {
    final n = c.allMatches(first).length;
    if (n > most) {
      best = c;
      most = n;
    }
  }
  return best;
}

List<List<String>> parseCsv(String text, {int? maxRows}) {
  final d = _delim(text), rows = <List<String>>[], f = StringBuffer();
  var row = <String>[], q = false, any = false;
  void endRow() {
    row.add(f.toString());
    f.clear();
    if (row.any((c) => c.trim().isNotEmpty)) rows.add(row);
    row = [];
    any = false;
  }

  for (var i = 0; i < text.length; i++) {
    if (maxRows != null && rows.length >= maxRows) break;
    final c = text[i];
    if (q) {
      if (c == '"' && i + 1 < text.length && text[i + 1] == '"') {
        f.write('"');
        i++;
      } else if (c == '"') {
        q = false;
      } else {
        f.write(c);
      }
      continue;
    }
    if (c == '"') {
      q = any = true;
    } else if (c == d) {
      row.add(f.toString());
      f.clear();
      any = true;
    } else if (c == '\n') {
      endRow();
    } else if (c != '\r') {
      f.write(c);
      any = true;
    }
  }
  if (any || f.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

LocalDocument _csv(String text, bool trunc, int total) {
  final p = parseCsv(text, maxRows: localCsvMaxRows + 1);
  if (p.isEmpty) throw const LocalDocumentUnreadable();
  final cols = p.fold<int>(0, (m, r) => r.length > m ? r.length : m);
  List<String> clip(List<String> r) =>
      r.length > localCsvMaxColumns ? r.sublist(0, localCsvMaxColumns) : r;
  final rows = [for (final r in p.skip(1).take(localCsvMaxRows)) clip(r)];
  return LocalDocument(
    data: {
      'kind': 'csv',
      'headers': clip(p.first),
      'rows': rows,
      'rowCount': rows.length,
      'columnCount': cols,
    },
    truncated: trunc || p.length > localCsvMaxRows,
    shown: rows.length,
    totalBytes: total,
  );
}
