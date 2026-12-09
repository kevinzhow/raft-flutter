import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';

/// Reads the current server's mounted directory without starting lookups.
Iterable<String> dictationContactHints(WorkspaceController workspace) sync* {
  final server = workspace.server?.id;
  final principal = workspace.client.user?.id;
  if (server == null ||
      server.isEmpty ||
      server != workspace.client.serverId ||
      principal == null ||
      principal.isEmpty) {
    return;
  }

  bool belongsHere(RaftRecord record) {
    final owner = record.string('serverId');
    return owner.isEmpty || owner == server;
  }

  List<RaftChannel> recentVisible(Iterable<RaftChannel> channels) {
    int lastActivity(RaftChannel channel) =>
        DateTime.tryParse(channel.string('lastMessageAt'))
            ?.millisecondsSinceEpoch ??
        0;
    return channels
        .where(
          (channel) =>
              belongsHere(channel) &&
              !channel.archived &&
              workspace.can('viewChannel', resource: channel),
        )
        .toList()
      ..sort((a, b) => lastActivity(b).compareTo(lastActivity(a)));
  }

  for (final channel in recentVisible(workspace.dms)) {
    yield channel.string('peerDisplayName');
    yield channel.string('peerName');
  }
  final directory = workspace.services.entityDirectory;
  for (final agent in directory.authorAgents.map(RaftRecord.new)) {
    if (!belongsHere(agent) ||
        agent.json['deletedAt'] != null ||
        agent.flag('raftbenchService')) {
      continue;
    }
    yield agent.string('displayName');
    yield agent.name;
  }
  for (final channel in recentVisible(workspace.channels)) {
    if (!channel.joined || channel.type == 'dm' || channel.type == 'thread') {
      continue;
    }
    yield channel.name.replaceFirst(_leadingHashes, '');
  }
  for (final member in directory.authorMembers.map(RaftRecord.new)) {
    if (!belongsHere(member) || member.string('userId') == principal) continue;
    yield member.string('displayName');
    yield member.name;
  }
}

final _leadingHashes = RegExp(r'^\s*#+');
