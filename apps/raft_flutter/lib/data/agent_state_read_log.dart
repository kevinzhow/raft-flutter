// Web v1.71.2 features/agent/stateHistory/ (stateHistoryApi.ts,
// stateHistoryAccess.ts, useStateReadLog.ts): server-wide agent state-history
// read log (`GET /servers/:id/agent-state-history/reads`). Read-only; per-pair
// grants were removed in Web v1.71.2.
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

/// Reads per page of the log (`STATE_READS_PAGE`).
const agentStateReadsPageSize = 20;

typedef AgentStateReadAgentRef = ({String id, String name});

typedef AgentStateReadsQuery = Future<dynamic> Function(
  String path, {
  Map<String, dynamic>? query,
});

class AgentStateReadLogEntry {
  const AgentStateReadLogEntry({
    required this.id,
    required this.reader,
    required this.target,
    required this.from,
    required this.to,
    required this.eventCount,
    required this.readAt,
  });

  final String id;
  final AgentStateReadAgentRef reader;
  final AgentStateReadAgentRef target;
  final String from;
  final String to;
  final int eventCount;
  final String readAt;

  static AgentStateReadLogEntry? parse(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final from = raw['from'];
    final to = raw['to'];
    final readAt = raw['readAt'];
    final count = raw['eventCount'];
    final reader = _parseRef(raw['reader']);
    final target = _parseRef(raw['target']);
    if (id is! String ||
        id.isEmpty ||
        from is! String ||
        to is! String ||
        readAt is! String ||
        count is! int ||
        count < 0 ||
        reader == null ||
        target == null) {
      return null;
    }
    return AgentStateReadLogEntry(
      id: id,
      reader: reader,
      target: target,
      from: from,
      to: to,
      eventCount: count,
      readAt: readAt,
    );
  }

  static AgentStateReadAgentRef? _parseRef(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final name = raw['name'];
    if (id is! String || id.isEmpty || name is! String) return null;
    return (id: id, name: name);
  }
}

class AgentStateReadLogCursor {
  const AgentStateReadLogCursor({required this.readAt, required this.id});

  final String readAt;
  final String id;

  static AgentStateReadLogCursor? parse(Object? raw) {
    if (raw is! Map) return null;
    final readAt = raw['readAt'];
    final id = raw['id'];
    if (readAt is! String || readAt.isEmpty || id is! String || id.isEmpty) {
      return null;
    }
    return AgentStateReadLogCursor(readAt: readAt, id: id);
  }

  @override
  bool operator ==(Object other) =>
      other is AgentStateReadLogCursor &&
      other.readAt == readAt &&
      other.id == id;

  @override
  int get hashCode => Object.hash(readAt, id);
}

class AgentStateReadLogPage {
  AgentStateReadLogPage({
    required List<AgentStateReadLogEntry> reads,
    required this.nextBefore,
  }) : reads = List.unmodifiable(reads);

  final List<AgentStateReadLogEntry> reads;
  final AgentStateReadLogCursor? nextBefore;

  /// Throws [FormatException] when the payload is not a valid read-log list,
  /// matching Web `listOf` so the section shows its retry banner instead of
  /// crashing or rendering partial garbage.
  static AgentStateReadLogPage parse(Object? raw) {
    if (raw is! Map || raw['reads'] is! List) {
      throw const FormatException('The state-history reads answer has no list');
    }
    final reads = <AgentStateReadLogEntry>[];
    for (final item in raw['reads'] as List) {
      final parsed = AgentStateReadLogEntry.parse(item);
      if (parsed == null) {
        throw const FormatException('Malformed state-history read entry');
      }
      reads.add(parsed);
    }
    final rawNext = raw['nextBefore'];
    AgentStateReadLogCursor? next;
    if (rawNext != null) {
      next = AgentStateReadLogCursor.parse(rawNext);
      if (next == null) {
        throw const FormatException('Malformed state-history cursor');
      }
    }
    return AgentStateReadLogPage(reads: reads, nextBefore: next);
  }
}

/// Settings › Administration's server-wide read log: owners and admins only.
bool canSeeServerStateReads(String? role) => role == 'owner' || role == 'admin';

/// Appends [page] after [current], keeping each read ID once in order.
List<AgentStateReadLogEntry> appendStateReads(
  List<AgentStateReadLogEntry> current,
  List<AgentStateReadLogEntry> page,
) {
  final seen = {for (final read in current) read.id};
  return [
    ...current,
    for (final read in page)
      if (seen.add(read.id)) read,
  ];
}

enum AgentStateReadFailure { forbidden, failed }

/// 403 hides the section; any other failure shows the retry banner.
AgentStateReadFailure agentStateReadFailure(Object error) =>
    error is RaftApiException && error.status == 403
    ? AgentStateReadFailure.forbidden
    : AgentStateReadFailure.failed;

