// Reactive store for Agent Context View (`W45-15-15`), mirroring Web v1.45:
// - `store/agentContextViewStore.ts` (open view + keepForChannel)
// - `components/agentContextView/agentContextViewStatus.ts` (30s TTL cache)
// - `components/agentContextView/agentContextViewResult.ts` (single-attempt,
//   generation guard, HTTP cancellation, viewed-by self-outcome patch)
// - `components/agentContextView/agentContextViewState.ts` (ask / retry / 404)
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart'
    show RaftApiException, UploadCancellation;
import 'package:raft_ui/raft_ui.dart';

import '../data/agent_context_view_api.dart';
import '../data/workspace_controller.dart';
import 'channel_side_store.dart';

export 'package:raft_ui/raft_ui.dart'
    show OpenAgentContextView, agentContextViewKey;

/// Binds [AgentContextViewApi] to a workspace session:
/// - `status` and `context-views` use [WorkspaceController.query].
/// - `messages/:messageId/context` uses `w.client.getStream` so the raw JSON
///   text is preserved verbatim and [UploadCancellation] aborts the HTTP
///   stream on the server.
AgentContextViewApi agentContextViewApiForWorkspace(WorkspaceController w) {
  return AgentContextViewApi(
    query: (path, {query}) => w.query(path, query: query),
    rawGet: (path, {cancellation}) =>
        _readRawContextStream(w, path, cancellation: cancellation),
  );
}

Future<String> _readRawContextStream(
  WorkspaceController w,
  String path, {
  UploadCancellation? cancellation,
}) async {
  final body = await w.client.getStream(
    path,
    cancellation: cancellation,
    receiveTimeout: const Duration(seconds: 65),
  );
  if (body.statusCode != 200) {
    await body.stream.drain<void>();
    throw RaftApiException.response(
      'Unexpected context view status.',
      status: body.statusCode,
    );
  }
  final builder = BytesBuilder(copy: false);
  await for (final chunk in body.stream) {
    builder.add(chunk);
  }
  return utf8.decode(builder.takeBytes());
}

final class _StatusCacheRecord {
  const _StatusCacheRecord({this.result, this.at, this.pending = false});

  final AgentContextViewStatusFetch? result;
  final DateTime? at;
  final bool pending;
}

typedef _WorkspaceScope = ({
  int generation,
  String? userId,
  String? serverId,
  String? role,
});

/// Session-scoped reactive store for Agent Context View.
///
/// Combines the per-agent 30-second status cache, the currently open message
/// context view, single-flight status deduplication, generation-guarded and
/// cancellable context fetches, viewed-by self-outcome patching, and automatic
/// cleanup when switching channels, switching servers, or signing out.
class AgentContextViewStore extends ChangeNotifier {
  AgentContextViewStore._workspace(WorkspaceController w)
    : _workspace = w,
      _api = agentContextViewApiForWorkspace(w),
      _now = DateTime.now,
      _currentUserId = (() => w.client.user?.id),
      _onFocusContext = (() => ChannelSideStore.of(w).focus('context')),
      _lastScope = _scopeOf(w) {
    w.addListener(_workspaceChanged);
  }

  /// Injectable constructor for deterministic unit tests.
  @visibleForTesting
  AgentContextViewStore.forTest({
    required this._api,
    DateTime Function()? now,
    String? Function()? currentUserId,
    this._onFocusContext,
  }) : _workspace = null,
       _now = now ?? DateTime.now,
       _currentUserId = currentUserId ?? (() => null),
       _lastScope = null;

  /// How long a settled per-agent status answer (`Loaded` or `Gone`) is kept
  /// fresh (`STATUS_TTL_MS = 30_000` in Web `agentContextViewStatus.ts`).
  static const Duration statusTtl = Duration(seconds: 30);

  static final _owners = Expando<AgentContextViewStore>();

  /// The session-bound store for [w], created on first use and disposed when
  /// [w]'s session ends.
  static AgentContextViewStore of(WorkspaceController w) {
    final existing = _owners[w];
    if (existing != null) return existing;
    final created = _owners[w] = AgentContextViewStore._workspace(w);
    w.services.disposeWithSession(created.dispose);
    return created;
  }

  final WorkspaceController? _workspace;
  final AgentContextViewApi _api;
  final DateTime Function() _now;
  final String? Function() _currentUserId;
  final VoidCallback? _onFocusContext;
  _WorkspaceScope? _lastScope;

  final _statusCache = <String, _StatusCacheRecord>{};
  final _statusInflight = <String, Future<void>>{};

  OpenAgentContextView? _open;
  String? _resultKey;
  AgentContextViewAnswer? _answer;
  List<AgentContextViewRecord>? _viewedBy;

