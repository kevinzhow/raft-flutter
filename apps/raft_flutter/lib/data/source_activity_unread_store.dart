import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart'
    show
        ActivityChangedEvent,
        canonicalUint64,
        canonicalWireSeq,
        ReadStateLedger;

import 'activity_done_state.dart';
import 'activity_object_rows.dart';
import 'activity_unread_snapshot.dart';
import 'device_preferences.dart';
import 'inbox_background_refresh.dart';
import 'inbox_convergence.dart';
import 'inbox_in_place_unread.dart';
import 'object_activity_api.dart';
import 'raft_api_gateway.dart';
import 'resource_row_reconcile.dart';
import 'source_read_all_transport.dart';
import 'task_conversation_row.dart';
import 'task_waiting_on_you.dart';

/// Accepted session facts and notifications consumed by the inbox projection.
abstract interface class ActivityUnreadAuthority implements Listenable {
  RaftClient get client;
  RaftRecord? get server;
  List<RaftChannel> get channels;
  List<RaftChannel> get dms;
  ReadStateLedger get readState;
  SourceActivityUnreadStore get activityUnread;
  SourceActivityUnreadStore? get activityUnreadIfBound;
  Future<dynamic> sharedQuery(String path, {Map<String, dynamic>? query});
}

/// Current-server Activity attention, owned independently of the Activity page.
///
/// Source socketBridge owns boot at rooms:joined (with a two-second offline
/// fallback). A live message first patches its listed row's unread in place
/// ([InboxInPlaceUnread], Web #244), then asks for the realtime re-read
/// through [InboxBackgroundRefresh] (leading+trailing 2.5 s, nothing while the
/// app is hidden). A canonical inbox response owns this total; Chat unread
/// counters never substitute for it.
///
/// The server lists a new message in the inbox about a second after the socket
/// announces it, so a window read 150 ms after `message:new` can predate it.
/// An event therefore also records what the window must reach
/// ([InboxConvergence]) and the store reads again at 0.7 s, 1.5 s and 3 s until
/// it does.
class SourceActivityUnreadStore extends ChangeNotifier {
  SourceActivityUnreadStore(
    this.workspace, {
    required this._projectReadState,
    required this._holdsUnread,
    this._liveUnread,
  }) {
    workspace.addListener(_workspaceChanged);
    _subscription = workspace.client.events.listen(_event);
    _readObserver = InterceptorsWrapper(
      onRequest: (request, next) {
        final requestScope = scope;
        if (_isReadWrite(request) &&
            request.headers['X-Server-Id'] == workspace.client.serverId &&
            requestScope != null) {
          _readScopes[request] = (
            scope: requestScope,
            authority: _authorityEpoch,
          );
        }
        next.next(request);
      },
      onResponse: (response, next) {
        final request = response.requestOptions;
        final requestScope = _readScopes[request];
        if (_isReadWrite(request) &&
            request.extra[sourceDoneOwnsReadRefresh] != true &&
            requestScope != null &&
            requestScope.scope == scope &&
            requestScope.authority == _authorityEpoch &&
            (hasAcceptedWindow || _inFlight != null) &&
            !_denied) {
          // Source registerPersistedChannelReadListener closes stale snapshots
          // only after a successful persisted read in the same authority.
          _persistedRead(request);
        }
        next.next(response);
      },
    );
    workspace.client.http.interceptors.add(_readObserver);
    _bind();
  }

  final ActivityUnreadAuthority workspace;
  final Map<String, dynamic> Function(
    Map<String, dynamic>, {
    required bool admitInboxFrontier,
    Map<String, dynamic>? retained,
  })
  _projectReadState;
  final bool Function(String) _holdsUnread;
  final LiveUnread Function(Map message)? _liveUnread;
  late final StreamSubscription<RaftEvent> _subscription;
  final _pageEvents = StreamController<RaftEvent>.broadcast(sync: true);
  late final Interceptor _readObserver;
  final _readScopes = Expando<({String scope, int authority})>();
  Timer? _boot;
  final _settling = <String, Timer>{};
  final _rowRereads = <String, InboxWant>{};
  Map<String, InboxWant> _activeRowRereads = const {};
  Timer? _rowRereadTimer;
  int _rowRereadEpoch = 0;
  final _inPlace = InboxInPlaceUnread();
  final _remoteDone = RemoteActivityDoneHolds();
  final _live = <String, LiveUnread>{};
  late final _background = InboxBackgroundRefresh(
    read: () => unawaited(refresh()),
    now: () => clock(),
    watched: () => hasListeners,
  );
  String? _scope;
  bool _started = false, _everBound = false, _disposed = false, _denied = false;
  int _revision = 0, _request = 0, _authorityEpoch = 0;
  // Web's catch-up retries (1.5 s, 3 s) also read nothing while hidden; ours
  // keep their own 0.7/1.5/3 s schedule and budget. Like the throttle they run
  // only while a surface listens (see [addListener]).
  late final _convergence = InboxConvergence(
    retry: () {
      if (!_background.deferWhileHidden()) unawaited(refresh());
    },
    now: () => clock(),
  );

  /// The time source of the freshness guard and the retry budget; tests that
  /// pump fake time replace it.
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;
  DateTime? _acceptedAt;
  Future<void>? _inFlight, _trailing;
  Completer<void>? _trailingCompletion;
  List<Map<String, dynamic>> _rows = [];

  /// The live task as last seen from `task:updated`, by task id (cleared with
  /// the server scope): Web taskStore's previous task for the waiting check.
  final Map<String, Map<String, dynamic>> _lastTasks = {};

  /// The rows the server last served, before a row patched in place was kept
  /// over its stale answer: what a convergence wait is judged against.
  List<Map<String, dynamic>> _served = [];
  int? _total;
  int _objectUnread = 0;

  /// The newest-first first-page inbox window accepted by this session, kept
  /// whole so a page opened later paints it at once (Web's single inboxStore
  /// feeds the badge and the list from the same `items`).
  Map<String, dynamic>? _window;
  int _windowSerial = 0;
  static int _serials = 0;

  /// [beginRead] of the newest server answer accepted; 0 when unknown.
  int _acceptedTicket = 0;
  static int _tickets = 0;

  /// First-page windows accepted so far, see [pendingResumeRead].
  int _acceptedFirstPages = 0;

  static const _firstPageLimit = 30;
  static const _rowRereadDelay = Duration(milliseconds: 1500);
  static final _rowIdPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  static final _readPathPattern = RegExp(r'^/channels/([^/]+)/read(?:-all)?$');

  /// Request shape of [windowSince], in the same form as the Activity page's
  /// list view key (path and filters, without the window).
  static final defaultInboxView = jsonEncode([
    '/channels/inbox',
    {'sort': 'desc', 'filter': 'all'},
  ]);

  static final unreadInboxView = jsonEncode([
    '/channels/inbox',
    {'sort': 'desc', 'filter': 'unread'},
  ]);

  /// Only facts a mounted Activity page consumes. Extra page events never
  /// activate session reads; the existing background policy stays unchanged.
  /// A page mounted without a bound store keeps its client event subscription
  /// for that mount; creating a store later does not rebind that subscription.
  Stream<RaftEvent> get pageEvents => _pageEvents.stream;

  static bool reconcilesPage(RaftEvent event, String? serverId) {
    final name = event.name;
    if (name == ActivityChangedEvent.name) {
      return serverId != null && objectActivityChangedServer(event) == serverId;
    }
    return name.startsWith('message:') ||
        name.startsWith('read_state:') ||
        name.startsWith('scope_read:') ||
        name.startsWith('thread:') ||
        name == 'sync:resume:response';
  }

  bool _pageEvent(RaftEvent event) =>
      reconcilesPage(event, workspace.client.serverId) ||
      changesAuthority(event.name) ||
      const {
        'task:updated',
        'task:created',
        'to-answer:changed',
        'rooms:joined',
      }.contains(event.name);

  static bool changesAuthority(String name) => const {
    'channel:removed',
    'channel:updated',
    'channel:members-updated',
    'channel:authority-updated',
  }.contains(name);

  /// Process-wide monotonic id of the newest window this store accepted; 0
  /// before any. Pages record the id they last synchronised with.
  int get windowSerial => _windowSerial;

  /// A process-wide ticket taken as an inbox request is sent. An answer whose
  /// request was sent before the one of the answer already accepted is older
  /// and never replaces it ([acceptWindow]'s `readTicket`).
  static int beginRead() => ++_tickets;

