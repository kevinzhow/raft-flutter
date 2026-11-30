import 'dart:io';

bool _isAudio(String p) =>
    p == 'ao' || p.startsWith('ao/') || p == 'ad' || p.startsWith('ad/');

bool isMediaEvidencePrefix(String p) =>
    p == 'ffmpeg' ||
    p == 'stream' ||
    p == 'file' ||
    p == 'demux' ||
    p == 'cplayer' ||
    p.startsWith('lavf');

void writeMediaStderr(String line) {
  try {
    stderr.writeln(line);
  } on Object {
    // Best effort when stderr is closed.
  }
}

bool isPlaybackFailure(
  String level,
  String prefix,
  String text, {
  bool video = true,
}) {
  final lower = text.toLowerCase();
  if (!video &&
      prefix == 'cplayer' &&
      lower.contains('could not open/initialize audio device')) {
    return true;
  }
  if (_isAudio(prefix)) return false;
  if (level == 'fatal') return true;
  if (level != 'error') return false;
  if (prefix == 'vo' ||
      prefix.startsWith('vo/') ||
      prefix == 'file' ||
      prefix == 'stream' ||
      prefix == 'demux') {
    return true;
  }
  if (prefix == 'cplayer') {
    return lower.contains('failed to recognize file format') ||
        lower.contains('errors when loading file') ||
        lower.contains('opening failed') ||
        lower.contains('error opening/initializing the selected video_out');
  }
  if (prefix == 'vd') {
    return lower.contains('failed to initialize a decoder') ||
        lower.contains('no decoder');
  }
  return false;
}

final _urlRe = RegExp(
  r'(https?|ftp|rtsp|rtmp|file)://[^\s"<>]+',
  caseSensitive: false,
);
final _unixHomeRe = RegExp(r'/(home|Users)/[^/\s"]+');
final _winHomeRe = RegExp(r'([A-Za-z]:\\Users\\)[^\\\s"]+');
final _appDataRe = RegExp(r'(/data/(?:user/\d+|data)/)[^/\s"]+');
final _hwdecRe = RegExp(r'^[a-z0-9]+(-[a-z0-9]+)*$');
final _tokenStripRe = RegExp(r'[^A-Za-z0-9_.,+-]');

String sanitizeMediaLog(String text, {int maxLength = 300}) {
  var out = text
      .replaceAllMapped(_urlRe, (m) {
        final uri = Uri.tryParse(m.group(0)!);
        if (uri == null || uri.scheme.isEmpty) return '[url]';
        if (uri.scheme.toLowerCase() == 'file') return '[local file]';
        final port = uri.hasPort ? ':${uri.port}' : '';
        return '${uri.scheme}://${uri.host}$port/[path]';
      })
      .replaceAllMapped(_unixHomeRe, (m) => '/${m.group(1)}/~')
      .replaceAllMapped(_winHomeRe, (m) => '${m.group(1)}~')
      .replaceAllMapped(_appDataRe, (m) => '${m.group(1)}~');
  return out.length > maxLength ? '${out.substring(0, maxLength)}...' : out;
}

String formatMediaLog(String level, String prefix, String text) =>
    'raft.media: [$level] $prefix: ${sanitizeMediaLog(text)}';

class MediaLogLimiter {
  MediaLogLimiter({this.limit = 120});
  final int limit;
  int _written = 0, _suppressed = 0;
  String? _last;
  int get suppressed => _suppressed;

  String? admit(String line) {
    if (line == _last) {
      _suppressed++;
      return null;
    }
    _last = line;
    if (_written >= limit) return null;
    return ++_written == limit
        ? '$line\nraft.media: further log lines suppressed'
        : line;
  }
}

const linuxHwdecVariable = 'RAFT_LINUX_HWDEC';

String? parseLinuxHwdec(String? raw) {
  final value = raw?.trim().toLowerCase() ?? '';
  if (value.isEmpty || value == 'no') return null;
  final entries = value.split(',').map((e) => e.trim()).toList();
  for (final e in entries) {
    if (!_hwdecRe.hasMatch(e) ||
        (!e.endsWith('-copy') && e != 'auto-copy' && e != 'auto-copy-safe')) {
      return null;
    }
  }
  return entries.join(',');
}

String formatHwdecLog({
  required String requested,
  String? current,
  String? codec,
  int? width,
  int? height,
}) {
  String tok(String? v) {
    final c = (v ?? '').replaceAll(_tokenStripRe, '');
    return c.isEmpty ? 'unknown' : c;
  }

  final sz = width != null && height != null && width > 0 && height > 0
      ? '${width}x$height'
      : 'unknown';
  return 'raft.media: hwdec requested=${tok(requested)} '
      'current=${tok(current)} codec=${tok(codec)} $sz';
}
