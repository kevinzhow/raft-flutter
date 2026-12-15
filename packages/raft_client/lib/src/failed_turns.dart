// An agent's turn that failed, and Retry (#proj-runtime:#139, behind
// `failed_turn_notice`; server 1.63 routes/channels.ts:5028 and
// routes/agents.ts:6177-6270, shared/src/failedTurnNotice.ts). Web's
// components/message/conversationFailedTurnState.ts reads the same routes and
// events; the answers are parsed here, at the boundary, so callers read typed
// notices and one closed set of Retry refusals.

import 'client.dart';

/// shared `AGENT_TURN_FAILED_SOCKET_EVENT`: a notice appears or changes.
const agentTurnFailedEvent = 'agent:turn_failed';

/// shared `AGENT_TURN_FAILED_CLEARED_SOCKET_EVENT`: a notice goes.
const agentTurnFailedClearedEvent = 'agent:turn_failed_cleared';

/// shared `FAILED_TURN_NOTICE_TTL_MS`: the server drops a notice after a day.
const failedTurnNoticeTtl = Duration(hours: 24);

/// shared `QUOTA_AUTO_RESUME_TTL_MARGIN_MS`.
const _quotaAutoResumeTtlMargin = Duration(minutes: 1);

/// Why the turn failed (shared `FAILED_TURN_FAILURE_CLASSES`, plus
/// `manager_action_required`, what guests and other servers see for an
/// account problem).
enum FailedTurnClass {
  providerConnection('ProviderConnectionError'),
  providerStream('ProviderStreamError'),
  providerServer('ProviderServerError'),
  timeout('TimeoutError'),
  rateLimit('RateLimitError'),
  quotaExhausted('quota_exhausted'),
  auth('AuthError'),
  billing('BillingError'),
  modelConfig('ModelConfigError'),
  inputTooLarge('InputTooLargeError'),
  messageTooLarge('MessageTooLargeError'),
  runtime('RuntimeError'),
  managerActionRequired('manager_action_required');

  const FailedTurnClass(this.wire);

  final String wire;

  static FailedTurnClass? of(Object? wire) {
    for (final value in values) {
      if (value.wire == wire) return value;
    }
    return null;
  }
}

/// How an `AuthError` agent signs in: the Computer's shared CLI sign-in, or
/// its own API key / provider.
enum FailedTurnAuthKind { machineSignIn, apiKey }

/// shared `AgentFailedTurnNoticeWire`, as this viewer may see it.
class FailedTurnNotice {
  const FailedTurnNotice({
    required this.turnId,
    required this.agentId,
    required this.serverId,
    required this.channelId,
    required this.parentMessageId,
    required this.failureClass,
    required this.resetsAt,
    required this.partialOutput,
    required this.canRetry,
    required this.canManage,
    required this.managerDisplayName,
    required this.providerName,
    required this.runtimeName,
    required this.authKind,
    required this.createdAt,
  });

  final String turnId, agentId, serverId, channelId;

  /// The thread's root when the turn was in a thread.
  final String? parentMessageId;
  final FailedTurnClass failureClass;

  /// When a provider quota resets (`quota_exhausted` only).
  final DateTime? resetsAt;

  /// The turn showed something or ran a tool before it failed.
  final bool partialOutput;
  final bool canRetry, canManage;

  /// Who can fix it, for a member who can't (null for managers, guests).
  final String? managerDisplayName, providerName, runtimeName;
  final FailedTurnAuthKind? authKind;
  final DateTime createdAt;

  /// Web `failedTurnNoticeOf`: null for anything it would drop.
  static FailedTurnNotice? read(Object? data) {
    if (data is! Map) return null;
    final failureClass = FailedTurnClass.of(data['failureClass']);
    final createdAt = _time(data['createdAt']);
    final (turnId, agentId, serverId, channelId) = (
      data['turnId'],
      data['agentId'],
      data['serverId'],
      data['channelId'],
    );
    if (turnId is! String ||
        agentId is! String ||
        serverId is! String ||
        channelId is! String ||
        createdAt == null ||
        failureClass == null) {
      return null;
    }
    final (partialOutput, canRetry, canManage) = (
      data['partialOutput'],
      data['canRetry'],
      data['canManage'],
    );
    if (partialOutput is! bool || canRetry is! bool || canManage is! bool) {
      return null;
    }
    return FailedTurnNotice(
      turnId: turnId,
      agentId: agentId,
      serverId: serverId,
      channelId: channelId,
      parentMessageId: _string(data['parentMessageId']),
      failureClass: failureClass,
      resetsAt: _time(data['resetsAt']),
      partialOutput: partialOutput,
      canRetry: canRetry,
      canManage: canManage,
      managerDisplayName: _string(data['managerDisplayName']),
      providerName: _string(data['providerName']),
      runtimeName: _string(data['runtimeName']),
      authKind: switch (data['authKind']) {
        'machine_sign_in' => FailedTurnAuthKind.machineSignIn,
        'api_key' => FailedTurnAuthKind.apiKey,
        _ => null,
      },
      createdAt: createdAt,
    );
  }