  /// A copy of the first-page window accepted after [serial], or null when the
  /// page already presented it (or newer) or no window is accepted.
  Map<String, dynamic>? windowSince(int serial) {
    final window = _window;
    if (!hasAcceptedWindow || window == null || _windowSerial <= serial) {
      return null;
    }
    return RaftApiGateway.copyDecoded(window) as Map<String, dynamic>;
  }

  Object? _scopeKey, _scopeCapabilities, _scopeMembership;
  String? _scopeCache;

  String? _currentScope() {
    final client = workspace.client;
    final server = workspace.server;
    if (!client.signedIn ||
        client.user?.id.isEmpty != false ||
        server == null ||
        client.serverId != server.id) {
      return null;
    }
    final key = (
      client.origin,
      client.generation,
      client.user!.id,
      server.id,
      server.string('role'),
    );
    final caps = server.json['capabilities'];
    final membership = server.json['membership'];
    if (_scopeCache != null &&
        key == _scopeKey &&
        (identical(caps, _scopeCapabilities) ||
            rowDeepEquals(caps, _scopeCapabilities)) &&
        (identical(membership, _scopeMembership) ||
            rowDeepEquals(membership, _scopeMembership))) {
      return _scopeCache;
    }
    _scopeKey = key;
    _scopeCapabilities = caps;
    _scopeMembership = membership;
    return _scopeCache = jsonEncode([
      client.origin,
      client.generation,
      client.user!.id,
      server.id,
      server.string('role'),
      caps,
      membership,
    ]);
  }

  /// Capture this authority when accepting an independently loaded page window.
  String? get scope => _currentScope();
  int get authorityEpoch => _authorityEpoch;
  bool get hasAcceptedWindow =>
      !_disposed && _scope == scope && _total != null && !_denied;
  int? get totalUnreadCount =>
      hasAcceptedWindow ? _total! + _objectUnread : null;
  bool get hasAttention => (totalUnreadCount ?? 0) > 0;

  /// A copy of the currently accepted server window, never raw socket rows.
  List<Map<String, dynamic>> get acceptedRows => hasAcceptedWindow
      ? [for (final row in _rows) Map<String, dynamic>.from(row)]
      : const [];

  /// Can the shared read ledger update this channel's rows and unread total
  /// without fetching another window?
  bool coversConversationRead(String id, BigInt seq, int version) {
    bool hasUncoveredActivity(InboxWant? want) {
      final latest = want?.seq;
      return want?.channelId == id && (latest == null || latest > seq);
    }

    if (!hasAcceptedWindow ||
        _convergence.pending.any(hasUncoveredActivity) ||
        hasUncoveredActivity(_rowRereads[id]) ||
        hasUncoveredActivity(_activeRowRereads[id])) {
      return false;
    }
    // Only rows in the current window drive the unread total's delta. A row
    // kept in the cached first page alone needs a fresh server total.
    if (!_rows.any((row) => activityScopeId(row) == id)) return false;
    for (final rows in [
      _rows,
      if (_window?['items'] case final List seed) seed.whereType<Map>(),
    ]) {
      for (final row in rows) {
        if (activityScopeId(row) != id) continue;
        final frontier = row['readState'];
        if ((row['kind'] != 'channel' && row['kind'] != 'dm') ||
            frontier is! Map ||
            frontier['kind'] != 'present' ||
            frontier['markedUnread'] == true ||
            frontier['readStateVersion'] is! int ||
            (frontier['readStateVersion'] as int) > version ||
            activityUnreadCountOwnsCursor(row, seq, version) ||
            !readCoversActivityFrontiers(row, seq)) {
          return false;
        }
      }
    }
    return true;
  }

  /// Start the session's socket-driven work. Construction and borrowing only
  /// retain state; the session owner starts this at server selection or rooms.
  void start() {
    if (_disposed || _started) return;
    _started = true;
    _bind(activate: true);
  }

  static void activateForRooms(ActivityUnreadAuthority workspace) {
    if (workspace.activityUnreadIfBound == null) {
      // A restored session can join before a view or selection borrowed it.
      unawaited(workspace.activityUnread.refresh());
    } else {
      workspace.activityUnread.start();
    }
  }

  void _bind({bool activate = false}) {
    if (_disposed) return;
    final next = scope;
    if (next == _scope && !activate) return;
    if (next != _scope) {
      _revision++;
      _request++;
      _authorityEpoch++;
      _scope = next;
      _total = null;
      _rows = [];
      _lastTasks.clear();
      _served = [];
      _window = null;
      _acceptedTicket = 0;
      _denied = false;
      _acceptedAt = null;
      _convergence.reset();
      _boot?.cancel();
      _resetBackground();
      _inFlight = null;
      _finishTrailing();
    }
    if (!_started || next == null) return;
    if (_everBound) {
      // Source Sidebar server-switch reset; this is not a connect-time fetch.
      unawaited(refresh());
    } else {
      _everBound = true;
      _boot = Timer(const Duration(seconds: 2), () {
        _boot = null;
        unawaited(refresh());
      });
    }
  }

  void _workspaceChanged() {
    if (_disposed) return;
    final previous = _scope;
    _bind();
    final changed = _projectReadStateRows();
    if (previous != _scope || changed) notifyListeners();
  }

  bool _isReadWrite(RequestOptions request) =>
      request.method == 'POST' &&
      (_readPathPattern.hasMatch(request.path) ||
          request.path == '/channels/inbox/read-all');

  // routes/objects.ts emits activity:changed with the request id immediately
  // before the matching Done, which has no id. A superseded local Done echo
  // must not remove the row already restored by our Undo refresh.
  // Unrelated frames can intervene. Match the object and the original Done
  // frontier once, and bound orphaned pairs if receiver pushes are disabled.
  final _supersededObjects = <(String, BigInt?), DateTime>{};

  void _event(RaftEvent event) {
    if (_disposed) return;
    _workspaceChanged();
    final payload = event.payload;
    if (payload is Map &&
        payload['serverId'] is String &&
        payload['serverId'] != workspace.client.serverId) {
      return;
    }
    if (event.name == RemoteActivityDone.name) {
      _receiveRemoteDone(event);
      return;
    }
    if (_scope != null && _quietByFullMovementRule(event)) return;
    if (changesAuthority(event.name) && _convergence.hasPending) {
      final id = payload is Map ? payload['channelId'] ?? payload['id'] : null;
      final affected = <String?>{
        for (final row in _rows)
          if (rowChannelIds(row).contains(id)) activityScopeId(row),
        if (_window?['items'] case final List items)
          for (final row in items.whereType<Map>())
            if (rowChannelIds(row).contains(id)) activityScopeId(row),
      };
      _convergence.forgetWhere(
        (scope) =>
            id is! String ||
            id.isEmpty ||
            scope == id ||
            affected.contains(scope),
      );
    }
    if (changesAuthority(event.name) && _hasRowRereads) {
      _cancelRowRereads();
      _background.request();
    }
    final ownObjectWrite = ObjectActivityApi.takeOwnEcho(
      workspace.client,
      event,
    );
    if (ownObjectWrite != null && ownObjectWrite.superseded) {
      final now = clock();
      _supersededObjects.removeWhere((_, until) => !now.isBefore(until));
      final key = (
        ownObjectWrite.key,
        canonicalUint64(ownObjectWrite.throughSeq),
      );
      _supersededObjects.remove(key);
      if (_supersededObjects.length >= 64) {
        _supersededObjects.remove(_supersededObjects.keys.first);
      }
      _supersededObjects[key] = now.add(const Duration(seconds: 5));
    }
    if (ownObjectWrite == null || !_applyOwnObjectWrite(ownObjectWrite)) {
      _handleEvent(event);
    }
    if (!_disposed && _pageEvent(event)) _pageEvents.add(event);
  }