String agentStateReadsPath(String serverId) =>
    '/servers/${Uri.encodeComponent(serverId)}/agent-state-history/reads';

Map<String, dynamic> agentStateReadsQuery({
  String? agentId,
  AgentStateReadLogCursor? before,
  int limit = agentStateReadsPageSize,
}) => <String, dynamic>{
  'limit': limit,
  if (agentId != null && agentId.isNotEmpty) 'agentId': agentId,
  if (before != null) ...{'before': before.readAt, 'beforeId': before.id},
};

Future<AgentStateReadLogPage> fetchAgentStateReads(
  AgentStateReadsQuery query,
  String serverId, {
  String? agentId,
  AgentStateReadLogCursor? before,
  int limit = agentStateReadsPageSize,
}) async => AgentStateReadLogPage.parse(
  await query(
    agentStateReadsPath(serverId),
    query: agentStateReadsQuery(agentId: agentId, before: before, limit: limit),
  ),
);

sealed class AgentStateReadLogState {
  const AgentStateReadLogState();
}

final class AgentStateReadLogLoading extends AgentStateReadLogState {
  const AgentStateReadLogLoading();
}

final class AgentStateReadLogReady extends AgentStateReadLogState {
  AgentStateReadLogReady({
    required List<AgentStateReadLogEntry> reads,
    required this.next,
    this.loadingMore = false,
    this.moreFailed = false,
  }) : reads = List.unmodifiable(reads);

  final List<AgentStateReadLogEntry> reads;
  final AgentStateReadLogCursor? next;
  final bool loadingMore;
  final bool moreFailed;

  AgentStateReadLogReady copyWith({
    List<AgentStateReadLogEntry>? reads,
    AgentStateReadLogCursor? next,
    bool clearNext = false,
    bool? loadingMore,
    bool? moreFailed,
  }) => AgentStateReadLogReady(
    reads: reads ?? this.reads,
    next: clearNext ? null : (next ?? this.next),
    loadingMore: loadingMore ?? this.loadingMore,
    moreFailed: moreFailed ?? this.moreFailed,
  );
}

final class AgentStateReadLogFailed extends AgentStateReadLogState {
  const AgentStateReadLogFailed();
}

final class AgentStateReadLogForbidden extends AgentStateReadLogState {
  const AgentStateReadLogForbidden();
}

typedef _StateReadScope = ({
  AgentStateReadsQuery query,
  String serverId,
  Object Function() readIdentity,
  String? agentId,
});

/// Fenced read-log controller for one server (and optional target agent).
/// Revalidates in place on revisit when seeded with a snapshot, hides on 403,
/// isolates page-1 loads from pagination, and drops any in-flight page after a
/// live scope/auth change, workspace end, or disposal.
class AgentStateReadLogController extends ChangeNotifier {
  AgentStateReadLogController({
    required AgentStateReadsQuery query,
    required String serverId,
    required Object Function() readScopeIdentity,
    String? agentId,
    this.pageSize = agentStateReadsPageSize,
    AgentStateReadLogPage? initialPage,
    this.onPageAccepted,
    this.onForbidden,
  }) : _scope = (
         query: query,
         serverId: serverId,
         readIdentity: readScopeIdentity,
         agentId: agentId,
       ),
       _boundIdentity = readScopeIdentity(),
       _state = initialPage == null
           ? const AgentStateReadLogLoading()
           : AgentStateReadLogReady(
               reads: initialPage.reads,
               next: initialPage.nextBefore,
             );

  final int pageSize;
  final void Function(AgentStateReadLogPage page, Object identity)?
  onPageAccepted;
  final void Function(Object identity)? onForbidden;

  _StateReadScope _scope;
  Object _boundIdentity;
  AgentStateReadLogState _state;
  int _scopeEpoch = 0;
  int _loadEpoch = 0;
  int _moreEpoch = 0;
  bool _disposed = false;

  bool get _scopeCurrent =>
      !_disposed && _scope.readIdentity() == _boundIdentity;

  AgentStateReadLogState get state =>
      _scopeCurrent ? _state : const AgentStateReadLogLoading();

  bool _isLoadCurrent(int scopeEpoch, int loadEpoch) =>
      _scopeCurrent && scopeEpoch == _scopeEpoch && loadEpoch == _loadEpoch;

  bool _isMoreCurrent(int scopeEpoch, int moreEpoch) =>
      _scopeCurrent && scopeEpoch == _scopeEpoch && moreEpoch == _moreEpoch;

  /// Invalidates all in-flight reads and clears visible audit state immediately
  /// (e.g. when `RaftClient.whenWorkspaceEnds` fires before a rebuild).
  void invalidate() {
    if (_disposed) return;
    _scopeEpoch++;
    _loadEpoch++;
    _moreEpoch++;
    _state = const AgentStateReadLogLoading();
    notifyListeners();
  }