  int _scopeEpoch = 0;
  int _askSeq = 0;
  int _generation = 0;
  UploadCancellation? _cancellation;
  ({String key, Future<void> future})? _contextInflight;
  bool _disposed = false;

  /// The currently open context view, or `null` when closed.
  OpenAgentContextView? get open => _open;

  /// The context answer for [open], or `null` while closed or not yet asked.
  AgentContextViewAnswer? get answer {
    final current = _open;
    if (current == null || _resultKey != current.key) return null;
    return _answer;
  }

  /// Audited viewers for [open] (newest first), or `null` until loaded.
  List<AgentContextViewRecord>? get viewedBy {
    final current = _open;
    if (current == null || _resultKey != current.key) return null;
    return _viewedBy;
  }

  /// Derived UI body state for [open], or `null` when closed.
  AgentContextViewBodyState? get bodyState {
    final current = _open;
    if (current == null) return null;
    return agentContextViewBodyState(statusEntryFor(current.agentId), answer);
  }

  /// Where the open context was restored from when `verification == verified`.
  AgentContextViewSourceKind? get verifiedSource {
    final currentAnswer = answer;
    if (currentAnswer is AgentContextViewAnswerOk &&
        currentAnswer.context.verification ==
            AgentContextViewVerification.verified) {
      return currentAnswer.context.source.kind;
    }
    return null;
  }

  /// The answer for [key], or `null` if [key] is not the active result.
  AgentContextViewAnswer? answerFor(String key) =>
      _resultKey == key ? _answer : null;

  /// Audited viewers for [key], or `null` if [key] is not the active result.
  List<AgentContextViewRecord>? viewedByFor(String key) =>
      _resultKey == key ? _viewedBy : null;

  /// The raw cached status fetch result for [agentId], if settled.
  AgentContextViewStatusFetch? statusFetchFor(String agentId) =>
      _statusCache[agentId]?.result;

  /// Whether a status request for [agentId] is currently in flight.
  bool isStatusPending(String agentId) =>
      _statusCache[agentId]?.pending ?? false;

  /// Client-side status entry for [agentId] in `raft_ui`'s vocabulary.
  AgentContextViewStatusEntry? statusEntryFor(String agentId) {
    final record = _statusCache[agentId];
    if (record == null) return null;
    return switch (record.result) {
      AgentContextViewStatusLoaded(:final status) =>
        AgentContextViewStatusEntryLoaded(status),
      AgentContextViewStatusGone() => const AgentContextViewStatusEntryGone(),
      AgentContextViewStatusFailed() =>
        record.pending
            ? const AgentContextViewStatusEntryLoading()
            : const AgentContextViewStatusEntryFailed(),
      null =>
        record.pending ? const AgentContextViewStatusEntryLoading() : null,
    };
  }

  bool _isStatusFresh(_StatusCacheRecord? record) {
    if (record == null || record.at == null) return false;
    final settled =
        record.result is AgentContextViewStatusLoaded ||
        record.result is AgentContextViewStatusGone;
    if (!settled) return false;
    final age = _now().difference(record.at!);
    return !age.isNegative && age < statusTtl;
  }

  /// Fetches `agentId`'s context-view status unless a fresh answer is cached
  /// (`force: true` asks anyway). Concurrent calls for the same `agentId`
  /// share one in-flight request.
  ///
  /// - `Loaded` and `Gone` (404) are cached for [statusTtl].
  /// - `Gone` also closes [open] if it belongs to `agentId`.
  /// - `Failed` drops any previously kept status and is never cached as fresh.
  Future<void> loadStatus(String agentId, {bool force = false}) {
    if (_disposed) return Future<void>.value();
    final running = _statusInflight[agentId];
    if (running != null) return running;
    if (!force && _isStatusFresh(_statusCache[agentId])) {
      return Future<void>.value();
    }

    final epoch = _scopeEpoch;
    final previous = _statusCache[agentId];
    _statusCache[agentId] = _StatusCacheRecord(
      result: previous?.result,
      at: previous?.at,
      pending: true,
    );
    notifyListeners();

    late final Future<void> request;
    request = () async {
      try {
        final fetched = await _api.fetchStatus(agentId);
        if (_disposed || epoch != _scopeEpoch) return;
        switch (fetched) {
          case AgentContextViewStatusLoaded():
            _statusCache[agentId] = _StatusCacheRecord(
              result: fetched,
              at: _now(),
              pending: false,
            );
            notifyListeners();
          case AgentContextViewStatusGone():
            _statusCache[agentId] = _StatusCacheRecord(
              result: fetched,
              at: _now(),
              pending: false,
            );
            if (_open?.agentId == agentId) {
              _clearOpenState();
            }
            notifyListeners();
          case AgentContextViewStatusFailed():
            // A failure is not an answer: drop any kept status so neither the
            // menu nor the panel acts on stale data.
            _statusCache[agentId] = const _StatusCacheRecord(
              result: AgentContextViewStatusFailed(),
              at: null,
              pending: false,
            );
            notifyListeners();
        }
      } finally {
        if (identical(_statusInflight[agentId], request)) {
          _statusInflight.remove(agentId);
        }
      }
    }();

    _statusInflight[agentId] = request;
    return request;
  }