  /// The shared totals may describe a longer or filtered list than the
  /// cached first page. A Done on either must respect the other's newer row.
  void _receiveRemoteDone(RaftEvent event) {
    final done = RemoteActivityDone.read(
      event.payload,
      workspace.client.serverId,
    );
    if (done == null) return;
    final now = clock();
    if (done.isObject && done.done) {
      final until = _supersededObjects.remove((done.key, done.position));
      if (until != null && now.isBefore(until)) return;
    }
    if (!hasAcceptedWindow) return;
    final active = _undoWant(_activeRowRereads, done);
    final queued = _undoWant(_rowRereads, done);
    if (!done.done) {
      final through = _remoteDone.release(done, now);
      // Object Undo also emits activity:changed. Never send an object id
      // through the conversation re-read endpoint.
      if (done.isObject ||
          through == null && (active != null || queued != null)) {
        return;
      }
      active?.retired = true;
      final undo = _InboxUndoWant(done, through);
      if (_canInsertRow(undo.channelId) && !_rowRereads.containsKey(done.id)) {
        _rowRereads[done.id] = undo;
        _scheduleRowReread();
      }
      return;
    }
    final waiting = _rowRereads[done.id];
    final reading = _activeRowRereads[done.id];
    if (!done.isObject) {
      final through = done.position;
      if (waiting is _InboxInsertWant &&
          (waiting is! _InboxUndoWant || queued != null) &&
          (through == null || waiting.seq == null || waiting.seq! <= through)) {
        _rowRereads.remove(done.id);
      }
      // With a position the answer itself may already contain newer activity.
      if (through == null &&
          reading is _InboxInsertWant &&
          (reading is! _InboxUndoWant || active != null)) {
        reading.retired = true;
      }
    }
    final window = _window;
    bool matches(Map row) => RemoteActivityDone.keyOf(row) == done.key;
    final listed = _rows.where(matches).firstOrNull;
    final cached = (window?['items'] as List?)
        ?.whereType<Map>()
        .where(matches)
        .firstOrNull;
    if (cached != null && !done.covers(cached) ||
        listed != null && !done.covers(listed)) {
      return;
    }

    // A scope (e.g. Artifacts) or Unread's kept rows may be the only
    // presentation of this row. Drop it there before publishing a new seed.
    _pageEvents.add(event);
    final row = listed ?? cached;
    if (row == null) {
      _remoteDone.rememberAbsent(
        done,
        now,
        releasedThrough: (queued ?? active)?.releasedThrough,
        restoring: !done.isObject && (waiting != null || reading != null),
      );
      return;
    }
    _remoteDone.remember(done, row, now);
    if (listed != null) {
      if (done.isObject) {
        if (activityObjectHasUnread(listed) && _objectUnread > 0) {
          _objectUnread--;
        }
      } else {
        _total = (_total! - _count(listed['unreadCount'])).clamp(0, 1 << 53);
      }
    }
    _rows = _rows.where((row) => !done.covers(row)).toList();
    _served = _served.where((row) => !done.covers(row)).toList();
    if (window != null) {
      _window = {
        ...ActivityDoneState.withoutRows(
          window,
          done.covers,
          tail: cached == null ? listed : null,
        ),
        'totalUnreadCount': _total,
      };
      _windowSerial = ++_serials;
    }
    notifyListeners();
  }

  /// Scoped lists are not part of the badge's accepted rows. Keep their
  /// own Done against older answers, including rows held on Unread.
  bool dropPageDone(
    Object? payload,
    List<Map<String, dynamic>> rows,
    ActivityUnreadSnapshotStore snapshots,
    void Function(Map<String, dynamic>) remove,
  ) {
    final done = RemoteActivityDone.read(payload, workspace.client.serverId);
    if (done == null || !done.done) return false;
    final row = rows.where(done.covers).firstOrNull;
    final held = snapshots.current?.rows.where(done.covers).firstOrNull;
    final shown = row ?? held;
    if (shown == null) return false;
    _remoteDone.remember(done, shown, clock());
    snapshots.dropWhere(done.covers);
    if (row != null) remove(row);
    return true;
  }

  static _InboxUndoWant? _undoWant(
    Map<String, InboxWant> wants,
    RemoteActivityDone event,
  ) => switch (wants[event.id]) {
    final _InboxUndoWant want when !want.retired && want.key == event.key =>
      want,
    _ => null,
  };

  Map withoutRemotelyDone(
    Map value, {
    String? selectedChannelId,
    String filter = 'all',
  }) => _remoteDone.window(
    value,
    clock(),
    selectedChannelId: selectedChannelId,
    filter: filter,
  );

  List<Map<String, dynamic>> withoutRemotelyDoneRows(
    List<Map<String, dynamic>> rows,
  ) => _remoteDone.withoutCoveredRows(rows, clock());

  /// An exact read or Done echo confirms the matching row. ActivityUndo owns
  /// the single authoritative refresh after an object Undo settles.
  bool _applyOwnObjectWrite(ObjectActivityWrite write) {
    if (write.path == ObjectActivityPaths.undone) return true;
    final window = _window;
    final done = write.path == ObjectActivityPaths.done;
    final frontier = canonicalWireSeq(write.throughSeq);
    if (!hasAcceptedWindow ||
        _inFlight != null ||
        _background.pending ||
        window == null ||
        frontier == null ||
        !done && write.path != ObjectActivityPaths.read) {
      return false;
    }
    final items = (window['items'] as List).cast<Map<String, dynamic>>();
    bool matches(Map row) =>
        isActivityObjectRow(row) && activityObjectKey(row) == write.key;
    final row = items.where(matches).firstOrNull;
    if (row == null ||
        canonicalWireSeq(row['doneFrontierSeq']) != frontier ||
        _rows
            .where(matches)
            .any(
              (row) => canonicalWireSeq(row['doneFrontierSeq']) != frontier,
            )) {
      return false;
    }
    final counts = ActivityObjectCounts.fromWindow(window);
    if (counts.objectCount == 0 || counts.objectUnreadCount != _objectUnread) {
      return false;
    }
    List<Map<String, dynamic>> project(List<Map<String, dynamic>> rows) => [
      for (final row in rows)
        if (!matches(row))
          row
        else if (!done)
          {...row, 'unreadCount': 0, 'hasMention': false},
    ];
    final unread = _count(row['unreadCount']) > 0;
    final mentioned = row['hasMention'] == true;
    if (unread && counts.objectUnreadCount == 0 ||
        mentioned && counts.objectMentionUnreadCount == 0) {
      return false;
    }
    _rows = project(_rows);
    _objectUnread = counts.objectUnreadCount - (unread ? 1 : 0);
    _window = {
      ...window,
      'items': project(items),
      'objectCount': counts.objectCount - (done ? 1 : 0),
      'objectUnreadCount': _objectUnread,
      'objectMentionUnreadCount':
          counts.objectMentionUnreadCount - (mentioned ? 1 : 0),
    };
    _revision++;
    _windowSerial = ++_serials;
    notifyListeners();
    return true;
  }

  bool _quietByFullMovementRule(RaftEvent event) {
    final message = _eventMessage(event);
    if (message == null ||
        !quietLineLeavesActivityRow(
          message,
          workspace.client.user?.id,
          fullRule: true,
        )) {
      return false;
    }
    if (peopleActivityRows) return true;
    final context = message['conversationContext'];
    if (context is Map && context['channelType'] == 'task') return true;
    final payload = event.payload;
    final scope =
        message['channelId'] ??
        (payload is Map ? payload['threadChannelId'] : null);
    return scope is String &&
        _rows.any(
          (row) => activityScopeId(row) == scope && isTaskActivityRow(row),
        );
  }

  /// Whether the session already owns this event's default-window refresh.
  /// Filtered and paged views still reconcile their own request shapes.
  bool _refreshes(RaftEvent event) {
    if (_disposed || !_started || _scope == null || _denied) return false;
    final payload = event.payload;
    return switch (event.name) {
      'message:new' => payload is Map && _messageRelevant(payload),
      'thread:updated' =>
        payload is Map &&
            payload['threadChannelId'] is String &&
            (payload['latestReply'] is! Map ||
                _messageRelevant(payload['latestReply'] as Map)),
      'notification_prefs:updated' => true,
      ActivityChangedEvent.name => reconcilesPage(
        event,
        workspace.client.serverId,
      ),
      'dm:new' =>
        payload is Map && ((payload['channelId'] ?? payload['id']) is String),
      _ => false,
    };
  }

  static bool isFirstPage(String? view, int loadedRows) =>
      view == defaultInboxView && loadedRows <= _firstPageLimit;

  bool ownsPageRefresh(
    RaftEvent event, {
    required String? view,
    required int loadedRows,
  }) =>
      isFirstPage(view, loadedRows) &&
      (_refreshes(event) || event.name == 'sync:resume:response' && isFresh);

