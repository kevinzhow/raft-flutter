import 'package:raft_client/raft_client.dart';

const agentMissingAtProviderCode = 'agent_connection_agent_missing_at_provider';

const connectorDisconnectPartialCode =
    'agent_connection_connector_disconnect_partial';

String agentConnectionPath(String agentId, [String provider = 'github']) =>
    '/agents/${Uri.encodeComponent(agentId)}/connections/$provider';

String agentConnectorPath(
  String agentId,
  String connectorId, [
  String provider = 'github',
]) =>
    '${agentConnectionPath(agentId, provider)}/connectors/${Uri.encodeComponent(connectorId)}';

const disconnectNotClearedCode = 'agent_connection_disconnect_not_cleared';

const providerRefusedCode = 'agent_connection_provider_refused';

const connectorNotFoundCode = 'agent_connection_connector_not_found';

const connectorForbiddenCode = 'agent_connection_connector_forbidden';

const connectionOwnerRequiredCode = 'agent_connection_owner_required';

final githubAuthorizedAppsUrl = Uri.parse(
  'https://github.com/settings/applications',
);

String? connectionErrorCode(Object? error) {
  if (error is! RaftApiException) return null;
  final code = error.details['code'];
  return code is String ? code : null;
}

Object? _refusalField(Object? error, String key) {
  if (error is! RaftApiException) return null;
  final nested = error.details['details'];
  if (nested is Map && nested[key] != null) return nested[key];
  return error.details[key];
}

String? providerRefusalReason(Object? error) {
  final message = _refusalField(error, 'providerMessage');
  return message is String && message.trim().isNotEmpty ? message : null;
}

String? providerRefusalSentence(Object? error) {
  if (connectionErrorCode(error) != providerRefusedCode) return null;
  final raftError = error as RaftApiException;
  final sentence = raftError.structured ? raftError.message.trim() : '';
  return sentence.isNotEmpty ? sentence : providerRefusalReason(error);
}

String? refusalDetails(Object? error) {
  if (error is! RaftApiException) return null;
  final status = _refusalField(error, 'providerStatus');
  final code = _refusalField(error, 'providerCode');
  final head = [
    if (status is num) '${status.toInt()}',
    if (code is String && code.isNotEmpty) code,
  ].join(' ');
  final text = [
    if (head.isNotEmpty) head,
    ?providerRefusalReason(error),
  ].join(': ');
  return text.isEmpty ? null : text;
}

bool saysRevokeOnGithub(Object? body) {
  if (body is RaftApiException) return body.details['revokeOnGithub'] == true;
  return body is Map && body['revokeOnGithub'] == true;
}

class GithubAccess {
  const GithubAccess({this.access, this.short = const [], this.granted});
  final String? access;
  final List<String> short;
  final List<String>? granted;
}

bool _covers(List<String> granted, String scope) {
  if (granted.contains(scope)) return true;
  if ((scope == 'public_repo' || scope.startsWith('repo:')) &&
      granted.contains('repo')) {
    return true;
  }
  final read = RegExp(r'^read:(.+)$').firstMatch(scope);
  return read != null &&
      (granted.contains('write:${read[1]}') ||
          granted.contains('admin:${read[1]}'));
}

GithubAccess describeGithubAccess(
  List<String>? scopes,
  List<String>? requestedScopes,
) {
  if (scopes == null) return const GithubAccess();
  if (scopes.isEmpty) return GithubAccess(granted: scopes);
  final access = scopes.contains('repo')
      ? 'private'
      : scopes.contains('public_repo')
      ? 'public'
      : null;
  return GithubAccess(
    access: access,
    short: [
      if (requestedScopes != null)
        for (final s in requestedScopes)
          if (!_covers(scopes, s)) s,
    ],
    granted: scopes,
  );
}

List<String>? _scopeList(Object? v) => v is List
    ? [
        for (final s in v)
          if (s is String) s,
      ]
    : null;

String? _text(Object? v) => v is String && v.isNotEmpty ? v : null;

class AgentConnector {
  const AgentConnector({
    required this.id,
    required this.account,
    required this.current,
    required this.canManage,
    required this.creatorName,
    this.oauthStatus,
    this.lastCheckError,
    this.lastCheckedAt,
    this.scopes,
    this.requestedScopes,
    this.assignable,
    this.createdAt,
  });

