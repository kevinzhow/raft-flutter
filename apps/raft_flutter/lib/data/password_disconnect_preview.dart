import 'package:raft_client/raft_client.dart';

import 'account_device_sessions.dart';

typedef PasswordDisconnectComputer = ({
  String id,
  String name,
  String serverName,
  int agentCount,
});

typedef AccountDeviceDisconnectComputer = ({
  String kind,
  String id,
  String name,
  String serverId,
  String serverName,
  int agentCount,
});

class AccountDeviceDisconnectPreview {
  const AccountDeviceDisconnectPreview({
    required this.computers,
    required this.agentKeys,
  });

  final List<AccountDeviceDisconnectComputer> computers;
  final int agentKeys;
}

/// Advisory account-owned read. A missing or unrecognisable preview keeps the
/// existing general warning. An empty successful list means no Computers.
Future<List<PasswordDisconnectComputer>?> readPasswordDisconnectPreview(
  RaftClient client,
) async {
  final preview = await _readPreview(client, const {
    'action': 'password_change',
  });
  if (preview == null) return null;
  return [
    for (final computer in preview.computers)
      (
        id: computer.id,
        name: computer.name,
        serverName: computer.serverName,
        agentCount: computer.agentCount,
      ),
  ];
}

/// Names the Computers that would lose their connection if [target] is lost.
/// A failed preview leaves the dialog's existing counts available.
Future<AccountDeviceDisconnectPreview?> readDeviceDisconnectPreview(
  RaftClient client,
  DeviceSignOutTarget target,
) => _readPreview(client, {
  'action': target.isOthers ? 'lost_device_others' : 'lost_device_one',
  if (target.session case final session?) 'familyId': session.id,
});

Future<AccountDeviceDisconnectPreview?> _readPreview(
  RaftClient client,
  Map<String, String> query,
) async {
  try {
    final answer = await RaftClient.runFresh(
      () =>
          client.getForAccount('/me/sessions/disconnect-preview', query: query),
    );
    if (answer
        case final Map<Object?, Object?> body &&
            {'computers': final List<Object?> computers}) {
      final preview = <AccountDeviceDisconnectComputer>[
        for (final computer in computers)
          if (computer
              case final Map<Object?, Object?> row &&
                  {
                    'id': final String id,
                    'name': final String name,
                    'serverId': final String serverId,
                    'serverName': final String serverName,
                  })
            (
              kind: row['kind'] == 'legacy_machine'
                  ? 'legacy_machine'
                  : 'computer',
              id: id,
              name: name,
              serverId: serverId,
              serverName: serverName,
              agentCount: _positiveCount(row['agentCount']),
            ),
      ];
      return computers.isNotEmpty && preview.isEmpty
          ? null
          : AccountDeviceDisconnectPreview(
              computers: preview,
              agentKeys: _positiveCount(body['agentKeys']),
            );
    }
    return null;
  } catch (_) {
    return null;
  }
}

int _positiveCount(Object? value) =>
    value is num && value.isFinite && value > 0 ? value.floor() : 0;
