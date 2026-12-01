import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart';
import 'computer_setup_commands.dart';

String? computerOwnerId(Map machine) {
  final userId = machine['userId'];
  if (userId is String && userId.isNotEmpty) return userId;
  final creator = machine['creator'];
  if (creator is Map && creator['type'] == 'human') {
    final id = creator['id'];
    if (id is String && id.isNotEmpty) return id;
  }
  return null;
}

String? computerOwnerName(WorkspaceController w, Map machine) {
  final ownerId = computerOwnerId(machine);
  if (ownerId == null) return null;
  String? nameOf(Map m) {
    for (final key in const ['displayName', 'name']) {
      final value = m[key];
      if (value is String && value.isNotEmpty) return value;
    }
    return null;
  }

  final member = w.services.entityDirectory
      .rows(WorkspaceEntityKind.members)
      .where((m) => m['userId'] == ownerId)
      .firstOrNull;
  if (member != null) return nameOf(member);
  final creator = machine['creator'];
  return creator is Map && creator['id'] == ownerId ? nameOf(creator) : null;
}

String? agentComputerRestartCommand(WorkspaceController w, Map machine) {
  final windows = '${machine['os'] ?? ''}'.toLowerCase().startsWith('win');
  return ComputerCommands.build(
    slug: w.server?.string('slug') ?? '',
    serverUrl: w.client.origin,
    windows: windows,
    machineId: machine['isComputer'] == true ? null : '${machine['id']}',
  )?.restart;
}

class AgentComputerOfflineCard extends StatelessWidget {
  const AgentComputerOfflineCard({
    super.key,
    required this.controller,
    required this.machine,
    required this.formatter,
    this.onOpenComputer,
  });
  final WorkspaceController controller;

  final Map<String, dynamic>? machine;
  final SourceTimeFormatter formatter;
  final VoidCallback? onOpenComputer;

  Object? _since(Map<String, dynamic> m) {
    final id = m['id'];
    if (id is! String) return null;
    final directory = controller.services.entityDirectory;
    if (directory.computerOfflineFromRefusal(id)) return null;
    final observed = directory.computerOfflineObservedAtMs(id);
    if (observed != null) {
      return DateTime.fromMillisecondsSinceEpoch(observed);
    }
    return m['lastHeartbeat'];
  }

  RaftAgentOfflineSentence _around(String line, String piece) {
    final parts = line.split('{$piece}');
    return RaftAgentOfflineSentence(
      parts.first,
      parts.length > 1 ? parts[1] : '',
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = machine;
    if (m == null || m['status'] != 'offline') return const SizedBox.shrink();
    final name = '${m['name'] ?? ''}';
    final owner = computerOwnerName(controller, m);
    final sinceRaw = _since(m);
    final since = sinceRaw == null || '$sinceRaw'.isEmpty
        ? null
        : formatter.messageTime(sinceRaw);
    return RaftAgentComputerOfflineCard(
      title: _around(
        since == null
            ? raftText(context, '{computer} is offline')
            : raftText(
                context,
                '{computer} has been offline since {time}',
              ).replaceAll('{time}', since),
        'computer',
      ),
      computerName: name,
      onOpenComputer: onOpenComputer,
      owner: owner,
      powerStep: owner == null
          ? RaftAgentOfflineSentence(
              raftFormat(
                context,
                'Turn on the computer {computer} and keep it from sleeping',
                {'computer': name},
              ),
            )
          : _around(
              raftText(
                context,
                "Turn on {owner}'s computer {computer} and keep it from sleeping",
              ).replaceAll('{computer}', name),
              'owner',
            ),
      runStep: raftText(context, 'On that computer, open Raft Desktop or run:'),
      command: agentComputerRestartCommand(controller, m),
      copyLabel: raftText(context, 'Copy command'),
    );
  }
}