  final String id;
  final String? account;

  final bool current;

  final bool canManage;

  final String? creatorName;

  final String? oauthStatus;
  final String? lastCheckError, lastCheckedAt, createdAt;

  final List<String>? scopes, requestedScopes;

  final bool? assignable;

  bool get canAssign => canManage && assignable != false;

  bool get wantsPrivate =>
      (requestedScopes?.contains('repo') ?? false) ||
      (scopes?.contains('repo') ?? false);

  static AgentConnector? parse(Object? json) {
    if (json is! Map || json['id'] is! String) return null;
    final creator = json['creator'];
    return AgentConnector(
      id: json['id'] as String,
      account: _text(json['account']),
      current: json['current'] == true,
      canManage: json['canManage'] == true,
      creatorName: creator is Map
          ? _text(creator['displayName']) ?? _text(creator['name'])
          : null,
      oauthStatus: _text(json['oauthStatus']),
      lastCheckError: _text(json['lastCheckError']),
      lastCheckedAt: _text(json['lastCheckedAt']),
      scopes: _scopeList(json['scopes']),
      requestedScopes: _scopeList(json['requestedScopes']),
      assignable: json['assignable'] is bool
          ? json['assignable'] as bool
          : null,
      createdAt: _text(json['createdAt']),
    );
  }
}

class AgentConnectionStatus {
  const AgentConnectionStatus({
    required this.connected,
    required this.account,
    required this.connectedAt,
    required this.connectedByName,
    required this.scopes,
    required this.connectorId,
    required this.connectors,
    this.requestedScopes,
    this.oauthStatus,
    this.lastCheckError,
    this.lastCheckedAt,
    this.canConnectNew = true,
  });

  final bool connected;
  final String? account, connectedAt, connectedByName, connectorId;
  final List<String> scopes;
  final List<AgentConnector> connectors;

  final List<String>? requestedScopes;
  final String? oauthStatus, lastCheckError, lastCheckedAt;

  final bool canConnectNew;

  AgentConnector? get current {
    if (!connected) return null;
    for (final c in connectors) {
      if (c.id == connectorId) return c;
    }
    for (final c in connectors) {
      if (c.current) return c;
    }
    return null;
  }

  AgentConnector? get attached {
    final c = current;
    if (c != null) return c;
    for (final c in connectors) {
      if (c.current) return c;
    }
    return null;
  }

  bool get needsReconnect =>
      oauthStatus == 'error' || attached?.oauthStatus == 'error';

  static AgentConnectionStatus? parse(Object? json) {
    if (json is! Map || json['supported'] != true) return null;
    final by = json['connectedBy'];
    return AgentConnectionStatus(
      connected: json['connected'] == true,
      account: _text(json['account']),
      connectedAt: _text(json['connectedAt']),
      connectedByName: by is Map ? _text(by['name']) ?? _text(by['id']) : null,
      scopes: _scopeList(json['scopes']) ?? const [],
      requestedScopes: _scopeList(json['requestedScopes']),
      oauthStatus: _text(json['oauthStatus']),
      lastCheckError: _text(json['lastCheckError']),
      lastCheckedAt: _text(json['lastCheckedAt']),
      canConnectNew: json['canConnectNew'] != false,
      connectorId: _text(json['connectorId']),
      connectors: [
        if (json['connectors'] is List)
          for (final c in json['connectors'] as List) ?AgentConnector.parse(c),
      ],
    );
  }
}

class AgentConnectionStart {
  const AgentConnectionStart({required this.url, required this.scopes});
  final Uri url;
  final List<String> scopes;

  static AgentConnectionStart? parse(Object? json) {
    if (json is! Map || json['url'] is! String) return null;
    final url = Uri.tryParse(json['url'] as String);
    if (url == null || !const {'https', 'http'}.contains(url.scheme)) {
      return null;
    }
    return AgentConnectionStart(
      url: url,
      scopes: [
        if (json['scopes'] is List)
          for (final s in json['scopes'] as List)
            if (s is String) s,
      ],
    );
  }
}
