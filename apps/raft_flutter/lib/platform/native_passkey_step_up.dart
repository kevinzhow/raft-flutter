import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:url_launcher/url_launcher.dart';

import 'content_links.dart';
import 'oauth_broker.dart' show oauthCodeChallenge, oauthCodeVerifier;

bool get supportsNativePasskeyStepUp =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

bool isNativePasskeyStepUpCallback(Uri uri) =>
    uri.scheme == 'raft' &&
    uri.authority == 'login' &&
    uri.path == '/callback' &&
    !uri.hasFragment;

/// Receives one browser result for the current lost-device verification.
/// The verifier and callback code live only for this attempt.
class NativePasskeyStepUp {
  static const _returnUri = 'raft://login/callback';
  static final _code = RegExp(r'^[A-Za-z0-9_-]{43}$');

  final _result = Completer<Uri?>();
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    if (!_result.isCompleted) _result.complete(null);
  }

  Future<bool> verifyLostDevice(
    RaftClient client, {
    required bool Function() accepts,
  }) async {
    final generation = client.authenticationGeneration;
    bool current() =>
        !_cancelled &&
        accepts() &&
        client.authenticationGeneration == generation;
    if (!current()) return false;

    final verifier = oauthCodeVerifier();
    final started = await client.post(
      '/auth/app-login/step-up/start',
      data: {
        'returnUri': _returnUri,
        'codeChallenge': oauthCodeChallenge(verifier),
        'codeChallengeMethod': 'S256',
        'clientId': 'raft-app',
        'action': 'session_revoke',
      },
    );
    if (!current()) return false;
    final request = started is Map ? started['requestId'] : null;
    final rawUrl = started is Map ? started['stepUpUrl'] : null;
    final url = rawUrl is String ? Uri.tryParse(rawUrl) : null;
    final webOrigins = ContentLinks.loginWebOriginsFor(
      client.origin,
      ContentLinks.originFor(client.origin),
    );
    if (request is! String ||
        request.isEmpty ||
        url == null ||
        url.scheme != 'https' ||
        url.host.isEmpty ||
        url.userInfo.isNotEmpty ||
        !webOrigins.any((origin) => origin.origin == url.origin) ||
        url.path != '/login/app/verify' ||
        url.queryParametersAll['request']?.singleOrNull != request ||
        url.hasFragment) {
      throw const RaftApiException('Could not open the verification page.');
    }

    final subscription = AppLinks().uriLinkStream.listen((uri) {
      if (_result.isCompleted ||
          !isNativePasskeyStepUpCallback(uri) ||
          uri.queryParametersAll['requestId']?.singleOrNull != request) {
        return;
      }
      final code = uri.queryParametersAll['code']?.singleOrNull;
      final error = uri.queryParametersAll['error']?.singleOrNull;
      final verified =
          code != null &&
          _code.hasMatch(code) &&
          !uri.queryParameters.containsKey('error');
      final failed =
          (error == 'access_denied' || error == 'expired') &&
          !uri.queryParameters.containsKey('code');
      if (verified || failed) {
        _result.complete(uri);
      }
    }, onError: (Object _) => cancel());
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw const RaftApiException('Could not open the verification page.');
      }
      final result = await _result.future.timeout(
        const Duration(minutes: 5),
        onTimeout: () => throw const RaftApiException('Verification expired.'),
      );
      if (result == null || !current()) return false;
      final params = result.queryParameters;
      if (params['error'] == 'access_denied') return false;
      if (params['error'] == 'expired') {
        throw const RaftApiException('Verification expired.');
      }
      final completed = await client.post(
        '/auth/app-login/step-up/complete',
        data: {
          'code': params['code'],
          'codeVerifier': verifier,
          'returnUri': _returnUri,
        },
      );
      if (!current()) return false;
      if (completed is! Map || completed['verified'] != true) {
        throw const RaftApiException('Could not complete verification.');
      }
      return true;
    } finally {
      cancel();
      // Release the listener immediately. Platform stream teardown can finish
      // after the verified result reaches the form.
      unawaited(subscription.cancel());
    }
  }
}