  void _handleEvent(RaftEvent event) {
    if (_scope == null || !_started) return;
    final payload = event.payload;
    if (event.name == 'session:ended' ||
        event.name == 'server:membership-removed' &&
            payload is Map &&
            payload['serverId'] == workspace.client.serverId ||
        event.name == 'connection:error' &&
            payload is Map &&
            payload['notServerMember'] == true) {
      deny(scope: _scope);
      return;
    }
    if (event.name == 'rooms:joined') {
      _boot?.cancel();
      _boot = null;
      _denied = false;
      unawaited(refresh());
      return;
    }
    _readThrough(event);
    if (event.name == 'task:updated' && payload is Map) {
      _requestTaskWaitingRows(payload);
    }
    if (!_refreshes(event)) return;
    final message = _eventMessage(event);
    final id =
        message?['channelId'] ??
        (event.name == 'dm:new' && payload is Map
            ? payload['channelId'] ?? payload['id']
            : null);
    if (id is String && _canReadOnlyRow(id)) {
      if (message != null &&
          !quietLineLeavesActivityRow(message, workspace.client.user?.id)) {
        // A reply can arrive as both message:new and thread:updated.
        final row = _rows.firstWhere((r) => activityScopeId(r) == id);
        final last = row['kind'] == 'thread'
            ? row['latestActivityMessageId']
            : row['lastMessageId'];
        if (message['id'] case final String mid
            when mid == last || _inPlace.counted.isCounted(id, mid)) {
          return;
        }
        _patchInPlace(event);
        _requestRowReread(id, message: message);
      }
      // A listed DM's message:new already handles its companion dm:new.
      if (message != null || event.name == 'dm:new') return;
    }
    if (id is String && _canInsertRow(id)) {
      final context = message?['conversationContext'];
      final thread =
          event.name == 'thread:updated' ||
          context is Map &&
              const {'thread', 'task'}.contains(context['channelType']);
      final joint =
          context is Map &&
          (context['channelType'] == 'joint' ||
              context['parentChannelType'] == 'joint');
      final validReply =
          event.name != 'thread:updated' ||
          payload is Map &&
              payload['threadChannelId'] == id &&
              (message?['serverId'] == null ||
                  message?['serverId'] == workspace.client.serverId);
      if (!joint && validReply) {
        _requestRowReread(id, message: message, insert: true, thread: thread);
        return;
      }
    }
    if (hasListeners) _expect(event.name, payload);
    _patchInPlace(event);
    _background.request();
  }

  void _resetBackground() {
    _background.cancel();
    _cancelRowRereads();
    _inPlace.reset();
    _remoteDone.clear();
    _supersededObjects.clear();
    _live.clear();
    for (final timer in _settling.values) {
      timer.cancel();
    }
    _settling.clear();
  }

  /// Remember what the window read after this event has to contain.
  void _expect(String name, Object? payload) {
    if (payload is! Map) return;
    final viewer = workspace.client.user?.id;
    switch (name) {
      case 'message:new':
        if (quietLineLeavesActivityRow(payload, viewer)) return;
        final channel = payload['channelId'], id = payload['id'];
        if (channel is String && channel.isNotEmpty) {
          _convergence.expect(
            channel,
            messageId: id is String ? id : null,
            seq: payload['seq'],
          );
        }
      case 'thread:updated':
        final thread = payload['threadChannelId'],
            reply = payload['latestReply'];
        if (thread is String && thread.isNotEmpty && reply is Map) {
          if (quietLineLeavesActivityRow(reply, viewer)) return;
          final id = reply['id'];
          _convergence.expect(
            thread,
            messageId: id is String ? id : null,
            seq: reply['seq'],
          );
        }
      case 'dm:new':
        final channel = payload['channelId'] ?? payload['id'];
        if (channel is String && channel.isNotEmpty) {
          _convergence.expect(channel);
        }
    }
  }

  /// The judgement of a live message ([LiveUnread]), made once per message and
  /// shared with the mounted page, which patches its own copy of the row.
  LiveUnread? liveUnreadOf(Map message) {
    final id = message['id'];
    if (id is! String) return null;
    final known = _live[id];
    if (known != null) return known;
    final judge = _liveUnread;
    if (judge == null || _denied || _scope == null) return null;
    if (_live.length >= 128) _live.remove(_live.keys.first);
    return _live[id] = judge(message);
  }

  static Map? _eventMessage(RaftEvent event) {
    final payload = event.payload;
    if (payload is! Map) return null;
    return switch (event.name) {
      'message:new' => payload,
      'thread:updated' when payload['latestReply'] is Map =>
        payload['latestReply'] as Map,
      _ => null,
    };
  }

  /// Web #244: a live message patches its listed row's unread at once, in the
  /// window the badge counts and in the page's first-window seed.
  void _patchInPlace(RaftEvent event) {
    final message = _eventMessage(event);
    final live = message == null ? null : liveUnreadOf(message);
    final scope = message?['channelId'];
    final server = workspace.client.serverId, user = workspace.client.user?.id;
    if (message == null || live == null || scope is! String) return;
    final read = server == null || user == null
        ? null
        : workspace.readState.state(server, user, scope);
    final cursor = read == null ? null : BigInt.from(read['maxReadSeq']);
    final now = clock();
    InPlaceApplied? patch(List<Map<String, dynamic>> rows) =>
        _inPlace.apply(rows, message, live, now: now, readSeq: cursor);
    final shown = patch(_rows);
    final window = _window, first = window?['items'];
    final seeded = window == null || first is! List
        ? null
        : patch([
            for (final row in first.whereType<Map>())
              Map<String, dynamic>.from(row),
          ]);
    if (shown == null && seeded == null) return;
    final delta = (shown ?? seeded)!.delta;
    if (shown != null) _rows = shown.rows;
    if (seeded != null && window != null) {
      _window = {
        ...window,
        'items': seeded.rows,
        if (window['activeUnreadCount'] case final num n)
          'activeUnreadCount': (n.toInt() + delta).clamp(0, 1 << 53),
      };
    }
    _total = _total == null ? null : (_total! + delta).clamp(0, 1 << 53);
    if (_window case final Map<String, dynamic> kept?) {
      _window = {...kept, 'totalUnreadCount': _total};
      _windowSerial = ++_serials;
    }
    if (!_inPlace.noteApplied(message)) _background.request();
    notifyListeners();
  }

  /// A persisted read answered (Web registerPersistedChannelReadListener): the
  /// stale snapshot closes with a re-read, unless the row of a settled list
  /// already shows the read and `inbox_read_inplace_v1` is on.
  void _persistedRead(RequestOptions request) {
    final scope = _readPathPattern.firstMatch(request.path)?.group(1);
    if (scope == null || scope == 'inbox' || !hasListeners) {
      _background.request();
      return;
    }
    final authority = _scope, epoch = _authorityEpoch;
    // The caller applies the receipt to the read state after this answer
    // returns; judge the row once it has.
    _settling[scope]?.cancel();
    // ignore: raft_lints/avoid_unreviewed_idle_work -- one-shot, cancelled with the store; waits for the receipt's own microtasks.
    _settling[scope] = Timer(Duration.zero, () {
      _settling.remove(scope);
      if (_disposed || authority != _scope || epoch != _authorityEpoch) return;
      if (_projectReadStateRows()) notifyListeners();
      if (_canReadOnlyRow(scope)) {
        final row = _rows.firstWhere((row) => activityScopeId(row) == scope);
        if (_count(row['unreadCount']) > 0 || row['hasMention'] == true) {
          _requestRowReread(scope);
        }
        return;
      }
      final skip = readPersistedSkipsReread(
        _rows,
        scope,
        listSettled: hasAcceptedWindow && _inFlight == null,
        flagOn: _readInplaceOn,
      );
      if (!skip) _background.request();
    });
  }

  /// `inbox_read_inplace_v1` for this server, as the rollout flags last
  /// evaluated it (default off).
  bool get _readInplaceOn => _rolloutOn(inboxReadInplaceFlagKey);

  bool get peopleActivityRows => _rolloutOn(peopleActivityRowsFlagKey);

  bool _rolloutOn(String key) {
    final client = workspace.client, server = workspace.server;
    final user = client.user?.id;
    if (server == null || user == null) return false;
    return FeatureFlagMemory.read([
          client.origin,
          user,
          server.id,
          server.string('role'),
        ], key) ??
        false;
  }

  bool get _canRereadRows =>
      hasAcceptedWindow &&
      hasListeners &&
      _inFlight == null &&
      !_background.pending &&
      !_background.owed;

  bool _canInsertRow(String id) {
    final window = _window;
    if (!_canRereadRows ||
        !_rowIdPattern.hasMatch(id) ||
        window == null ||
        _holdsUnread(id) ||
        _rows.any((row) => activityScopeId(row) == id) ||
        !rowDeepEquals(window['items'], _rows)) {
      return false;
    }
    if (window['hasMore'] == true) return window['groups'] is List;
    final objects = _rows.where(isActivityObjectRow).length;
    return window['totalCount'] == _rows.length - objects &&
        ActivityObjectCounts.fromWindow(window).objectCount == objects;
  }

