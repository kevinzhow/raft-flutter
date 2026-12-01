import 'client.dart' show RaftApiException;

enum SessionVerdict { endSession, keepSession }

enum SessionEndReason {
  userRequested('user_requested'),
  refreshRejected('refresh_rejected'),
  accountRejected('account_rejected'),
  storeCleared('store_cleared'),
  principalChanged('principal_changed');

  const SessionEndReason(this.code);
  final String code;
}

SessionVerdict credentialVerdict(Object error) =>
    error is RaftApiException && error.status == 401 && error.structured
    ? SessionVerdict.endSession
    : SessionVerdict.keepSession;

enum SessionRestoreFailureKind { storage, network, localNetwork, unexpected }

class SessionRestoreException implements Exception {
  const SessionRestoreException(this.kind, {this.status, this.cause});
  final SessionRestoreFailureKind kind;
  final int? status;
  final Object? cause;
  @override
  String toString() => switch (kind) {
    SessionRestoreFailureKind.storage =>
      'Secure storage is not available right now.',
    SessionRestoreFailureKind.network =>
      'Cannot reach the Raft server right now.',
    SessionRestoreFailureKind.localNetwork =>
      'Local network access is not allowed for Raft.',
    SessionRestoreFailureKind.unexpected =>
      'The Raft server could not confirm the session right now.',
  };
}

class SessionAuditEvent {
  SessionAuditEvent(
    this.kind,
    this.reason, {
    this.status,
    this.endpoint,
    this.detail,
    DateTime? at,
  }) : at = at ?? DateTime.now().toUtc();

  final String kind, reason;
  final int? status;
  final String? endpoint, detail;
  final DateTime at;

  Map<String, Object?> toJson() => {
    't': at.toIso8601String(),
    'k': kind,
    'r': reason,
    if (status != null) 's': status,
    if (endpoint != null) 'e': endpoint,
    if (detail != null) 'd': detail,
  };

  factory SessionAuditEvent.fromJson(Map<String, dynamic> json) =>
      SessionAuditEvent(
        json['k'] as String,
        json['r'] as String,
        status: json['s'] as int?,
        endpoint: json['e'] as String?,
        detail: json['d'] as String?,
        at: DateTime.tryParse(json['t'] as String? ?? ''),
      );

  @override
  String toString() =>
      '${at.toIso8601String()} $kind reason=$reason'
      '${status == null ? '' : ' status=$status'}'
      '${endpoint == null ? '' : ' endpoint=$endpoint'}'
      '${detail == null ? '' : ' detail=$detail'}';
}

abstract interface class SessionAuditSink {
  void record(SessionAuditEvent event);
}

String sanitizeAuditDetail(String? raw) {
  if (raw == null) return '';
  final cleaned = raw
      .replaceAll(RegExp(r'[A-Za-z0-9_\-\.=+/]{24,}'), '<redacted>')
      .replaceAll(RegExp(r'[\w.+-]+@[\w-]+\.[\w.-]+'), '<email>')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return cleaned.length > 120 ? cleaned.substring(0, 120) : cleaned;
}
