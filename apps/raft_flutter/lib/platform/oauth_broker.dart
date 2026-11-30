import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:app_links/app_links.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show ValueNotifier;
import 'package:flutter/widgets.dart' show Locale;
import 'package:raft_client/raft_client.dart';
import 'package:url_launcher/url_launcher.dart';

import 'app_window.dart';
import 'oauth_return_page.dart';

class OAuthCallbackFailure extends RaftApiException {
  OAuthCallbackFailure(String? code)
    : code = _tok.hasMatch(code ?? '') ? code!.toLowerCase() : null,
      super('Authentication was not completed. Return to Raft and try again.');
  static final _tok = RegExp(r'^[A-Za-z0-9_.-]{1,64}$');
  @override
  final String? code;
}

class OAuthHandoff {
  const OAuthHandoff(this.code, this.verifier);
  final String code, verifier;
}

String _proof() {
  final r = Random.secure();
  return base64Url
      .encode(List.generate(32, (_) => r.nextInt(256)))
      .replaceAll('=', '');
}

String oauthCodeChallenge(String verifier) => base64Url
    .encode(sha256.convert(ascii.encode(verifier)).bytes)
    .replaceAll('=', '');

class NativeOAuthBroker {
  NativeOAuthBroker({
    Future<void> Function(Uri)? launch,
    this.links,
    bool? android,
    this.helpDelay = const Duration(seconds: 3),
    this.locale,
    Future<void> Function()? presentWindow,
  }) : _present = presentWindow ?? presentAppWindow,
       _launch = launch ?? _open,
       _android = android ?? Platform.isAndroid;

  final Future<void> Function(Uri) _launch;
  final Locale? locale;
  final Future<void> Function() _present;
  final Duration helpDelay;
  // ignore: raft_lints/avoid_unreleased_resource -- Process-wide singleton.
  final ValueNotifier<Uri?> helpUrl = ValueNotifier<Uri?>(null);
  final Stream<Uri>? links;
  final bool _android;
  Uri? _url, returnUri;
  Timer? _tm;
  HttpServer? _srv;
  StreamSubscription<Uri>? _sub;
  Completer<String>? _done;
  String? _nonce, _prov;
  bool _closed = false;

  bool get cancelled => _closed;

  static bool _httpUri(Uri? u) =>
      u != null &&
      (u.isScheme('http') || u.isScheme('https')) &&
      u.host.isNotEmpty;

  static Future<void> _open(Uri u) async {
    if (!_httpUri(u) ||
        !await launchUrl(u, mode: LaunchMode.externalApplication)) {
      throw const RaftApiException(
        'Could not open the authentication browser.',
      );
    }
  }

  Future<OAuthHandoff> begin(
    RaftClient client,
    String provider, {
    String mode = 'login',
  }) async {
    if (_closed || _done != null) {
      throw const RaftApiException(
        'The authentication attempt is no longer active.',
      );
    }
    final c = _done = Completer<String>();
    unawaited(c.future.then<void>((_) {}, onError: (Object _) {}));
    _prov = provider;
    final verifier = _proof();
    try {
      if (_android) {
        returnUri = Uri.parse('raft://oauth/callback');
        _sub = (links ?? AppLinks().uriLinkStream).listen(
          (u) {
            if (u.scheme == 'raft' &&
                u.host == 'oauth' &&
                u.path == '/callback') {
              _accept(u.queryParameters, mode);
            }
          },
          onError: (_) =>
              _fail('Could not receive the authentication callback.'),
        );
      } else {
        _nonce = _proof();
        _srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        returnUri = Uri.parse(
          'http://127.0.0.1:${_srv!.port}/auth/done#state=$_nonce',
        );
        _srv!.listen(
          (r) => _desktop(r, mode),
          onError: (_) =>
              _fail('The authentication callback could not be received.'),
        );
      }
      if (_closed) throw const RaftApiException('Authentication cancelled.');
      final link = mode == 'link';
      final started = await client.request(
        'POST',
        link
            ? '/auth/mobile/oauth/$provider/link/start'
            : '/auth/mobile/oauth/start',
        authorized: link,
        data: {
          if (!link) 'provider': provider,
          'mode': mode,
          if (!link) 'linkOnConflict': true,
          'returnUri': returnUri.toString(),
          'codeChallenge': oauthCodeChallenge(verifier),
        },
      );
      if (_closed) throw const RaftApiException('Authentication cancelled.');
      final url = Uri.tryParse(started['authorizationUrl'] ?? '');
      if (!_httpUri(url)) {
        throw const RaftApiException(
          'The server did not return a valid authentication address.',
        );
      }
      _url = url;
      if (!_android) _tm = Timer(helpDelay, _showHelp);
      try {
        await _launch(url!);
      } catch (_) {
        _showHelp();
      }
      final code = await c.future.timeout(
        const Duration(minutes: 10),
        onTimeout: () => throw const RaftApiException(
          'Authentication expired. Start again.',
        ),
      );
      return OAuthHandoff(code, verifier);
    } finally {
      _clearHelp();
      await _close();
      _done = null;
      _nonce = _prov = null;
      returnUri = null;
    }
  }

