import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import 'member_server_badges.dart';

export 'member_server_badges.dart';

List<String> channelMemberServerLabels(
  Map<String, dynamic> member,
  RaftChannel channel,
) => channel.type == 'joint'
    ? memberServerBadgeLabels(member, channel.json['serverId'] as String?)
    : const [];

final _primedServers = Expando<Map<String, List<Map<String, dynamic>>>>(
  'primed joint profile servers',
);

String _primedKey(String serverId, String userId) => '$serverId:$userId';

void primeHumanProfileServers(
  WorkspaceController w,
  String? serverId,
  String userId,
  Object? servers,
) {
  if (serverId == null || servers is! List || servers.isEmpty) return;
  final cache = _primedServers[w.services.entityDirectory] ??= {};
  cache[_primedKey(serverId, userId)] = [
    for (final server in servers.whereType<Map>())
      Map<String, dynamic>.from(server),
  ];
}

Map<String, dynamic> withPrimedServers(
  WorkspaceController w,
  Map<String, dynamic> profile,
  String? serverId,
  String userId,
) {
  if (serverId == null || profile['servers'] != null) return profile;
  final primed =
      _primedServers[w.services.entityDirectory]?[_primedKey(serverId, userId)];
  return primed == null ? profile : {...profile, 'servers': primed};
}
