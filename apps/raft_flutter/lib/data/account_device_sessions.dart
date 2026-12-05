import 'package:raft_client/raft_client.dart';

/// Active credentials the server could disconnect when reporting a device lost.
class LostDeviceReach {
  const LostDeviceReach({required this.computers, required this.agentKeys});

  factory LostDeviceReach.fromJson(Object? json) => LostDeviceReach(
    computers: json is Map ? _countOf(json['computers']) : 0,
    agentKeys: json is Map ? _countOf(json['agentKeys']) : 0,
  );

  final int computers;
  final int agentKeys;

  bool get hasEffects => computers > 0 || agentKeys > 0;
}

class AccountDeviceSession {
  const AccountDeviceSession({
    required this.id,
    required this.platform,
    required this.version,
    required this.createdAt,
    required this.lastActiveAt,
    required this.current,
    required this.lostDeviceReach,
  });

  final String id;
  final String? platform;
  final String? version;
  final String createdAt;
  final String lastActiveAt;
  final bool current;
  final LostDeviceReach lostDeviceReach;

  static AccountDeviceSession? _parse(Object? json) {
    if (json
        case final Map<Object?, Object?> row &&
            {
              'id': final String id,
              'createdAt': final String createdAt,
              'lastActiveAt': final String lastActiveAt,
            }) {
      return AccountDeviceSession(
        id: id,
        platform: _optionalText(row['platform']),
        version: _optionalText(row['version']),
        createdAt: createdAt,
        lastActiveAt: lastActiveAt,
        current: row['current'] == true,
        lostDeviceReach: LostDeviceReach.fromJson(row['lostDeviceReach']),
      );
    }
    return null;
  }
}

class AccountDeviceSessions {
  const AccountDeviceSessions({
    required this.sessions,
    required this.othersLostDeviceReach,
  });

  factory AccountDeviceSessions.fromJson(Object? json) {
    final body = json is Map ? json : const {};
    final rows = body['sessions'];
    return AccountDeviceSessions(
      sessions: [
        if (rows is List)
          for (final row in rows)
            if (AccountDeviceSession._parse(row) case final session?) session,
      ],
      othersLostDeviceReach: LostDeviceReach.fromJson(
        body['othersLostDeviceReach'],
      ),
    );
  }

  final List<AccountDeviceSession> sessions;
  final LostDeviceReach othersLostDeviceReach;
}

class DeviceSignOutTarget {
  const DeviceSignOutTarget.one(AccountDeviceSession session)
    : session = session;
  const DeviceSignOutTarget.others() : session = null;

  final AccountDeviceSession? session;

  bool get isOthers => session == null;
}

enum DeviceSignOutReason { signOut, lostDevice }

enum DeviceSignOutCascade { none, done, pending }

class DeviceSignOutResult {
  const DeviceSignOutResult({required this.cascade, this.revoked});

  final DeviceSignOutCascade cascade;

  /// The count returned by a bulk sign-out. A single sign-out has no count.
  final int? revoked;
}

Future<AccountDeviceSessions> readAccountDeviceSessions(
  RaftClient client,
) async => AccountDeviceSessions.fromJson(
  await RaftClient.runFresh(() => client.getForAccount('/me/sessions')),
);

Future<DeviceSignOutResult> signOutAccountDevices(
  RaftClient client,
  DeviceSignOutTarget target,
  DeviceSignOutReason reason,
) async {
  final answer = await client.revokeAccountDeviceSessions(
    familyId: target.session?.id,
    lostDevice: reason == DeviceSignOutReason.lostDevice,
  );
  final body = answer is Map ? answer : const {};
  return DeviceSignOutResult(
    cascade: switch (body['cascade']) {
      'done' => DeviceSignOutCascade.done,
      'pending' => DeviceSignOutCascade.pending,
      _ => DeviceSignOutCascade.none,
    },
    revoked: target.isOthers ? _countOf(body['revoked']) : null,
  );
}

int _countOf(Object? value) =>
    value is num && value.isFinite && value > 0 ? value.floor() : 0;

String? _optionalText(Object? value) =>
    value is String && value.trim().isNotEmpty ? value : null;
