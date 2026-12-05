import 'package:raft_client/raft_client.dart';

typedef PasswordDisconnectComputer = ({
  String id,
  String name,
  String serverName,
  int agentCount,
});

/// Advisory account-owned read. A missing or unrecognisable preview keeps the
/// existing general warning. An empty successful list means no Computers.
Future<List<PasswordDisconnectComputer>?> readPasswordDisconnectPreview(
  RaftClient client,
) async {
  try {
    final answer = await RaftClient.runFresh(
      () => client.getForAccount(
        '/me/sessions/disconnect-preview',
        query: {'action': 'password_change'},
      ),
    );
    if (answer case {'computers': final List<Object?> computers}) {
      final preview = <PasswordDisconnectComputer>[
        for (final computer in computers)
          if (computer
              case final Map<Object?, Object?> row &&
                  {
                    'id': final String id,
                    'name': final String name,
                    'serverId': final String _,
                    'serverName': final String serverName,
                  })
            (
              id: id,
              name: name,
              serverName: serverName,
              agentCount: _positiveCount(row['agentCount']),
            ),
      ];
      return computers.isNotEmpty && preview.isEmpty ? null : preview;
    }
    return null;
  } catch (_) {
    return null;
  }
}

int _positiveCount(Object? value) =>
    value is num && value.isFinite && value > 0 ? value.floor() : 0;
