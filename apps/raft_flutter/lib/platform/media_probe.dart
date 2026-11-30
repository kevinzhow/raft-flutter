import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/system_proxy.dart';

import 'attachment_http.dart';
import 'attachment_player_log.dart';
import 'media_failure.dart';

class MediaDiagnosis {
  MediaDiagnosis._();

  @visibleForTesting
  static Future<MediaFailure?> Function(
    Uri url,
    Map<String, String> headers,
    String? proxy,
  )
  probe = _httpProbe;

  @visibleForTesting
  static Future<String?> Function(String authority) proxyConnect =
      _connectProxy;

  static String? proxyFor(Uri url, {required bool playerFollowsApp}) {
    try {
      final status = SystemProxy.instance.status(url);
      if (status.proxy == null) return null;
      if (!playerFollowsApp &&
          status.source != ProxySource.system &&
          status.source != ProxySource.pac) {
        return null;
      }
      return status.proxy;
    } on Object {
      return null;
    }
  }

  static Future<MediaFailure> diagnose({
    required String text,
    Uri? url,
    Map<String, String> headers = const {},
    required bool playerFollowsApp,
    bool started = false,
  }) async {
    final proxy = url == null
        ? null
        : proxyFor(url, playerFollowsApp: playerFollowsApp);
    final decided = classifyMediaText(text, proxy: proxy);
    if (decided != null) return decided;
    final cause = sanitizeMediaLog(text);
    if (url == null || (url.scheme != 'http' && url.scheme != 'https')) {
      return MediaFailure(MediaFailureKind.unknown, cause: cause);
    }
    String joinCause(String extra) => cause.isEmpty ? extra : '$cause | $extra';
    if (proxy != null) {
      final why = await proxyConnect(proxy);
      if (why != null) {
        return MediaFailure(
          MediaFailureKind.proxyUnreachable,
          proxy: proxy,
          cause: joinCause('proxy connect: $why'),
        );
      }
    }
    MediaFailure? probed;
    try {
      probed = await probe(url, headers, proxy);
    } on Object {
      probed = null;
    }
    if (probed == null) {
      return MediaFailure(MediaFailureKind.unknown, cause: cause);
    }
    final kind = probed.kind == MediaFailureKind.unsupported && started
        ? MediaFailureKind.network
        : probed.kind;
    return MediaFailure(
      kind,
      proxy: probed.proxy,
      cause: joinCause('probe: ${probed.cause}'),
    );
  }

  static Future<String?> _connectProxy(String authority) async {
    final colon = authority.lastIndexOf(':');
    final port = int.tryParse(authority.substring(colon + 1));
    if (colon <= 0 || port == null) return null;
    var host = authority.substring(0, colon);
    if (host.startsWith('[') && host.endsWith(']')) {
      host = host.substring(1, host.length - 1);
    }
    try {
      (await Socket.connect(
        host,
        port,
        timeout: const Duration(seconds: 5),
      )).destroy();
      return null;
    } on SocketException catch (error) {
      // ignore: raft_lints/avoid_caught_exception_text -- The OS reason a TCP connect to the proxy failed; it becomes the sanitized cause line of a MediaFailure, which only the journal shows. The user sees one of the fixed media failure messages.
      return error.osError?.message ?? error.message;
    } on TimeoutException {
      return 'connection timed out';
    } on Object {
      return null;
    }
  }

  static Future<MediaFailure?> _httpProbe(
    Uri url,
    Map<String, String> headers,
    String? proxy,
  ) async {
    final cancel = CancelToken();
    try {
      final res = await AttachmentHttp.shared
          .get<ResponseBody>(
            url.toString(),
            cancelToken: cancel,
            options: Options(
              responseType: ResponseType.stream,
              headers: {...headers, 'range': 'bytes=0-1023'},
              validateStatus: (_) => true,
              followRedirects: true,
              receiveTimeout: const Duration(seconds: 8),
            ),
          )
          .timeout(const Duration(seconds: 10));
      final code = res.statusCode ?? 0;
      cancel.cancel('probe done');
      return probeStatus(code, proxy: proxy);
    } on DioException catch (error) {
      return probeError(error, proxy: proxy);
    } on TimeoutException {
      return const MediaFailure(
        MediaFailureKind.network,
        cause: 'probe timed out',
      );
    } on Object {
      return null;
    }
  }

  @visibleForTesting
  static MediaFailure probeStatus(int code, {String? proxy}) {
    final cause = 'HTTP $code';
    if (code >= 200 && code < 300) {
      return MediaFailure(MediaFailureKind.unsupported, cause: cause);
    }
    return switch (code) {
      407 => MediaFailure(
        MediaFailureKind.proxyAuth,
        proxy: proxy,
        cause: cause,
      ),
      401 || 403 || 410 => MediaFailure(MediaFailureKind.expired, cause: cause),
      404 => MediaFailure(MediaFailureKind.notFound, cause: cause),
      416 => MediaFailure(MediaFailureKind.unsupported, cause: cause),
      _ => MediaFailure(MediaFailureKind.network, cause: cause),
    };
  }

  @visibleForTesting
  static MediaFailure probeError(DioException error, {String? proxy}) {
    final inner = error.error;
    final cause = sanitizeMediaLog(
      '${error.type.name} ${inner ?? error.message ?? ''}',
    );
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
      case DioExceptionType.badCertificate:
        return MediaFailure(MediaFailureKind.network, cause: cause);
      case DioExceptionType.connectionError:
      case DioExceptionType.unknown:
        if (inner is HandshakeException || inner is TlsException) {
          return MediaFailure(MediaFailureKind.network, cause: cause);
        }
        final text = '$inner'.toLowerCase();
        if (text.contains('407') || text.contains('proxy authentication')) {
          return MediaFailure(
            MediaFailureKind.proxyAuth,
            proxy: proxy,
            cause: cause,
          );
        }
        if (inner is SocketException ||
            error.type == DioExceptionType.connectionError ||
            text.contains('tunnel')) {
          return MediaFailure(
            proxy == null
                ? MediaFailureKind.network
                : MediaFailureKind.proxyUnreachable,
            proxy: proxy,
            cause: cause,
          );
        }
        return MediaFailure(MediaFailureKind.unknown, cause: cause);
      case DioExceptionType.badResponse:
      case DioExceptionType.cancel:
        return MediaFailure(MediaFailureKind.unknown, cause: cause);
    }
  }
}