  /// Marks `agentId` as HTTP 404 (`Gone`) in the status cache and notifies.
  void markGone(String agentId) {
    if (_disposed) return;
    _statusCache[agentId] = _StatusCacheRecord(
      result: const AgentContextViewStatusGone(),
      at: _now(),
      pending: false,
    );
    notifyListeners();
  }

  /// Opens [view] beside its conversation, focuses the `context` side card,
  /// and asks for its status and context.
  Future<void> openFor(OpenAgentContextView view) {
    if (_disposed) return Future<void>.value();
    _onFocusContext?.call();
    final key = view.key;
    final switching = _open?.key != key;
    if (_resultKey != null && _resultKey != key) {
      _abandon();
      _resultKey = null;
      _answer = null;
      _viewedBy = null;
    }
    if (switching) {
      _askSeq++;
    }
    _open = view;
    notifyListeners();
    return ask(view);
  }

  /// Ensures `view.agentId`'s status is current (`force: true` asks anyway)
  /// and, if [view] is still the open view:
  /// - `Gone` → closes the panel.
  /// - `Available` → fetches the message context (once per opening, or again
  ///   when `force: true`).
  /// - `Unavailable` → fetches `viewedBy` only (nothing asked of the Computer).
  Future<void> ask(OpenAgentContextView view, {bool force = false}) async {
    if (_disposed) return;
    final askId = ++_askSeq;
    await loadStatus(view.agentId, force: force);
    if (_disposed || askId != _askSeq) return;
    final current = _open;
    if (current == null || current.key != view.key) return;
    final fetched = _statusCache[view.agentId]?.result;
    switch (fetched) {
      case AgentContextViewStatusLoaded(:final status):
        switch (status) {
          case AgentContextViewStatusAvailable():
            await _loadContext(view, force: force);
          case AgentContextViewStatusUnavailable():
            await _loadViewedByOnly(view);
        }
      case AgentContextViewStatusGone():
        close();
      case AgentContextViewStatusFailed():
      case null:
        return;
    }
  }

  /// Forces a fresh status reload and context fetch for [open].
  Future<void> retry() async {
    final current = _open;
    if (current == null || _disposed) return;
    await ask(current, force: true);
  }

  /// Closes the open context view, aborts any in-flight request, and discards
  /// its answer and viewed-by list.
  void close() {
    if (_disposed) return;
    final hadState =
        _open != null ||
        _resultKey != null ||
        _answer != null ||
        _viewedBy != null ||
        _cancellation != null;
    _clearOpenState();
    if (hadState) {
      notifyListeners();
    }
  }

  /// Keeps [open] only if it belongs to [channelId]; otherwise closes it
  /// (`keepAgentContextViewFor` in Web `agentContextViewStore.ts:48-51`).
  void keepForChannel(String? channelId) {
    final current = _open;
    if (current != null && current.hostChannelId != channelId) {
      close();
    }
  }

  void _clearOpenState() {
    _askSeq++;
    _abandon();
    _open = null;
    _resultKey = null;
    _answer = null;
    _viewedBy = null;
  }

  void _abandon() {
    _generation++;
    final cancel = _cancellation;
    _cancellation = null;
    _contextInflight = null;
    cancel?.cancel();
  }

  Future<void> _loadContext(OpenAgentContextView view, {bool force = false}) {
    final key = view.key;
    if (!force && _resultKey == key && _answer != null) {
      final running = _contextInflight;
      if (running != null && running.key == key) {
        return running.future;
      }
      return Future<void>.value();
    }
    _abandon();
    final mine = _generation;
    final cancellation = UploadCancellation();
    _cancellation = cancellation;
    _resultKey = key;
    _answer = const AgentContextViewAnswerLoading();
    _viewedBy = null;
    notifyListeners();

    final future = _attempt(view, _currentUserId(), key, mine, cancellation);
    _contextInflight = (key: key, future: future);
    return future;
  }

