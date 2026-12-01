import 'package:raft_client/raft_client.dart';

class ContextViewGrantsApi {
  const ContextViewGrantsApi({required this.query, required this.command});
  final Future<dynamic> Function(String path) query;
  final Future<dynamic> Function(String method, String path, {dynamic data})
  command;
}

class ContextViewGrant {
  const ContextViewGrant({
    required this.id,
    required this.agentId,
    required this.agentName,
    required this.grantedAt,
    this.granterName,
  });
  final String id, agentId, agentName;

  final String? granterName;
  final String grantedAt;

  static ContextViewGrant? parse(Object? value) {
    if (value is! Map) return null;
    final agent = value['agent'], granter = value['granter'];
    final id = value['id'];
    if (id is! String || agent is! Map || agent['id'] is! String) return null;
    return ContextViewGrant(
      id: id,
      agentId: agent['id'] as String,
      agentName: '${agent['name'] ?? ''}',
      granterName: granter is Map && granter['name'] is String
          ? granter['name'] as String
          : null,
      grantedAt: '${value['grantedAt'] ?? ''}',
    );
  }
}

String _path(String serverId) => '/servers/$serverId/agent-context-view-grants';

Future<List<ContextViewGrant>> listContextViewGrants(
  ContextViewGrantsApi api,
  String serverId,
) async {
  final data = await api.query(_path(serverId));
  final grants = data is Map ? data['grants'] : null;
  if (grants is! List) throw StateError('Malformed grants list');
  return [for (final g in grants) ?ContextViewGrant.parse(g)];
}

Future<ContextViewGrant> grantContextView(
  ContextViewGrantsApi api,
  String serverId,
  String agentId,
) async {
  final data = await api.command(
    'POST',
    _path(serverId),
    data: {'agentId': agentId},
  );
  final grant = ContextViewGrant.parse(data is Map ? data['grant'] : null);
  if (grant == null) throw StateError('Malformed grant');
  return grant;
}

Future<bool> revokeContextViewGrant(
  ContextViewGrantsApi api,
  String serverId,
  String grantId,
) async {
  try {
    final data = await api.command('DELETE', '${_path(serverId)}/$grantId');
    return data is Map && data['revoked'] == true;
  } on RaftApiException catch (e) {
    if (e.status == 404 && e.code == 'context_view_grant_not_found') {
      return false;
    }
    rethrow;
  }
}
