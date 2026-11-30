import 'package:flutter/services.dart' show PlatformException;

import 'attachment_player_log.dart';

enum MediaFailureKind {
  proxyUnreachable,
  proxyAuth,
  network,
  expired,
  notFound,
  unsupported,
  unknown,
}

class MediaFailure {
  const MediaFailure(this.kind, {this.proxy, this.cause = ''});
  final MediaFailureKind kind;
  final String? proxy;
  final String cause;

  bool get worthResigning =>
      kind == MediaFailureKind.expired || kind == MediaFailureKind.unknown;

  String get logLine =>
      'class=${kind.name}${proxy == null ? '' : ' proxy=$proxy'}'
      '${cause.isEmpty ? '' : ' cause="$cause"'}';

  MediaFailure withProxy(String? value) =>
      MediaFailure(kind, proxy: value, cause: cause);

  @override
  String toString() => 'MediaFailure($logLine)';
}

class MediaPlaybackException implements Exception {
  const MediaPlaybackException(this.failure);
  final MediaFailure failure;
  @override
  String toString() => 'MediaPlaybackException(${failure.logLine})';
}

MediaFailure failureOfError(Object error, {String? proxy}) =>
    error is MediaPlaybackException
    ? error.failure
    : classifyMediaError(error, proxy: proxy) ??
          MediaFailure(
            MediaFailureKind.unknown,
            cause: sanitizeMediaLog(mediaErrorText(error)),
          );

String mediaErrorText(Object error) => error is PlatformException
    ? '${error.code} ${error.message ?? ''} ${error.details ?? ''}'
    : '$error';

MediaFailure? classifyMediaError(Object error, {String? proxy}) =>
    classifyMediaText(mediaErrorText(error), proxy: proxy);

final _statusRe = RegExp(
  r'(?:http(?:/\d(?:\.\d)?)?(?: error)?|response code|status(?: code)?|bad_http_status|error)[\s:=(-]*(\d{3})\b',
);
final _tcpRe = RegExp(r'tcp://([^\s/:]+|\[[^\]]+\]):(\d+)');
final _resolveRe = RegExp(r'resolve (?:hostname |host )?([^\s:]+)');
final _appleNetRe = RegExp(
  r'nsurlerrordomain[^\d-]*-(1001|1003|1004|1005|1009|1018|1200|1201|1202|1203|1204|1205|1206)\b',
);
final _connRe = RegExp(
  'no route to host|connection refused|network is unreachable|'
  'host is unreachable|connection timed out|timed out|timeout|'
  'name or service not known|failed to resolve|could not resolve|'
  'unable to resolve|temporary failure in name resolution|'
  'nodename nor servname|unknownhostexception|connectexception|'
  'failed to connect|connection reset|connection closed|broken pipe|'
  'network_connection|sockettimeoutexception|sockettimeout|unreachable|'
  'cleartext http traffic|internet connection appears to be offline|'
  'could not connect to the server|hostname could not be found|'
  'network connection was lost|request timed out|cannot find host',
);
final _tlsRe = RegExp(r'ssl|tls|certificate|handshake');
final _unsupRe = RegExp(
  'failed to recognize file format|unrecognized file format|unknown format|'
  'invalid data found when processing input|moov atom not found|no decoder|'
  'failed to initialize a decoder|unsupported|not supported|'
  'error_code_parsing_|error_code_decoder_|error_code_decoding_|'
  'error_code_audio_track|parserexception|unrecognizedinputformatexception|'
  'none of the available extractors|decoderinitializationexception|mediacodec|'
  'format_supported=no|no audio or video data|cannot open|cannot decode|'
  'avfoundationerrordomain error -11828|avfoundationerrordomain error -11829|'
  'avfoundationerrordomain error -11821|media format is not supported',
);

MediaFailure? classifyMediaText(String text, {String? proxy}) {
  final lower = sanitizeMediaLog(text, maxLength: 600).toLowerCase();
  MediaFailure make(MediaFailureKind kind, {bool proxyBlame = false}) =>
      MediaFailure(
        kind,
        proxy: proxyBlame ? proxy : null,
        cause: sanitizeMediaLog(text),
      );

  var status = int.tryParse(_statusRe.firstMatch(lower)?.group(1) ?? '');
  if (status == null) {
    if (lower.contains('proxy authentication required')) {
      status = 407;
    } else if (lower.contains('forbidden') ||
        (lower.contains('coremediaerrordomain') && lower.contains('-12660'))) {
      status = 403;
    } else if (lower.contains('unauthorized')) {
      status = 401;
    } else if ((lower.contains('http') && lower.contains('not found')) ||
        lower.contains('filenotfoundexception') ||
        lower.contains('error_code_io_file_not_found') ||
        (lower.contains('coremediaerrordomain') && lower.contains('-12938')) ||
        (lower.contains('nsurlerrordomain') && lower.contains('-1100'))) {
      status = 404;
    }
  }
  if (status != null) {
    if (status == 407) {
      return make(MediaFailureKind.proxyAuth, proxyBlame: proxy != null);
    }
    if (status == 401 || status == 403 || status == 410) {
      return make(MediaFailureKind.expired);
    }
    if (status == 404) return make(MediaFailureKind.notFound);
    if (status == 429 || status >= 500) return make(MediaFailureKind.network);
  }

  if (_connRe.hasMatch(lower) || _appleNetRe.hasMatch(lower)) {
    final dialed = proxy?.toLowerCase();
    var proxyBlame = dialed != null, namedProxy = false;
    if (dialed != null) {
      final target = _tcpRe.firstMatch(lower);
      if (target != null) {
        proxyBlame = namedProxy =
            '${target.group(1)}:${target.group(2)}' == dialed;
      } else {
        final resolved = _resolveRe.firstMatch(lower)?.group(1);
        if (resolved != null) proxyBlame = dialed.startsWith('$resolved:');
      }
    }
    if (_tlsRe.hasMatch(lower)) return make(MediaFailureKind.network);
    if (!namedProxy &&
        (lower.contains('timed out') ||
            lower.contains('timeout') ||
            lower.contains('cleartext'))) {
      return make(MediaFailureKind.network);
    }
    return make(
      proxyBlame ? MediaFailureKind.proxyUnreachable : MediaFailureKind.network,
      proxyBlame: proxyBlame,
    );
  }
  return _unsupRe.hasMatch(lower) ? make(MediaFailureKind.unsupported) : null;
}