  // Web inboxRowInsert: a facet with unseen rows might already include this
  // one in its totals. Its unread contribution isn't known on this page.
  bool _fitsWindow(Map row) {
    final time = _rowTime(row);
    if (time == null) return false;
    if (_window!['hasMore'] != true) return true;
    if (!_rows.any((r) => _rowTime(r)?.isBefore(time) == true)) return false;
    Object? group(Map r) =>
        r[r['kind'] == 'thread' ? 'parentChannelId' : 'channelId'];
    final id = group(row);
    final groups = _window!['groups'] as List;
    final facet = groups
        .whereType<Map>()
        .where((g) => g['channelId'] == id)
        .firstOrNull;
    return facet == null ||
        _validCount(facet['count']) ==
            _rows.where((r) => group(r) == id).length;
  }

  bool _canReadOnlyRow(Object? id) {
    if (id is! String || !_rowIdPattern.hasMatch(id) || !_canRereadRows) {
      return false;
    }
    final items = _window?['items'];
    if (items is! List || !_rows.any((row) => activityScopeId(row) == id)) {
      return false;
    }
    final row = items
        .whereType<Map>()
        .where((r) => activityScopeId(r) == id)
        .firstOrNull;
    if (row == null) return false;
    return _ordinaryRowType(row);
  }

  static bool _ordinaryRowType(Map row) =>
      const {'channel', 'private', 'dm'}.contains(
        row[row['kind'] == 'thread' ? 'parentChannelType' : 'channelType'],
      );

  void _requestTaskWaitingRows(Map payload) {
    final serverId = payload['serverId'];
    if (serverId is String && serverId != workspace.client.serverId) return;
    final viewer = workspace.client.user?.id;
    final enabled = hasAcceptedWindow && _rolloutOn(taskWaitingFlagKey);
    for (final raw in activityTaskEvents(payload)) {
      final task = Map<String, dynamic>.from(raw);
      final taskId = task['id'];
      if (taskId is! String) continue;
      // The task as the client held it before this frame (Web taskStore
      // findKnownTaskById), whether or not the row is asked for this time.
      final previous = _lastTasks[taskId];
      _lastTasks[taskId] = task;
      if (!enabled || !taskWaitsOnViewer(task, viewer)) continue;
      final row = _rows
          .where(
            (row) =>
                row['kind'] == 'thread' &&
                row['conversationKind'] == 'task' &&
                row['taskId'] == taskId,
          )
          .firstOrNull;
      if (row == null) continue;
      final id = activityScopeId(row);
      if (id == null) continue;
      final waiting = TaskWaitingOnYou.fromRow(row);
      // Web inboxTaskWaiting askTaskWaitingRow: a row without `waiting`, or
      // the task came to the reader since (it waited on someone else, or was
      // claimed again), is read again.
      final newHold =
          waiting == null ||
          (previous != null &&
              (!taskWaitsOnViewer(previous, viewer) ||
                  previous['claimedAt'] != task['claimedAt']));
      if (!newHold) continue;
      if (_canReadOnlyRow(id)) {
        _requestRowReread(id);
      } else {
        _background.request();
      }
    }
  }

  /// Web's row read waits for the server read model, batching scopes asked
  /// for during the delay. The window stays live until the answer arrives.
  void _requestRowReread(
    String id, {
    Map? message,
    bool insert = false,
    bool thread = false,
  }) {
    final seq = InboxConvergence.seqOf(message?['seq']);
    final waitingSeq = _rowRereads[id]?.seq;
    if (waitingSeq == null || seq != null && seq > waitingSeq) {
      final mid = message?['id'];
      final want = insert
          ? _InboxInsertWant(channelId: id)
          : InboxWant(channelId: id);
      want.seq = seq;
      if (mid is String) want.messageId = mid;
      // Thread following decides membership. Only channels and DMs retry an
      // omitted row while the server projection catches up.
      if (thread) want.attempts = 2;
      _rowRereads[id] = want;
    }
    if (_rowRereads.length > 50) {
      _cancelRowRereads();
      _background.request();
    } else {
      _scheduleRowReread();
    }
  }

  void _scheduleRowReread() {
    if (_rowRereadTimer != null ||
        _activeRowRereads.isNotEmpty ||
        _rowRereads.isEmpty) {
      return;
    }
    _rowRereadTimer = Timer(_rowRereadDelay, () {
      _rowRereadTimer = null;
      unawaited(_readRows());
    });
  }

  void _cancelRowRereads() {
    _rowRereadTimer?.cancel();
    _rowRereadTimer = null;
    _rowRereads.clear();
    _activeRowRereads = const {};
    _rowRereadEpoch++;
  }

  bool get _hasRowRereads =>
      _rowRereads.isNotEmpty || _activeRowRereads.isNotEmpty;

  Future<void> _readRows() async {
    final wants = Map.of(_rowRereads);
    _rowRereads.clear();
    if (wants.isEmpty) return;
    if (!hasListeners) {
      _background.suspend(owesRead: true);
      return;
    }
    if (_background.deferWhileHidden()) return;
    if (!wants.values.every(
      (want) =>
          _canReadOnlyRow(want.channelId) ||
          want is _InboxInsertWant && _canInsertRow(want.channelId),
    )) {
      _rereadWindowFor(wants.values);
      return;
    }
    final authority = _scope, epoch = _rowRereadEpoch;
    final revision = _revision, request = _request;
    final readGeneration = workspace.readState.generation;
    bool accepts() =>
        !_disposed && authority == scope && epoch == _rowRereadEpoch;
    _activeRowRereads = wants;
    try {
      final value = await RaftClient.runRevalidating(
        () => workspace.client.request(
          'GET',
          '/channels/inbox',
          query: {'ids': wants.keys.join(',')},
          headers: {'X-Raft-Fetch-Reason': 'position_reread'},
        ),
      );
      if (!accepts()) return;
      if (revision != _revision ||
          request != _request ||
          readGeneration != workspace.readState.generation ||
          !_acceptTargetedRows(value, wants)) {
        _rereadWindowFor(wants.values);
      }
    } catch (_) {
      if (accepts()) _rereadWindowFor(wants.values);
    } finally {
      if (accepts()) {
        _activeRowRereads = const {};
        _scheduleRowReread();
      }
    }
  }

  void _rereadWindowFor(Iterable<InboxWant> wants) {
    var needed = false;
    for (final want in wants) {
      if (want is _InboxInsertWant && want.retired ||
          _remoteDone.holdsReread(want.channelId, want.seq, clock())) {
        continue;
      }
      needed = true;
      if (want is _InboxUndoWant) continue;
      _convergence.expect(
        want.channelId,
        seq: want.seq?.toString(),
        messageId: want.messageId,
      );
    }
    if (needed) _background.request();
  }

