import 'package:raft_client/raft_client.dart';

import 'feature_flag_client_facts.dart';

const raftOAuthDefaultAllowedScopes = ['openid', 'profile', 'identity'];

List<String> _strings(Object? raw) => raw is List
    ? [
        for (final value in raw)
          if (value is String && value.isNotEmpty) value,
      ]
    : const [];

String? _text(Object? raw) => raw is String && raw.isNotEmpty ? raw : null;

List<String> effectiveAllowedOAuthScopes(Object? allowedScopes) {
  final scopes = _strings(allowedScopes);
  return scopes.isEmpty ? [...raftOAuthDefaultAllowedScopes] : scopes;
}

class AppInstallExpectation {
  const AppInstallExpectation({
    required this.scopes,
    required this.groups,
    this.textRevisionId,
  });

  factory AppInstallExpectation.of({
    required Object? allowedScopes,
    required Object? groups,
    required Object? textRevisionId,
    required bool promptTextConsent,
  }) => AppInstallExpectation(
    scopes: effectiveAllowedOAuthScopes(allowedScopes),
    groups: _strings(groups),
    textRevisionId: promptTextConsent ? _text(textRevisionId) : null,
  );

  final List<String> scopes, groups;
  final String? textRevisionId;

  Map<String, Object?> get body => {
    'expected_scopes': scopes,
    'expected_groups': groups,
    'expected_text_revision_id': ?textRevisionId,
  };
}

Future<bool> appPromptTextConsent(RaftClient client, String serverId) async {
  const key = RaftFeatureFlags.appPromptTextConsent;
  try {
    final flags = await client.post(
      '/feature-flags/evaluate',
      data: featureFlagEvaluateBody(keys: const [key], serverId: serverId),
    );
    return flags is Map &&
        flags['evaluations'] is List &&
        (flags['evaluations'] as List).any(
          (f) => f is Map && f['key'] == key && f['enabled'] == true,
        );
  } on RaftApiException {
    return false;
  }
}

String? appInstallRefusal(
  Object error, {
  required String? sentTextRevisionId,
  required String permissionsChanged,
}) {
  if (error is! RaftApiException) return null;
  final code = error.details['code'];
  if (error.status == 400 && code == 'EXPECTED_PERMISSIONS_REQUIRED') {
    return "This page is out of date. Reload it, review the app's "
        'permissions, then try again.';
  }
  if (error.status != 409 || code != 'APP_PERMISSIONS_CHANGED') return null;
  final revision = _text(error.details['current_text_revision_id']);
  return sentTextRevisionId != null &&
          revision != null &&
          revision != sentTextRevisionId
      ? 'The text this app adds to agent prompts just changed. Review the '
            'current text, then try again.'
      : permissionsChanged;
}

bool isAppPermissionsChanged(Object error) =>
    error is RaftApiException &&
    error.status == 409 &&
    error.details['code'] == 'APP_PERMISSIONS_CHANGED';

({List<String> scopes, List<String> groups, String? textRevisionId})?
appPermissionsChangedCurrent(Object error) {
  if (error is! RaftApiException || !isAppPermissionsChanged(error)) {
    return null;
  }
  final scopes = error.details['current_scopes'];
  final groups = error.details['current_groups'];
  if (scopes is! List || groups is! List) return null;
  return (
    scopes: _strings(scopes),
    groups: _strings(groups),
    textRevisionId: _text(error.details['current_text_revision_id']),
  );
}
