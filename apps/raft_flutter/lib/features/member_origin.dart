import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import 'public_avatar_url.dart';

typedef MemberOrigin = ({
  bool external,
  List<String> servers,
  RaftAvatarOrigin? badge,
});

const localMemberOrigin = (external: false, servers: <String>[], badge: null);

/// Web memberOrigin: resolve only the roster's server identities and the
/// logos already visible to this viewer. Explicit inViewerServer wins.
MemberOrigin memberOrigin(
  Map<String, dynamic> row,
  String? viewer, {
  required RaftChannel channel,
  required String apiOrigin,
  required List<RaftRecord> joinedServers,
}) {
  if (viewer == null || viewer.isEmpty) return localMemberOrigin;
  final roster = row['roster'] is Map ? row['roster'] as Map : const {};
  final home = _nonempty([row['serverId'], roster['serverId']]);
  final admitted = row['inViewerServer'] ?? roster['inViewerServer'];
  if (admitted is bool ? admitted : home == null || home == viewer) {
    return localMemberOrigin;
  }

  final listed = row['servers'] ?? roster['servers'];
  final knownRaw = channel.json['jointServers'];
  final known = knownRaw is List ? knownRaw.whereType<Map>() : const <Map>[];
  final names = <String, String>{};
  String? badgeUrl;
  for (final server
      in listed is List
          ? listed.whereType<Map>()
          : [
              {
                'id': home,
                'name': home == row['serverId']
                    ? row['serverName']
                    : roster['serverName'],
                'slug': home == row['serverId']
                    ? row['serverSlug']
                    : roster['serverSlug'],
              },
            ]) {
    final id = server['id'];
    if (id is! String || id.isEmpty || id == viewer || names.containsKey(id)) {
      continue;
    }
    final partner = known
        .where((candidate) => candidate['serverId'] == id)
        .firstOrNull;
    final name = _nonempty([
      server['name'],
      server['slug'],
      partner?['serverName'],
      partner?['serverSlug'],
    ]);
    if (name == null) continue;
    if (names.isEmpty) {
      final joined = joinedServers
          .where((candidate) => candidate.id == id)
          .firstOrNull;
      badgeUrl =
          raftPublicAvatarUrl(apiOrigin, _nonempty([server['avatarUrl']])) ??
          raftPublicAvatarUrl(
            apiOrigin,
            _nonempty([partner?['serverAvatarUrl']]),
          ) ??
          raftPublicAvatarUrl(
            apiOrigin,
            _nonempty([joined?.json['avatarUrl']]),
          );
    }
    names[id] = name;
  }
  final servers = names.values.toList();
  return (
    external: true,
    servers: servers,
    badge: servers.isEmpty
        ? null
        : RaftAvatarOrigin(
            name: servers.first,
            label: servers.join(', '),
            avatarUrl: badgeUrl,
          ),
  );
}

String? _nonempty(Iterable<Object?> values) => values
    .whereType<String>()
    .map((value) => value.trim())
    .where((value) => value.isNotEmpty)
    .firstOrNull;
