import 'package:raft_client/raft_client.dart';

// The account endpoint folds look-alikes and separators. A pasted URL or
// query string is never interpreted as a device code by the native form.
final _deviceCodeInput = RegExp(r'^[0-9a-zA-Z\s-]+$');
final _deviceCodeSeparators = RegExp(r'[\s-]');

String? manualDeviceCode(String value) {
  final code = value.trim().toUpperCase();
  return code.length <= 32 &&
          _deviceCodeInput.hasMatch(code) &&
          code.replaceAll(_deviceCodeSeparators, '').length == 8
      ? code
      : null;
}

enum DeviceLoginReviewError implements Exception {
  unsupportedGrant,
  unreadable,
}

enum DeviceLoginGrantKind { attach, migrate, handover, agentKey }

typedef DeviceLoginChoice = ({String id, String name, String detail});

class DeviceLoginGrant {
  const DeviceLoginGrant({
    required this.kind,
    required this.choices,
    required this.name,
    required this.machine,
    required this.registrantMoves,
  });

  final DeviceLoginGrantKind kind;
  final List<DeviceLoginChoice> choices;
  final String? name, machine;
  final bool registrantMoves;

  static DeviceLoginGrant parse(Map<Object?, Object?> body) {
    final kind = switch (body['kind']) {
      'computer_attach' => DeviceLoginGrantKind.attach,
      'computer_migrate' when body.containsKey('handover') =>
        DeviceLoginGrantKind.handover,
      'computer_migrate' => DeviceLoginGrantKind.migrate,
      'agent_key' => DeviceLoginGrantKind.agentKey,
      _ => throw DeviceLoginReviewError.unsupportedGrant,
    };
    final handover = body['handover'];
    final choices = switch (kind) {
      DeviceLoginGrantKind.agentKey => _agentChoices(body['agents']),
      DeviceLoginGrantKind.handover => [
        if (handover
            case {
              'serverId': final String id,
              'serverName': final String name,
              'computerName': final String detail,
            }
            when id.isNotEmpty && name.isNotEmpty && detail.isNotEmpty)
          (id: id, name: name, detail: detail),
      ],
      _ => _serverChoices(body['servers']),
    };
    return DeviceLoginGrant(
      kind: kind,
      choices: choices,
      name: _nonEmpty(body['machineName']),
      machine: _facts(body['hostname'], body['os']),
      registrantMoves:
          kind == DeviceLoginGrantKind.handover &&
          handover is Map &&
          handover['registrantMoves'] == true,
    );
  }
}

List<DeviceLoginChoice> _agentChoices(Object? input) => [
  if (input is List)
    for (final row in input)
      if (row
          case final Map<Object?, Object?> agent &&
              {
                'id': final String id,
                'name': final String name,
                'serverName': final String server,
              }
          when id.isNotEmpty && name.isNotEmpty && server.isNotEmpty)
        (
          id: id,
          name: _nonEmpty(agent['displayName']) ?? name,
          detail: agent['displayName'] == null || agent['displayName'] == name
              ? server
              : '$name · $server',
        ),
];

List<DeviceLoginChoice> _serverChoices(Object? input) => [
  if (input is List)
    for (final row in input)
      if (row
          case {
            'id': final String id,
            'name': final String name,
            'slug': final String slug,
          }
          when id.isNotEmpty && name.isNotEmpty && slug.isNotEmpty)
        (id: id, name: name, detail: '/$slug'),
];

String? _nonEmpty(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

String? _facts(Object? first, Object? second) {
  final words = [_nonEmpty(first), _nonEmpty(second)].nonNulls.join(' · ');
  return words.isEmpty ? null : words;
}

class ManualDeviceLoginRequest {
  const ManualDeviceLoginRequest._({
    required this.code,
    required this.ticket,
    required this.started,
    required this.program,
    required this.from,
    required this.grant,
  });

  final String code, ticket;
  final DateTime started;
  final String? program, from;
  final DeviceLoginGrant? grant;

  static ManualDeviceLoginRequest parse(Object? body) {
    if (body
        case final Map<Object?, Object?> json &&
            {
              'userCode': final String code,
              'approvalTicket': final String ticket,
              'requestedAt': final String requestedAt,
              'requester': final Map<Object?, Object?> requester,
            }
        when manualDeviceCode(code) != null && ticket.isNotEmpty) {
      final started = DateTime.tryParse(requestedAt);
      if (started != null && json['mode'] != 'loopback') {
        return ManualDeviceLoginRequest._(
          code: code,
          ticket: ticket,
          started: started,
          program: _nonEmpty(json['clientName']),
          from: _facts(requester['ip'], requester['location']),
          grant: switch (json['grant']) {
            null => null,
            final Map<Object?, Object?> grant => DeviceLoginGrant.parse(grant),
            _ => throw DeviceLoginReviewError.unreadable,
          },
        );
      }
    }
    throw DeviceLoginReviewError.unreadable;
  }
}

Future<ManualDeviceLoginRequest> describeDeviceLogin(
  RaftClient client,
  String code,
) async => ManualDeviceLoginRequest.parse(
  await client.requestForAccount(
    'POST',
    '/auth/device/describe',
    data: {'userCode': code},
    waitOut429: false,
  ),
);

Future<void> resolveDeviceLogin(
  RaftClient client,
  ManualDeviceLoginRequest request, {
  required bool approve,
  String? selected,
}) async {
  final grant = request.grant;
  if (approve &&
      grant != null &&
      !grant.choices.any((row) => row.id == selected)) {
    throw StateError('Grant approval needs an explicit eligible choice.');
  }
  final answer = await client.requestForAccount(
    'POST',
    '/auth/device/approve',
    data: {
      'userCode': request.code,
      'approve': approve,
      if (approve) 'approvalTicket': request.ticket,
      if (approve && grant != null)
        (grant.kind == DeviceLoginGrantKind.agentKey ? 'agentId' : 'serverId'):
            selected,
    },
    waitOut429: false,
  );
  final expected = approve ? 'approved' : 'denied';
  if (answer is! Map || answer['ok'] != true || answer['action'] != expected) {
    throw const FormatException('Unrecognised device approval response.');
  }
}

Future<List<SecondFactorMethod>?> deviceLoginProofMethods(
  RaftClient client,
) async {
  try {
    final status = SecondFactorStatus.parse(
      await RaftClient.runFresh(
        () => client.getForAccount('/auth/second-factor/status'),
      ),
    );
    if (!status.enabled || status.sessionVerified != false) return null;
    return [
      if (status.totp) SecondFactorMethod.totp,
      if (status.passkeys > 0) SecondFactorMethod.passkey,
      if (status.backupCodesRemaining > 0) SecondFactorMethod.backupCode,
    ];
  } catch (_) {
    // The approve endpoint still requires proof if that status is unavailable.
    return null;
  }
}