  /// shared `isFailedTurnQuotaResetElapsed`: a quota notice whose reset has
  /// come goes by itself (the wire drops `resetsAt` once a manager cleared
  /// the blocker, so such a notice stays).
  bool quotaResetElapsed(DateTime now) =>
      failureClass == FailedTurnClass.quotaExhausted &&
      resetsAt != null &&
      !now.isBefore(resetsAt!);

  /// shared `isQuotaAutoResumeEligible` (the wire carries no
  /// `blockerClearedAt`; a cleared blocker has no `resetsAt`): the reset
  /// comes well inside the notice's day, so the server resumes the turn.
  bool get quotaAutoResumeEligible =>
      failureClass == FailedTurnClass.quotaExhausted &&
      resetsAt != null &&
      resetsAt!
          .add(_quotaAutoResumeTtlMargin)
          .isBefore(createdAt.add(failedTurnNoticeTtl));
}

/// Why a notice went (shared `FailedTurnClearedReason`; the dialog doesn't
/// read it, so it stays a string).
class FailedTurnCleared {
  const FailedTurnCleared({
    required this.agentId,
    required this.turnId,
    required this.channelId,
    required this.parentMessageId,
    required this.reason,
  });

  final String agentId, turnId, channelId, reason;
  final String? parentMessageId;

  /// Web `failedTurnClearedOf`.
  static FailedTurnCleared? read(Object? data) {
    if (data is! Map) return null;
    final (agentId, turnId, channelId, reason) = (
      data['agentId'],
      data['turnId'],
      data['channelId'],
      data['reason'],
    );
    if (agentId is! String ||
        turnId is! String ||
        channelId is! String ||
        reason is! String) {
      return null;
    }
    return FailedTurnCleared(
      agentId: agentId,
      turnId: turnId,
      channelId: channelId,
      parentMessageId: _string(data['parentMessageId']),
      reason: reason,
    );
  }
}

/// What a Retry press came to. Web reacts to four: 200 (the notice goes),
/// 503 `computer_offline` and 429 (a toast; the notice stays), and 409/403
/// (the notice is re-read: its blocker or the viewer's rights changed).
enum FailedTurnRetryRefusal {
  computerOffline,
  rateLimited,

  /// 409 or 403, or `computer_upgrade_required`.
  changed,

  /// 404 (flag off, the turn gone), a bad request, a server error, no
  /// connection.
  failed,
}

class FailedTurnRetryException implements Exception {
  const FailedTurnRetryException(this.refusal, {this.status});

  final FailedTurnRetryRefusal refusal;
  final int? status;

  @override
  String toString() => 'FailedTurnRetryException(${refusal.name}, $status)';
}

extension FailedTurns on RaftClient {
  /// GET `/channels/:id/failed-turns`: the conversation's live notices (a
  /// thread's with [parentMessageId]). Items it can't read are left out.
  Future<List<FailedTurnNotice>> failedTurns(
    String channelId, {
    String? parentMessageId,
  }) async {
    final body = await get(
      '/channels/${Uri.encodeComponent(channelId)}/failed-turns',
      query: parentMessageId == null
          ? null
          : {'parentMessageId': parentMessageId},
    );
    final items = body is Map ? body['failedTurns'] : null;
    return [
      if (items is List)
        for (final item in items)
          if (FailedTurnNotice.read(item) case final notice?) notice,
    ];
  }

  /// GET `/agents/:id/failed-turns/:turnId/detail` (managers): the scrubbed
  /// diagnostic text, or null when there is none.
  Future<String?> failedTurnDetail(String agentId, String turnId) async {
    final body = await get(
      '/agents/${Uri.encodeComponent(agentId)}/failed-turns/'
      '${Uri.encodeComponent(turnId)}/detail',
    );
    final detail = body is Map ? body['rawDetail'] : null;
    return detail is String && detail.trim().isNotEmpty ? detail.trim() : null;
  }

  /// POST `/agents/:id/failed-turns/:turnId/retry` from the conversation the
  /// notice shows in, on the current workspace (Web `api.post`): in a joint
  /// channel the notice names the agent's server, but the conversation is
  /// this server's, and the server checks it against the caller's. Completes
  /// when the server took it (retrying, already retrying, already cleared);
  /// a 429 comes back at once.
  Future<void> retryFailedTurn(FailedTurnNotice notice) async {
    try {
      await postNoWait(
        '/agents/${Uri.encodeComponent(notice.agentId)}/failed-turns/'
        '${Uri.encodeComponent(notice.turnId)}/retry',
        data: {
          'channelId': notice.channelId,
          'parentMessageId': notice.parentMessageId,
        },
      );
    } on RaftApiException catch (error) {
      if (error.staleScope) rethrow;
      final status = error.status, code = error.code;
      throw FailedTurnRetryException(switch ((status, code)) {
        (503, 'computer_offline') => FailedTurnRetryRefusal.computerOffline,
        (429, _) ||
        (_, 'retry_rate_limited') => FailedTurnRetryRefusal.rateLimited,
        (409 || 403, _) ||
        (_, 'computer_upgrade_required') => FailedTurnRetryRefusal.changed,
        _ => FailedTurnRetryRefusal.failed,
      }, status: status);
    }
  }
}

String? _string(Object? value) => value is String ? value : null;

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
