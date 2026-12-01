import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:raft_ui/raft_ui.dart' show raftStaticHtmlMaxChars;

import 'attachment_http.dart';

Uri attachmentHtmlPreviewUri(String value, String origin, String id) {
  final uri = Uri.tryParse(value), base = Uri.tryParse(origin);
  if (uri == null ||
      base == null ||
      !['https', 'http'].contains(uri.scheme) ||
      !['https', 'http'].contains(base.scheme) ||
      uri.origin != base.origin ||
      uri.userInfo.isNotEmpty ||
      uri.hasFragment ||
      uri.path != '/api/attachments/$id/html-preview' ||
      uri.queryParameters['previewToken']?.isNotEmpty != true ||
      uri.queryParameters.keys.any(
        (key) => !{'previewToken', 'serverId'}.contains(key),
      )) {
    throw const FormatException('The HTML preview URL is unavailable.');
  }
  return uri;
}

bool attachmentHtmlSandboxed(String? value) {
  if (value == null) return false;
  final directives = <String, List<String>>{};
  for (final part in value.toLowerCase().split(';')) {
    final words = part.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) continue;
    if (directives.containsKey(words.first)) return false;
    directives[words.first] = words.skip(1).toList();
  }
  final sandbox = directives['sandbox'];
  if (sandbox == null ||
      sandbox.length != 1 ||
      sandbox.single != 'allow-scripts') {
    return false;
  }
  return [
    'default-src',
    'connect-src',
    'object-src',
    'base-uri',
    'form-action',
    'worker-src',
  ].every((key) => directives[key]?.join(' ') == "'none'");
}

class AttachmentHtmlTooLarge extends FormatException {
  const AttachmentHtmlTooLarge(this.limit, [this.size])
    : super('The HTML is too large for a native preview.');
  final int limit;
  final int? size;
}

class AttachmentHtmlNotIsolated extends FormatException {
  const AttachmentHtmlNotIsolated()
    : super('The server did not provide an isolated HTML preview.');
}

enum AttachmentHtmlNavigationAction { allow, external, block }

({AttachmentHtmlNavigationAction action, Uri? link}) attachmentHtmlNavigation(
  String url,
  Uri preview,
  String origin,
) {
  final target = Uri.tryParse(url);
  if (target != null &&
      target.scheme == preview.scheme &&
      target.host == preview.host &&
      target.port == preview.port &&
      target.path == preview.path &&
      target.query == preview.query &&
      target.userInfo.isEmpty) {
    return (action: AttachmentHtmlNavigationAction.allow, link: null);
  }
  final link = attachmentHtmlExternalLink(url, origin);
  return link == null
      ? (action: AttachmentHtmlNavigationAction.block, link: null)
      : (action: AttachmentHtmlNavigationAction.external, link: link);
}

class AttachmentHtmlLoader {
  AttachmentHtmlLoader({Dio? dio})
    : dio = dio ?? AttachmentHttp.shared,
      _shared = dio == null;
  final Dio dio;
  final bool _shared;

  static const maxBytes = raftStaticHtmlMaxChars;

  Future<String?> load(
    Uri uri, {
    required CancelToken cancel,
    required bool Function() authorized,
    void Function(int received, int? total)? onProgress,
  }) async {
    if (!authorized() || cancel.isCancelled) return null;
    int? oversize;
    final Response<List<int>> response;
    try {
      response = await dio.get<List<int>>(
        uri.toString(),
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
        ),
        onReceiveProgress: (received, total) {
          if (received > maxBytes || total > maxBytes) {
            oversize = total > maxBytes ? total : received;
            cancel.cancel();
          } else if (!authorized()) {
            cancel.cancel();
          } else {
            onProgress?.call(received, total > 0 ? total : null);
          }
        },
      );
    } on DioException {
      if (oversize != null) throw AttachmentHtmlTooLarge(maxBytes, oversize);
      rethrow;
    }
    final bytes = response.data;
    if (bytes == null) {
      throw const FormatException('The HTML preview could not be loaded.');
    }
    try {
      if (!authorized() || cancel.isCancelled) return null;
      if (bytes.length > maxBytes) {
        throw AttachmentHtmlTooLarge(maxBytes, bytes.length);
      }
      if (!attachmentHtmlSandboxed(
        response.headers.value('content-security-policy'),
      )) {
        throw const AttachmentHtmlNotIsolated();
      }
      return utf8.decode(bytes, allowMalformed: true);
    } finally {
      bytes.fillRange(0, bytes.length, 0);
    }
  }

  Future<bool> verify(
    Uri uri, {
    required CancelToken cancel,
    required bool Function() authorized,
  }) async {
    if (!authorized() || cancel.isCancelled) return false;
    final response = await dio.get<ResponseBody>(
      uri.toString(),
      cancelToken: cancel,
      options: Options(
        responseType: ResponseType.stream,
        followRedirects: false,
      ),
    );
    await response.data?.stream.listen((_) {}).cancel();
    return authorized() &&
        !cancel.isCancelled &&
        attachmentHtmlSandboxed(
          response.headers.value('content-security-policy'),
        );
  }

  void dispose() {
    if (!_shared) dio.close(force: true);
  }
}

Uri? attachmentHtmlExternalLink(String raw, String origin) {
  if (raw.length > 4096) return null;
  final uri = Uri.tryParse(raw.trim());
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.userInfo.isNotEmpty ||
      uri.port != 443 ||
      uri.host.isEmpty) {
    return null;
  }
  final host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
  if (!host.contains('.') ||
      host == 'localhost' ||
      host.contains(':') ||
      RegExp(r'^\d+(\.\d+){3}$').hasMatch(host) ||
      [
        '.home',
        '.internal',
        '.invalid',
        '.lan',
        '.local',
        '.localhost',
        '.test',
      ].any(host.endsWith) ||
      host == Uri.tryParse(origin)?.host.toLowerCase() ||
      {
        'api.raft.build',
        'api.slock.ai',
        'app.raft.build',
        'app.slock.ai',
        'staging.slock.ai',
        'botiverse.dev',
      }.contains(host) ||
      host.endsWith('.botiverse.dev')) {
    return null;
  }
  const sensitive = {
    'access_token',
    'accesstoken',
    'auth_token',
    'preview_token',
    'previewtoken',
    'refresh_token',
    'refreshtoken',
    'token',
  };
  if (uri.queryParameters.keys.any(
    (k) => sensitive.contains(k.toLowerCase()),
  )) {
    return null;
  }
  final fragment = Uri(query: uri.fragment);
  if (fragment.queryParameters.keys.any(
    (k) => sensitive.contains(k.toLowerCase()),
  )) {
    return null;
  }
  return uri;
}
