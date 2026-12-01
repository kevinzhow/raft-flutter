const computerUpgradeRequestDeadline = Duration(minutes: 30);

const upgradeReconnectGrace = Duration(minutes: 3);

class AcceptedComputerUpgrade {
  const AcceptedComputerUpgrade(this.request, this.acceptedAtMs);
  final Map<String, dynamic> request;
  final int acceptedAtMs;
}

int computerUpgradeRequestDeadlineMs(Map request) {
  final deadline = _ms(request['deadlineAt']);
  final requested = _ms(request['requestedAt']);
  if (deadline != null && requested != null && deadline > requested) {
    return deadline - requested;
  }
  return computerUpgradeRequestDeadline.inMilliseconds;
}

int? _ms(Object? iso) =>
    iso is String ? DateTime.tryParse(iso)?.millisecondsSinceEpoch : null;

Map<String, dynamic>? computerUpgradeInFlight(
  Map<String, dynamic> machine,
  AcceptedComputerUpgrade? accepted,
  int nowMs,
) {
  final row = machine['upgradeRequest'];
  if (row is Map && row['state'] == 'pending') {
    return Map<String, dynamic>.from(row);
  }
  if (accepted == null) return null;
  final request = accepted.request;
  if (row is Map) {
    final requestedAt = _ms(row['requestedAt']);
    final acceptedAt = _ms(request['requestedAt']);
    if (row['id'] == request['id'] ||
        requestedAt != null &&
            acceptedAt != null &&
            requestedAt >= acceptedAt) {
      return null;
    }
  }
  if (machine['status'] == 'online' &&
      machine['computerVersion'] == request['targetVersion']) {
    return null;
  }
  if (nowMs >=
      accepted.acceptedAtMs + computerUpgradeRequestDeadlineMs(request)) {
    return null;
  }
  return request;
}

class ComputerUpgradeReconnect {
  const ComputerUpgradeReconnect({
    this.inFlight,
    this.reconnecting = false,
    this.overdue = false,
    this.graceEndsAtMs,
  });
  static const none = ComputerUpgradeReconnect();

  final Map<String, dynamic>? inFlight;

  final bool reconnecting;

  final bool overdue;

  final int? graceEndsAtMs;

  String get targetVersion => '${inFlight?['targetVersion'] ?? ''}';
}

ComputerUpgradeReconnect computerUpgradeReconnect(
  Map<String, dynamic> machine, {
  required AcceptedComputerUpgrade? accepted,
  required int? offlineObservedAtMs,
  required int nowMs,
}) {
  final inFlight = computerUpgradeInFlight(machine, accepted, nowMs);
  final waitingOffline =
      machine['isComputer'] == true &&
      machine['status'] != 'online' &&
      inFlight != null;
  if (!waitingOffline) {
    return ComputerUpgradeReconnect(inFlight: inFlight);
  }
  final anchor = offlineObservedAtMs ?? _ms(machine['lastHeartbeat']) ?? 0;
  final offlineSince = [
    _ms(inFlight['requestedAt']) ?? 0,
    anchor,
  ].reduce((a, b) => a > b ? a : b);
  final graceEnds = offlineSince + upgradeReconnectGrace.inMilliseconds;
  final elapsed = nowMs >= graceEnds;
  return ComputerUpgradeReconnect(
    inFlight: inFlight,
    reconnecting: !elapsed,
    overdue: elapsed,
    graceEndsAtMs: elapsed ? null : graceEnds,
  );
}