  /// A row answer never supplies page metadata. Update only the matching
  /// frontiers or insert an unlisted row into a settled All window.
  bool _acceptTargetedRows(Object? value, Map<String, InboxWant> wants) {
    final window = _window;
    if (window == null || value is! Map || value['items'] is! List) {
      return false;
    }
    final items = (window['items'] as List).whereType<Map<String, dynamic>>();
    final originals = {
      for (final row in _rows)
        if (wants.containsKey(activityScopeId(row))) activityScopeId(row)!: row,
    };
    final served = <String, Map<String, dynamic>>{};
    for (final raw in (value['items'] as List).whereType<Map>()) {
      final row = normalizeTaskConversationRow(Map<String, dynamic>.from(raw));
      final id = activityScopeId(row);
      final want = wants[id];
      if (id == null || want == null) continue;
      if (want is _InboxInsertWant && want.retired ||
          _remoteDone.covers(row, clock())) {
        continue;
      }
      final prior = originals[id];
      // The read-state ledger can already be ahead of the visible preview.
      final frontier = canonicalUint64(row['latestActivitySeq']);
      final current = canonicalUint64(prior?['latestActivitySeq']);
      final asked = want.seq;
      if (asked != null && frontier != null && frontier < asked) {
        // A lagging insert follows the same bounded retry as an omitted one.
        if (prior == null && want is _InboxInsertWant) continue;
        return false;
      }
      if (served.containsKey(id) ||
          _validCount(row['unreadCount']) == null ||
          frontier == null ||
          current != null && frontier < current ||
          !want.satisfiedBy([row]) ||
          !_ordinaryRowType(row) ||
          (prior == null
              ? want is! _InboxInsertWant ||
                    !_canInsertRow(id) ||
                    want is _InboxUndoWant &&
                        RemoteActivityDone.keyOf(row) != want.key ||
                    !_fitsWindow(row) ||
                    !_canHoldOmitted(row, unread: false)
              : activityItemKey(row) != activityItemKey(prior))) {
        return false;
      }
      served[id] = row;
    }
    final missing = wants.values.where(
      (want) => !served.containsKey(want.channelId),
    );
    if (missing.any((want) => want is! _InboxInsertWant)) return false;
    for (final want in missing.whereType<_InboxInsertWant>()) {
      if (!want.retired &&
          !_remoteDone.holdsReread(want.channelId, want.seq, clock()) &&
          want.attempts < 2 &&
          !_rowRereads.containsKey(want.channelId)) {
        want.attempts++;
        _rowRereads[want.channelId] = want;
      }
    }
    if (served.isEmpty) return true;
    final updates = <String, Map<String, dynamic>>{};
    final restored = <Map<String, dynamic>>[];
    var delta = 0;
    for (final MapEntry(key: id, value: row) in served.entries) {
      final prior = originals[id];
      final projected = _projectWindowRow(row, retained: prior);
      updates[id] = projected;
      if (prior == null) {
        restored.add(projected);
      } else {
        delta +=
            _count(projected['unreadCount']) - _count(prior['unreadCount']);
      }
    }
    _inPlace.counted.noteServed(served.values, reset: false);
    _served = [for (final row in _served) served[activityScopeId(row)] ?? row];
    List<Map<String, dynamic>> replace(Iterable<Map<String, dynamic>> source) {
      final next = <Map<String, dynamic>>[];
      final moved = <Map<String, dynamic>>[];
      for (final row in source) {
        final update = updates[activityScopeId(row)];
        if (update != null &&
            _rowTime(update) != null &&
            _rowTime(row) != _rowTime(update)) {
          moved.add(update);
        } else {
          next.add(update ?? row);
        }
      }
      for (final row in moved) {
        _insertRestoredRow(next, row);
      }
      return next;
    }

    _rows = replace(_rows);
    final added = restored.fold<int>(
      0,
      (sum, row) => sum + _count(row['unreadCount']),
    );
    _total = (_total! + delta + added).clamp(0, 1 << 53);
    _window = {
      ...window,
      'items': replace(items),
      'totalUnreadCount': _total,
      if (window['activeUnreadCount'] case final num n)
        'activeUnreadCount': (n.toInt() + delta).clamp(0, 1 << 53),
    };
    for (final row in restored) {
      _insertRestoredRow(_rows, row);
      _insertRestoredRow(_served, served[activityScopeId(row)]!);
      _window = ActivityDoneState.withRestoredRowCounts(_window!, row);
    }
    if (restored.isNotEmpty) _window!['items'] = _rows.toList();
    _windowSerial = ++_serials;
    _convergence.observe(served.values);
    notifyListeners();
    return true;
  }

  static void _insertRestoredRow(
    List<Map<String, dynamic>> rows,
    Map<String, dynamic> restored,
  ) {
    final at = _rowTime(restored)!;
    final index = rows.indexWhere((row) {
      final time = _rowTime(row);
      return row['kind'] == 'mention_action' ||
          time == null ||
          time.isBefore(at);
    });
    rows.insert(index < 0 ? rows.length : index, restored);
  }

  /// Web applyReadStateUpdate / clearActivityRowReadThrough: an accepted
  /// `read_state:updated` this client cannot project, covering the row's latest
  /// message, zeroes the Activity row. Never consumes the event.
  void _readThrough(RaftEvent event) {
    final payload = event.payload;
    final server = workspace.client.serverId, user = workspace.client.user?.id;
    if (_scope == null ||
        payload is! Map ||
        server == null ||
        user == null ||
        event.name != 'read_state:updated' &&
            event.name != 'read_state:updated_bulk') {
      return;
    }
    final updates = <String, ({BigInt read, Map update})>{};
    for (final update
        in event.name.endsWith('_bulk')
            ? (payload['scopes'] as List? ?? const [])
            : [payload]) {
      final scope = update is Map ? update['scopeId'] : null;
      final read = update is Map
          ? canonicalWireSeq(update['maxReadSeq'])
          : null;
      final accepted = scope is String
          ? workspace.readState.state(server, user, scope)
          : null;
      // Accepted: the ledger holds this very frame (consumeReadStateUpdate).
      if (accepted != null &&
          read != null &&
          accepted['readStateVersion'] == (update as Map)['readStateVersion']) {
        updates[scope as String] = (read: read, update: update);
      }
    }
    if (updates.isEmpty) return;
    var delta = 0;
    List<Map<String, dynamic>>? clear(List<Map<String, dynamic>> rows) {
      var changed = false;
      final next = [
        for (final row in rows)
          () {
            final fact = updates[activityScopeId(row)];
            final cleared = fact == null
                ? null
                : clearedByReadThrough(
                    row,
                    maxReadSeq: fact.read,
                    markedUnread: fact.update['markedUnread'] == true,
                    unreadCount: fact.update['unreadCount'] is int
                        ? fact.update['unreadCount'] as int
                        : null,
                  );
            if (cleared == null) return row;
            changed = true;
            delta +=
                _count(cleared['unreadCount']) - _count(row['unreadCount']);
            return cleared;
          }(),
      ];
      return changed ? next : null;
    }

    final rows = clear(_rows);
    final shownDelta = delta;
    delta = 0;
    final window = _window;
    final items = window?['items'];
    final seeded = items is List
        ? clear([
            for (final row in items.whereType<Map>())
              Map<String, dynamic>.from(row),
          ])
        : null;
    if (rows == null && seeded == null) return;
    if (rows != null) _rows = rows;
    final total = _total;
    if (total != null) {
      _total = (total + (rows == null ? delta : shownDelta)).clamp(0, 1 << 53);
    }
    if (window != null && seeded != null) {
      _window = {...window, 'items': seeded, 'totalUnreadCount': _total};
      _windowSerial = ++_serials;
    }
    notifyListeners();
  }