  /// Rebinds the controller when server, account, role, or auth generation
  /// changes, cancelling any in-flight reads from the prior scope. Returns
  /// `true` when the scope changed and a fresh [load] is needed.
  bool updateScope({
    required AgentStateReadsQuery query,
    required String serverId,
    required Object Function() readScopeIdentity,
    String? agentId,
    AgentStateReadLogPage? initialPage,
  }) {
    if (_disposed) return false;
    final nextIdentity = readScopeIdentity();
    final nextScope = (
      query: query,
      serverId: serverId,
      readIdentity: readScopeIdentity,
      agentId: agentId,
    );
    if (serverId == _scope.serverId &&
        agentId == _scope.agentId &&
        nextIdentity == _boundIdentity) {
      _scope = nextScope;
      return false;
    }
    _scopeEpoch++;
    _loadEpoch++;
    _moreEpoch++;
    _scope = nextScope;
    _boundIdentity = nextIdentity;
    _state = initialPage == null
        ? const AgentStateReadLogLoading()
        : AgentStateReadLogReady(
            reads: initialPage.reads,
            next: initialPage.nextBefore,
          );
    notifyListeners();
    return true;
  }

  /// Loads page 1. On cold load or explicit [resetToLoading], enters loading
  /// before fetching; on revisit revalidation, keeps cached rows until an
  /// answer or 403 arrives. Bumps `_moreEpoch` so no stale pagination can
  /// merge into or error against the refreshed page.
  Future<void> load({bool resetToLoading = false}) async {
    if (!_scopeCurrent) return;
    final scopeEpoch = _scopeEpoch;
    final loadEpoch = ++_loadEpoch;
    _moreEpoch++;
    final scope = _scope;
    final boundIdentity = _boundIdentity;
    final current = _state;
    final keepReadyOnFailure =
        !resetToLoading && current is AgentStateReadLogReady;
    if (resetToLoading || current is! AgentStateReadLogReady) {
      _state = const AgentStateReadLogLoading();
      notifyListeners();
    } else if (current.loadingMore) {
      _state = current.copyWith(loadingMore: false);
      notifyListeners();
    }
    try {
      final page = await fetchAgentStateReads(
        scope.query,
        scope.serverId,
        agentId: scope.agentId,
        limit: pageSize,
      );
      if (!_isLoadCurrent(scopeEpoch, loadEpoch)) return;
      _moreEpoch++;
      _state = AgentStateReadLogReady(reads: page.reads, next: page.nextBefore);
      onPageAccepted?.call(page, boundIdentity);
      notifyListeners();
    } catch (error) {
      if (!_isLoadCurrent(scopeEpoch, loadEpoch)) return;
      if (agentStateReadFailure(error) == AgentStateReadFailure.forbidden) {
        _moreEpoch++;
        _state = const AgentStateReadLogForbidden();
        onForbidden?.call(boundIdentity);
        notifyListeners();
        return;
      }
      if (keepReadyOnFailure) return;
      _state = const AgentStateReadLogFailed();
      notifyListeners();
    }
  }

  Future<void> reload() => load(resetToLoading: true);

  /// Appends the next page after [AgentStateReadLogReady.next]. No-ops if a
  /// page is already loading or no cursor remains. Cancels any in-flight
  /// background page-1 revalidation so it cannot clobber the paginated list.
  Future<void> loadMore() async {
    if (!_scopeCurrent) return;
    final current = _state;
    if (current is! AgentStateReadLogReady ||
        current.loadingMore ||
        current.next == null) {
      return;
    }
    final cursor = current.next!;
    final scopeEpoch = _scopeEpoch;
    _loadEpoch++;
    final moreEpoch = ++_moreEpoch;
    final scope = _scope;
    final boundIdentity = _boundIdentity;
    _state = current.copyWith(loadingMore: true, moreFailed: false);
    notifyListeners();
    try {
      final page = await fetchAgentStateReads(
        scope.query,
        scope.serverId,
        agentId: scope.agentId,
        before: cursor,
        limit: pageSize,
      );
      if (!_isMoreCurrent(scopeEpoch, moreEpoch)) return;
      final now = _state;
      if (now is! AgentStateReadLogReady) return;
      final merged = appendStateReads(now.reads, page.reads);
      _state = AgentStateReadLogReady(
        reads: merged,
        next: page.nextBefore,
        loadingMore: false,
        moreFailed: false,
      );
      notifyListeners();
    } catch (error) {
      if (!_isMoreCurrent(scopeEpoch, moreEpoch)) return;
      if (agentStateReadFailure(error) == AgentStateReadFailure.forbidden) {
        _state = const AgentStateReadLogForbidden();
        onForbidden?.call(boundIdentity);
        notifyListeners();
        return;
      }
      final now = _state;
      if (now is! AgentStateReadLogReady) return;
      _state = now.copyWith(loadingMore: false, moreFailed: true);
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _scopeEpoch++;
    _loadEpoch++;
    _moreEpoch++;
    super.dispose();
  }
}