  Future<void> _attempt(
    OpenAgentContextView view,
    String? viewerId,
    String key,
    int mine,
    UploadCancellation cancellation,
  ) async {
    final answer = await _api.fetchContext(
      view.agentId,
      view.messageId,
      cancellation: cancellation,
    );
    if (_disposed || mine != _generation || cancellation.cancelled) return;
    _contextInflight = null;
    _cancellation = null;
    _answer = answer;
    if (answer is AgentContextViewAnswerGone) {
      _statusCache[view.agentId] = _StatusCacheRecord(
        result: const AgentContextViewStatusGone(),
        at: _now(),
        pending: false,
      );
      if (_open?.key == key) {
        _clearOpenState();
      }
      notifyListeners();
      return;
    }
    notifyListeners();

    final AgentContextViewOutcome seen = switch (answer) {
      AgentContextViewAnswerOk() => AgentContextViewOutcome.ok,
      AgentContextViewAnswerFailed(:final reason) => _outcomeForFailure(reason),
      AgentContextViewAnswerLoading() => AgentContextViewOutcome.readFailed,
      AgentContextViewAnswerGone() => AgentContextViewOutcome.refused,
    };
    await _loadViewedBy(view, key, mine, own: (viewerId: viewerId, seen: seen));
  }

  Future<void> _loadViewedByOnly(OpenAgentContextView view) async {
    final key = view.key;
    _abandon();
    final mine = _generation;
    _resultKey = key;
    _answer = null;
    _viewedBy = null;
    notifyListeners();
    await _loadViewedBy(view, key, mine);
  }

  Future<void> _loadViewedBy(
    OpenAgentContextView view,
    String key,
    int mine, {
    ({String? viewerId, AgentContextViewOutcome seen})? own,
  }) async {
    final records = await _api.fetchViewedBy(
      view.agentId,
      messageId: view.messageId,
    );
    if (_disposed || mine != _generation || records == null) return;
    var resolved = records;
    final viewerId = own?.viewerId;
    if (own != null && viewerId != null && viewerId.isNotEmpty) {
      final ownIndex = records.indexWhere(
        (row) => !row.isAgentViewer && row.viewer?.id == viewerId,
      );
      if (ownIndex >= 0 && records[ownIndex].outcome != own.seen) {
        final row = records[ownIndex];
        final copy = List<AgentContextViewRecord>.of(records);
        copy[ownIndex] = AgentContextViewRecord(
          viewer: row.viewer,
          at: row.at,
          outcome: own.seen,
          isAgentViewer: row.isAgentViewer,
          query: row.query,
          grant: row.grant,
        );
        resolved = List<AgentContextViewRecord>.unmodifiable(copy);
      }
    }
    if (_resultKey == key) {
      _viewedBy = resolved;
      notifyListeners();
    }
  }

  static _WorkspaceScope _scopeOf(WorkspaceController w) => (
    generation: w.client.generation,
    userId: w.client.user?.id,
    serverId: w.server?.id,
    role: w.server?.string('role'),
  );

  void _workspaceChanged() {
    final w = _workspace;
    if (w == null || _disposed) return;
    final scope = _scopeOf(w);
    if (scope != _lastScope) {
      _lastScope = scope;
      final hadAnything =
          _open != null ||
          _resultKey != null ||
          _statusCache.isNotEmpty ||
          _statusInflight.isNotEmpty;
      _scopeEpoch++;
      _statusCache.clear();
      _statusInflight.clear();
      _clearOpenState();
      if (hadAnything) {
        notifyListeners();
      }
      return;
    }
    if (scope.userId == null || scope.serverId == null) {
      close();
      return;
    }
    keepForChannel(w.channel?.id);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _workspace?.removeListener(_workspaceChanged);
    _scopeEpoch++;
    _clearOpenState();
    _statusCache.clear();
    _statusInflight.clear();
    super.dispose();
  }
}

AgentContextViewOutcome _outcomeForFailure(
  AgentContextViewFailureReason reason,
) {
  return switch (reason) {
    AgentContextViewFailureReason.offline => AgentContextViewOutcome.offline,
    AgentContextViewFailureReason.oldDaemon =>
      AgentContextViewOutcome.oldDaemon,
    AgentContextViewFailureReason.agentMoved =>
      AgentContextViewOutcome.agentMoved,
    AgentContextViewFailureReason.notFound => AgentContextViewOutcome.notFound,
    AgentContextViewFailureReason.expired => AgentContextViewOutcome.expired,
    AgentContextViewFailureReason.unsupportedRuntime =>
      AgentContextViewOutcome.unsupportedRuntime,
    AgentContextViewFailureReason.tooLarge => AgentContextViewOutcome.tooLarge,
    AgentContextViewFailureReason.readFailed =>
      AgentContextViewOutcome.readFailed,
    AgentContextViewFailureReason.noComputer =>
      AgentContextViewOutcome.noComputer,
    AgentContextViewFailureReason.contextMismatch =>
      AgentContextViewOutcome.contextMismatch,
    AgentContextViewFailureReason.mediaRemoved =>
      AgentContextViewOutcome.mediaRemoved,
    AgentContextViewFailureReason.newerSessionFormat =>
      AgentContextViewOutcome.newerSessionFormat,
    AgentContextViewFailureReason.notRecorded =>
      AgentContextViewOutcome.notRecorded,
  };
}