  // The surfaces that show Activity data (Activity page, rail and sidebar
  // entry, tab badge, notification owners) listen to this store. Timers are
  // armed only while one does; the last one leaving drops them and owes the
  // read, which the next listener (or refresh) pays.
  bool _watched = false;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _watchChanged();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!_disposed) _watchChanged();
  }

  void _watchChanged() {
    if (_watched == hasListeners) return;
    _watched = hasListeners;
    if (_watched) {
      if (_started &&
          _scope != null &&
          !_denied &&
          !_background.hidden() &&
          _background.takeOwed()) {
        unawaited(refresh());
      }
      return;
    }
    _background.suspend(owesRead: _hasRowRereads);
    if (_hasRowRereads) _cancelRowRereads();
    _convergence.reset();
    for (final timer in _settling.values) {
      timer.cancel();
    }
    _settling.clear();
  }

  /// Read the inbox until it lists [messageId] of [channelId] (an OS
  /// notification waits for this, so that opening the app from it finds the
  /// conversation already current). Completes true as soon as an accepted
  /// window shows it, false after [timeout] or when this store cannot read.
  Future<bool> reach({
    required String channelId,
    required String messageId,
    Object? seq,
    required Duration timeout,
  }) {
    if (_disposed || !_started || _scope == null || _denied) {
      return Future.value(false);
    }
    final want = _convergence.expect(channelId, messageId: messageId, seq: seq);
    // A conversation the window keeps not listing is not waited for.
    if (want == null) return Future.value(false);
    if (hasAcceptedWindow && want.satisfiedBy(_served)) {
      _convergence.observe(_served);
      return Future.value(true);
    }
    // The trailing read of the announcing event reads soon enough by itself.
    if (!_background.pending && _inFlight == null) unawaited(refresh());
    return _convergence.whenReached(want, timeout);
  }

  /// How long a resume handshake's reply can reuse the accepted page.
  static const freshness = Duration(seconds: 5);

  /// Whether this store is reading the inbox, or accepted a window of its own
  /// within [freshness].
  bool get isFresh => _inFlight != null || _acceptedRecently;

  bool get _acceptedRecently {
    final at = _acceptedAt;
    return at != null && clock().difference(at) < freshness;
  }

  /// A resume reply [ownsPageRefresh] left to the read running now completes
  /// here with whether that read (or its trailing one) accepted a window. On
  /// false the page reloads itself after all. Null when no such read waits.
  Future<bool>? pendingResumeRead(RaftEvent event) {
    final pending = _inFlight;
    if (event.name != 'sync:resume:response' ||
        pending == null ||
        _acceptedRecently) {
      return null;
    }
    final accepted = _acceptedFirstPages;
    return pending.then((_) => _acceptedFirstPages != accepted);
  }

  /// A wake or long absence requests a reset alongside the socket handshake.
  /// A shorter absence still pays a realtime read owed while hidden.
  Future<void> refreshOnResume({bool reread = true}) {
    if (_disposed || !_started || _scope == null || _denied) {
      return Future.value();
    }
    // A realtime read owed while hidden is paid now, fresh window or not.
    final owed = _background.takeOwed();
    if (_inFlight != null) return _inFlight!;
    if (!owed && (!reread || _background.recentlyReset)) {
      return Future.value();
    }
    return refresh();
  }

  bool _messageRelevant(Map message) {
    final id = message['channelId'];
    if (id is! String || id.isEmpty) return false;
    final mentions = message['mentions'];
    if (mentions is List &&
        mentions.whereType<Map>().any(
          (m) =>
              (m['type'] ?? m['targetType']) == 'user' &&
              (m['id'] ?? m['targetId']) == workspace.client.user?.id,
        )) {
      return true;
    }
    final context = message['conversationContext'];
    // Web isMessageInMutedActivityRange: a thread, and a task conversation
    // (task v2), follow the thread rule: following decides, not the mute.
    if (context is Map &&
        (context['channelType'] == 'thread' ||
            context['channelType'] == 'task')) {
      return true;
    }
    final candidates = [...workspace.channels, ...workspace.dms];
    final channel = candidates.where((c) => c.id == id).firstOrNull;
    if (channel?.json['activityMuted'] != true) return true;
    final from = num.tryParse('${channel?.json['muteFromSeq']}');
    final seq = num.tryParse('${message['seq']}');
    return from != null && from.isFinite && seq != null && seq < from;
  }

  /// A covered page that omits an already shown live row can still predate
  /// its socket event. Keep the accepted page boundary during convergence.
  /// Any other missing row leaves the response authoritative.
  bool shouldHoldOmittedLiveRows({
    required List<Map<String, dynamic>> served,
    required Iterable<Map<String, dynamic>> shown,
    required bool hasMore,
    required bool Function(Map<String, dynamic>) patchedHere,
    bool unread = false,
  }) {
    if (!hasAcceptedWindow ||
        !(_convergence.hasPending || _hasRowRereads) ||
        !raftCanReadAdmittedConversation(workspace.server?.string('role'))) {
      return false;
    }
    final servedKeys = served.map(activityItemKey).toSet();
    final boundary = hasMore && served.isNotEmpty
        ? _rowTime(served.last)
        : null;
    if (hasMore && boundary == null) return false;
    final waiting = {
      for (final want in _convergence.pending) want.channelId: want.seq,
    };
    var omitted = false;
    for (final row in shown) {
      if (servedKeys.contains(activityItemKey(row))) continue;
      final scope = activityScopeId(row);
      final seq = activityFrontier(row);
      final time = _rowTime(row);
      if (seq == null ||
          (seq != waiting[scope] &&
              seq != _rowRereads[scope]?.seq &&
              seq != _activeRowRereads[scope]?.seq) ||
          boundary != null && (time == null || time.isBefore(boundary)) ||
          !patchedHere(row) ||
          !_canHoldOmitted(row, unread: unread)) {
        return false;
      }
      omitted = true;
    }
    return omitted;
  }

  static DateTime? _rowTime(Map row) {
    final timestamp = row['lastActivityAt'] ?? row['lastMessageAt'];
    return timestamp is String ? DateTime.tryParse(timestamp) : null;
  }

  /// A retained Unread copy still belongs to the accepted conversation scope.
  bool canReviveUnreadRow(Map<String, dynamic> row) =>
      hasAcceptedWindow &&
      raftCanReadAdmittedConversation(workspace.server?.string('role')) &&
      _canHoldOmitted(row, unread: false);

  bool _canHoldOmitted(Map<String, dynamic> row, {required bool unread}) {
    final thread = row['kind'] == 'thread';
    // A followed thread uses its own attention, including under a muted parent.
    // The Unread endpoint omits isFollowing on its followed topic and task rows.
    if (thread && row['isFollowing'] == false) return false;
    final id = thread ? row['parentChannelId'] : activityScopeId(row);
    if (id is! String || id.isEmpty) return false;
    final channel = [
      ...workspace.channels,
      ...workspace.dms,
    ].where((channel) => channel.id == id).firstOrNull;
    if (channel == null) {
      // The inbox can mount before the channel directory. Only an explicitly
      // public row already admitted by this inbox can fill that gap.
      final type = row[thread ? 'parentChannelType' : 'channelType'];
      if (type != 'channel') return false;
    } else if (!channel.joined ||
        channel.archived ||
        channel.json['deletedAt'] != null ||
        (!thread && channel.flag('activityMuted'))) {
      return false;
    }
    final capabilities = channel?.json['channelCapabilities'];
    return !(capabilities is Map && capabilities['viewChannel'] == false) &&
        (!unread ||
            _count(
                  _projectWindowRow(
                    row,
                    admitInboxFrontier: false,
                  )['unreadCount'],
                ) >
                0);
  }

  /// Accept the actual Activity DTO, including its server-wide total when the
  /// page is filtered. This also supersedes an older background count response.
  ///
  /// A [local] window is the page's own rows after a read, Done or follow made
  /// here (Web markRead and friends change the store's rows in place). It is
  /// shown, but it is no server answer: it releases no hold of a row a live
  /// message moved, and covers no served seq and no expected message, so a
  /// later answer that predates those messages still leaves their rows where
  /// they are (task #396).
  void acceptWindow(
    Map window, {
    required String? scope,
    int? authorityEpoch,
    bool firstPage = false,
    bool local = false,
    int? readTicket,
  }) {
    _bind();
    final ticket = local
        ? null
        : readTicket ??
              (window is ActivityPageAnswer ? window.readTicket : null);
    if (_disposed ||
        _denied ||
        scope == null ||
        scope != _scope ||
        authorityEpoch != null && authorityEpoch != _authorityEpoch ||
        ticket != null && ticket < _acceptedTicket) {
      return;
    }
    if (window['items'] is! List) return;
    final delivered = window is ActivityPageAnswer ? window.delivered : null;
    window = withoutRemotelyDone(window);
    final rawRows = window['items'] as List;
    final served = rawRows
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .map(normalizeTaskConversationRow)
        .toList();
    final shown = _window?['items'];
    final now = clock();
    if (firstPage &&
        shown is List &&
        shouldHoldOmittedLiveRows(
          served: served,
          shown: shown.whereType<Map<String, dynamic>>(),
          hasMore: window['hasMore'] == true,
          patchedHere: (row) => _inPlace.holdsFrontier(row, now),
        )) {
      _convergence.observe(served);
      return;
    }
    // A served row still behind a row patched in place keeps its unread.
    if (!local) {
      _inPlace.counted.noteServed(delivered ?? served, reset: firstPage);
    }
    final kept = _inPlace.keepAhead(
      served,
      _rows,
      now: now,
      localWindow: local,
    );
    final rows = kept.rows;
    final supplied = window['totalUnreadCount'];
    final served0 = supplied == null
        ? rows
              .where((row) => !isActivityObjectRow(row))
              .fold<int>(0, (sum, row) => sum + _count(row['unreadCount']))
        : _validCount(supplied);
    final count = served0 == null || supplied == null
        ? served0
        : served0 + kept.delta;
    if (count == null) return;
    _revision++;
    if (ticket != null) _acceptedTicket = ticket;
    final retained = _rows;
    _rows = rows;
    if (!local) _served = served;
    _total = count;
    _objectUnread = ActivityObjectCounts.fromWindow(window).objectUnreadCount;
    _projectReadStateRows(retainedRows: retained, admitInboxFrontier: !local);
    if (firstPage) {
      _window = RaftApiGateway.copyDecoded({
        ...window,
        'items': _rows.take(_firstPageLimit).toList(),
        'totalUnreadCount': _total,
        'hasMore': rows.length > _firstPageLimit || window['hasMore'] == true,
      }) as Map<String, dynamic>;
      _windowSerial = ++_serials;
      _acceptedAt = clock();
      _acceptedFirstPages++;
    }
    if (!local) _convergence.observe(served);
    notifyListeners();
  }

  static int? _validCount(dynamic value) =>
      value is num && value.isFinite && value >= 0 && value == value.truncate()
      ? value.toInt()
      : null;
  static int _count(dynamic value) => _validCount(value) ?? 0;

  // A present authority frontier, not a thread's display/parent sequence, can
  // prove a row fully read. A complete unread ACK supplies its exact count.
  // Every consumer, including the retained first page, sees that projection.
  bool _projectReadStateRows({
    List<Map<String, dynamic>>? retainedRows,
    bool admitInboxFrontier = false,
  }) {
    if (!hasAcceptedWindow) return false;
    final window = _window;
    final seed = (window?['items'] as List?)?.whereType<Map<String, dynamic>>();
    final retained = activityRowsByReadVersion([
      ...?seed,
      ...retainedRows ?? _rows,
    ]);
    var delta = 0, changed = false;
    final next = <Map<String, dynamic>>[];
    for (final row in _rows) {
      final projected = _projectWindowRow(
        row,
        retained: retained[activityScopeId(row)],
        admitInboxFrontier: admitInboxFrontier,
      );
      next.add(projected);
      if (identical(projected, row)) continue;
      changed = true;
      delta += _count(projected['unreadCount']) - _count(row['unreadCount']);
    }
    if (changed) {
      _rows = next;
      _total = (_total! + delta).clamp(0, 1 << 53);
    }
    if (window == null || seed == null) return changed;
    // A local read can already be reflected in _rows while the retained first
    // page still has the old count. A filtered page can update unread fields
    // without replacing the retained first page or its pagination metadata.
    final locallyRead = !admitInboxFrontier && retainedRows != null
        ? _locallyReadRows(retainedRows)
        : const <String, Map<String, dynamic>>{};
    var seedChanged = false;
    final seedRows = <Map<String, dynamic>>[];
    for (final row in seed) {
      final local = _projectLocalSeedRead(
        row,
        locallyRead[activityItemKey(row)],
      );
      final projected = _projectWindowRow(
        local,
        retained: retained[activityScopeId(row)],
        admitInboxFrontier: false,
      );
      seedChanged = seedChanged || !identical(projected, row);
      seedRows.add(projected);
    }
    if (changed || seedChanged) {
      _window = {...window, 'items': seedRows, 'totalUnreadCount': _total};
      _windowSerial = ++_serials;
    }
    return changed || seedChanged;
  }

  Map<String, Map<String, dynamic>> _locallyReadRows(
    List<Map<String, dynamic>> before,
  ) {
    final previous = {
      for (final row in before)
        if (_count(row['unreadCount']) > 0 || row['hasMention'] == true)
          ?activityItemKey(row): row,
    };
    final read = <String, Map<String, dynamic>>{};
    for (final row in _rows) {
      final key = activityItemKey(row);
      final prior = previous[key];
      if (key != null &&
          prior != null &&
          activityScopeId(row) != null &&
          row['unreadCount'] == 0 &&
          row['hasMention'] != true &&
          activityFrontier(row) == activityFrontier(prior) &&
          rowDeepEquals(row['readState'], prior['readState'])) {
        read[key] = row;
      }
    }
    return read;
  }

  Map<String, dynamic> _projectLocalSeedRead(
    Map<String, dynamic> row,
    Map<String, dynamic>? local,
  ) {
    if (local == null) return row;
    final localSeq = activityFrontier(local), seedSeq = activityFrontier(row);
    if (localSeq == null || seedSeq == null || seedSeq > localSeq) return row;
    int? version(Map candidate) => switch (candidate['readState']) {
      {'readStateVersion': final int version} => version,
      _ => null,
    };
    final seedVersion = version(row), localVersion = version(local);
    if (seedVersion != null &&
        (localVersion == null || seedVersion > localVersion)) {
      return row;
    }
    return clearActivityUnreadFields(row) ?? row;
  }

  Map<String, dynamic> _projectWindowRow(
    Map<String, dynamic> row, {
    Map<String, dynamic>? retained,
    bool admitInboxFrontier = true,
  }) {
    if (row['kind'] == 'mention_action') return row;
    final projected = _projectReadState(
      row,
      retained: retained,
      admitInboxFrontier: admitInboxFrontier,
    );
    final id = row['kind'] == 'thread'
        ? row['threadChannelId']
        : row['channelId'];
    final frontier = projected['readState'];
    if (id is! String || frontier is! Map || frontier['kind'] != 'present') {
      return projected;
    }
    final activity = frontier['latestActivity'];
    final latest = activity is Map ? canonicalUint64(activity['seq']) : null;
    final read = workspace.readState.state(
      workspace.client.serverId!,
      workspace.client.user!.id,
      id,
    );
    if (read != null &&
        activityUnreadCountOwnsCursor(
          projected,
          BigInt.from(read['maxReadSeq']),
          read['readStateVersion'] as int?,
        )) {
      return projected;
    }
    // A live reply patched in place advances the display seq past the
    // frontier: a read covering only the frontier leaves it unread.
    final display = canonicalUint64(projected['latestActivitySeq']);
    if (latest != null &&
        read != null &&
        BigInt.from(read['maxReadSeq']) >= latest &&
        (display == null || BigInt.from(read['maxReadSeq']) >= display)) {
      return clearActivityUnreadFields(projected) ?? projected;
    }
    return projected;
  }

  void deny({required String? scope, int? authorityEpoch}) {
    if (_disposed ||
        scope == null ||
        scope != _scope ||
        scope != this.scope ||
        authorityEpoch != null && authorityEpoch != _authorityEpoch) {
      return;
    }
    _revision++;
    _request++;
    _authorityEpoch++;
    _denied = true;
    _total = null;
    _rows = [];
    _lastTasks.clear();
    _served = [];
    _window = null;
    _acceptedTicket = 0;
    _acceptedAt = null;
    _convergence.reset();
    _boot?.cancel();
    _resetBackground();
    _inFlight = null;
    _finishTrailing();
    notifyListeners();
  }

  /// Coalesce one trailing background reset, rather than invalidate the ready
  /// response of a request already in flight (Source inboxStore906–944).
  Future<void> refresh() {
    if (_disposed) return Future.value();
    // An explicit read is also an activation. It covers the boot fallback.
    _started = true;
    _bind();
    _boot?.cancel();
    _boot = null;
    if (_scope == null || _denied) return Future.value();
    _everBound = true;
    if (_inFlight != null) {
      _trailingCompletion ??= Completer<void>();
      return _trailing ??= _trailingCompletion!.future;
    }
    final authority = _scope!;
    final revision = _revision;
    final request = ++_request;
    _background.noteResetStarted();
    final pending = _load(authority, revision, request, beginRead());
    _inFlight = pending;
    return pending;
  }

  Future<void> _load(
    String authority,
    int revision,
    int request,
    int ticket,
  ) async {
    final readGeneration = workspace.readState.generation;
    try {
      final value = await RaftClient.runRevalidating(
        () => workspace.sharedQuery(
          '/channels/inbox',
          query: {
            'filter': 'all',
            'sort': 'desc',
            'limit': _firstPageLimit,
            'offset': 0,
          },
        ),
      );
      if (_disposed ||
          authority != scope ||
          request != _request ||
          _denied ||
          value is! Map) {
        return;
      }
      if (revision != _revision ||
          readGeneration != workspace.readState.generation) {
        // Read state or the accepted window moved while this answer was out:
        // its rows may predate that, so it is not taken. What else it carried
        // (another device's new rows, #418) is still owed: read again, on the
        // realtime throttle, unless a later request's answer was accepted.
        if (ticket > _acceptedTicket) _background.request();
        return;
      }
      acceptWindow(
        value,
        scope: authority,
        firstPage: true,
        readTicket: ticket,
      );
    } catch (error) {
      if (!_disposed &&
          authority == scope &&
          request == _request &&
          revision == _revision &&
          error is RaftApiException &&
          [401, 403].contains(error.status)) {
        deny(scope: authority);
      }
      // Source transient errors retain the last accepted server window/count.
    } finally {
      if (!_disposed && request == _request) {
        _inFlight = null;
        final completion = _trailingCompletion;
        _trailing = null;
        _trailingCompletion = null;
        if (completion != null) {
          await refresh();
          if (!completion.isCompleted) completion.complete();
        }
      }
    }
  }

  void _finishTrailing() {
    final completion = _trailingCompletion;
    _trailingCompletion = null;
    _trailing = null;
    if (completion != null && !completion.isCompleted) completion.complete();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _rows = [];
    _lastTasks.clear();
    _served = [];
    _window = null;
    _total = null;
    _acceptedAt = null;
    _convergence.dispose();
    _boot?.cancel();
    _resetBackground();
    _finishTrailing();
    _subscription.cancel();
    _pageEvents.close();
    workspace.removeListener(_workspaceChanged);
    workspace.client.http.interceptors.remove(_readObserver);
    super.dispose();
  }
}

class _InboxInsertWant extends InboxWant {
  _InboxInsertWant({required super.channelId});

  bool retired = false;
}

class _InboxUndoWant extends _InboxInsertWant {
  _InboxUndoWant(RemoteActivityDone event, this.releasedThrough)
    : key = event.key,
      super(channelId: event.id);

  final String key;
  final BigInt? releasedThrough;
}