  void _showHelp() {
    if (!_closed && _done != null && !_done!.isCompleted) helpUrl.value = _url;
  }

  void _clearHelp() {
    _tm?.cancel();
    _tm = null;
    _url = helpUrl.value = null;
  }

  Future<void> openAgain() async {
    final u = _url;
    if (_closed || u == null) return;
    try {
      await _launch(u);
    } catch (_) {
      _showHelp();
    }
  }

  void _accept(Map<String, String> p, String mode) {
    if (_done == null || _done!.isCompleted) return;
    if (p['provider'] != _prov || p['mode'] != mode) return;
    if (p['error'] != null) {
      _done!.completeError(OAuthCallbackFailure(p['error']));
      return;
    }
    final code = p['code'];
    if (code != null && code.isNotEmpty && code.length <= 2048) {
      _done!.complete(code);
    }
  }

  Future<void> _desktop(HttpRequest req, String mode) async {
    Map<String, String>? acc;
    final res = req.response;
    res.headers
      ..set('Cache-Control', 'no-store')
      ..set('X-Content-Type-Options', 'nosniff');
    if (req.method == 'GET' && req.uri.path == '/auth/done') {
      final p = OAuthReturnPage.render(
        languageCode: locale?.languageCode,
        error: _errParam(req.uri),
      );
      res.headers
        ..contentType = ContentType.html
        ..set('Content-Security-Policy', p.csp)
        ..set('Referrer-Policy', 'no-referrer');
      res.write(p.html);
    } else if (req.method == 'POST' &&
        req.uri.path == '/auth/callback' &&
        (req.headers.value('Origin') == null ||
            req.headers.value('Origin') == 'http://127.0.0.1:${_srv?.port}')) {
      try {
        final b = <int>[];
        await for (final c in req) {
          b.addAll(c);
          if (b.length > 8192) throw const FormatException('too large');
        }
        final m = jsonDecode(utf8.decode(b));
        if (m is! Map ||
            m['state'] != _nonce ||
            m['provider'] != _prov ||
            m['mode'] != mode) {
          res.statusCode = 403;
        } else {
          acc = {
            for (final e in m.entries)
              if (e.value is String) '${e.key}': e.value as String,
          };
          res.statusCode = 200;
        }
      } catch (_) {
        res.statusCode = 400;
      }
    } else {
      res.statusCode = 404;
    }
    await res.close();
    if (acc != null) {
      _accept(acc, mode);
      unawaited(_present().catchError((Object _) {}));
    }
  }

  static String? _errParam(Uri u) {
    try {
      return u.queryParameters['error'];
    } on FormatException {
      return null;
    }
  }

  void _fail(String m) {
    if (_done != null && !_done!.isCompleted) {
      _done!.completeError(RaftApiException(m));
    }
  }

  Future<void> _close() async {
    await _sub?.cancel();
    _sub = null;
    await _srv?.close(force: true);
    _srv = null;
  }

  Future<void> cancel() async {
    _closed = true;
    _clearHelp();
    _fail('Authentication cancelled.');
    await _close();
  }
}
