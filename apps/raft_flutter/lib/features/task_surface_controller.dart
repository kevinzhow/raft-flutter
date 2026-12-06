import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/panel_caches.dart';
import '../data/task_conversation_thread.dart';
import '../data/task_discussion_read.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_message_ingress.dart';
import 'task_status_request.dart';
import 'task_v2_mode.dart';

/// Web TaskDiscussionAccess (TaskConversationReadOnly.tsx): what this server
/// may do with a task's discussion.
enum TaskDiscussionAccess {
  /// Read it and write into it.
  writable,

  /// A task from before its channel became joint, seen from a participant
  /// server (`readOnlyReason`): it reads here and nobody writes into it.
  readOnly,

  /// Such a task whose discussion answered 403 `joint_task_read_only`:
  /// nothing to read on this server, the discussion stays on the host server.
  elsewhere,
}

/// Source taskModal owns a separate discussion identity, never the main or
/// side-thread window. Its borrowed controller cannot tear down the session.
class TaskSurfaceController extends ChangeNotifier {
  TaskSurfaceController({
    required this.parent,
    required Map<String, dynamic> row,
    required this.valid,
    this.onFailure,
    this.onMutationAccepted,
    this.resolveTask,
    this.hydrateParent = false,
    this.taskKeyed = false,
    this.focusedMessageId,
    this.focusedConversationId,
  }) : task = {...row} {
    seedKnown();
    events = parent.client.events.listen((event) {
      if (event.name == 'sync:resume:response' ||
          event.name == 'rooms:joined') {
        _recoverDiscussion(event);
        return;
      }
      final data = event.payload;
      if (hydrateParent &&
          current &&
          data is Map &&
          (data['serverId'] == null || data['serverId'] == parent.server?.id) &&
          data['channelId'] == task['channelId']) {
        if (event.name == 'channel:removed') {
          retireResolvedParent(
            const RaftApiException(
              'This channel is not available.',
              status: 403,
            ),
          );
          parentRemoved = true;
        } else if (event.name == 'channel:authority-updated' ||
            event.name == 'channel:members-updated') {
          retireResolvedParent(null);
          unawaited(start());
        }
      }
      if (current &&
          event.name == 'task:deleted' &&
          data is Map &&
          (data['taskId'] ?? data['id']) == task['id']) {
        // Its conversation is gone server-side: the dialog closes
        // (threadStore.dropDeletedTaskConversation).
        deleted = true;
        changed();
        return;
      }
      if (!legacy &&
          hydrated &&
          parentReady &&
          event.name == 'task:updated' &&
          data is Map &&
          (data['id'] == task['id'] ||
              data['taskId'] == task['id'] ||
              data['task'] is Map && data['task']['id'] == task['id'])) {
        unawaited(refresh());
      }
    });
    parent.addListener(_parentChanged);
    parent.resumes.addListener(_resumeDiscussion);
  }
  final WorkspaceController parent;
  final bool Function() valid;
  final void Function(Object)? onFailure;
  final Future<void> Function()? onMutationAccepted;
  final Future<Map<String, dynamic>?> Function(RaftChannel?)? resolveTask;

  /// Opened by a task-keyed URL (`task=<channel>:task:<id>`): the task's own
  /// conversation, whatever the flag says.
  final bool taskKeyed;
  final String? focusedMessageId;
  final String? focusedConversationId;

  /// The task was deleted (here or elsewhere): the host closes the dialog.
  bool deleted = false;

  /// A follow / unfollow done here wins until the next read of the task.
  bool? followOverride;
  bool followBusy = false;

  /// After a lost edit race, the revision the server reported.
  int? retryRevision;

  /// Cold task URLs may name an authorized channel absent from the directory.
  /// A private accepted metadata projection must precede borrowed discussion.
  final bool hydrateParent;
  RaftChannel? resolvedParent;
  Object? parentError;
  int parentRevision = 0, startRevision = 0;
  bool parentRemoved = false;
  RaftChannel? get parentChannel =>
      [
        ...parent.channels,
        ...parent.dms,
      ].where((c) => c.id == task['channelId']).firstOrNull ??
      resolvedParent;
  bool get parentReady =>
      !hydrateParent ||
      parentChannel != null &&
          parent.can('viewChannel', resource: parentChannel) &&
          !parentRemoved;
  Map<String, dynamic> task;
  List<Map<String, dynamic>> history = [], assignees = [];
  Object? error, historyError;
  bool loading = true, historyLoading = true, busy = false, closed = false;

  /// History for this task is on screen (cached or read); reloads keep it.
  bool historyKnown = false;
  int revision = 0, historyRevision = 0;
  WorkspaceController? discussion;
  ({String parentId, String authority})? _discussionScope;
  late final StreamSubscription<RaftEvent> events;
  final presentationOwner = Object();
  bool get current => !closed && valid();

  void _parentChanged() {
    if (current) return;
    // Retire queued editor callbacks as soon as their task visit loses its
    // authority, before the host's next frame removes the old widget tree.
    discussion?.dispose();
    discussion = null;
  }

  void _resumeDiscussion() {
    if (parent.foreground && parent.client.connected) _recoverDiscussion();
  }

  void _recoverDiscussion([RaftEvent? event]) {
    final child = discussion;
    final scope = _discussionScope;
    final id = child?.threadChannelId;
    final serverId = parent.client.serverId;
    if (child == null || scope == null || id == null || serverId == null) {
      return;
    }
    bool accepts() =>
        current &&
        !deleted &&
        identical(discussion, child) &&
        child.threadChannelId == id &&
        canViewParent &&
        parentChannel?.id == scope.parentId &&
        parent.navigationAuthority == scope.authority &&
        !parent.sessionScope.revokedServers.contains(serverId) &&
        parent.messageWindows.notRevoked(scope.parentId) &&
        parent.messageWindows.notRevoked(id);
    if (accepts()) recoverTaskDiscussion(child.messageDomain, event, accepts);
  }

  bool get legacy => task['isLegacy'] == true;

  /// The task opens on its own conversation (Web useOpenTask), not its host
  /// message's thread. Only a legacy task (no message at all) does not.
  ///
  /// An older message-keyed link (`task=<channel>:<message>`) names no task:
  /// its sheet borrows that message's thread until the task is known, then
  /// moves onto the task's own conversation, as Web's `taskModal` slot does
  /// (MainLayout.tsx:1443-1457 `redirectToTaskConversation`).
  bool get conversation => !legacy && (taskKeyed || hydrated);

  /// Which discussion [discussion] shows: the task's own conversation, or the
  /// thread of the message a message-keyed link named.
  bool discussionIsConversation = false;

  /// The task whose discussion answered 403 here (Web `unreadable`).
  String? _unreadable;
  String get _discussionVisit => '${task['channelId']}:${task['id']}';

  TaskDiscussionAccess get discussionAccess => task['readOnlyReason'] == null
      ? TaskDiscussionAccess.writable
      : _unreadable == _discussionVisit
      ? TaskDiscussionAccess.elsewhere
      : TaskDiscussionAccess.readOnly;

  /// Whether the reader follows the task's conversation.
  bool get followed => followOverride ?? task['conversationFollowed'] == true;

  /// Web authorizeTaskAction `amend`: the head is editable unless the task is
  /// read-only here; the server stays the authority.
  bool get canAmend => current && conversation && hydrated && writable;

  bool get writable => raftAuthorizeTaskWrite(
    canWriteChannel: joined,
    readOnlyReason: task['readOnlyReason'],
  );

  /// Web useCanDeleteTask: its creator, or someone holding deleteAnyTask.
  bool get canDelete =>
      current &&
      hydrated &&
      !legacy &&
      task['readOnlyReason'] == null &&
      (task['createdByType'] == 'user' &&
              task['createdById'] == parent.client.user?.id ||
          parent.can('deleteAnyTask'));
  bool get hydrated => task['id'] is String;
  bool get joined =>
      raftCanWriteTaskChannel(parent.server?.string('role'), parentChannel);
  bool get canViewParent =>
      parentReady &&
      parentChannel != null &&
      !parentChannel!.archived &&
      parent.can('viewChannel', resource: parentChannel);
  bool get cleanup =>
      !hydrateParent &&
      !legacy &&
      ![
        ...parent.channels,
        ...parent.dms,
      ].any((c) => c.id == task['channelId']) &&
      task['readOnlyReason'] == null &&
      parent.server?.string('role') != 'guest';
  bool get canStatus =>
      current &&
      parentReady &&
      !loading &&
      !legacy &&
      error == null &&
      (writable ||
          cleanup &&
              task['readOnlyReason'] == null &&
              !historyLoading &&
              historyError == null &&
              parent.can('deleteAnyTask'));
  bool get canAssign => canStatus && writable && task['status'] != 'done';
  bool get canCleanupDelete =>
      cleanup &&
      parent.can('deleteAnyTask') &&
      current &&
      !loading &&
      !historyLoading &&
      historyError == null &&
      error == null;

  /// Web getTaskStatusOptions: every status from any status, for members and
  /// admins alike (the server has no transition table).
  List<String> get statusOptions =>
      cleanup ? ['done', 'closed'] : taskStatusOptions(task);
  void changed() {
    if (current) notifyListeners();
  }

  /// First frame: an accepted task row is shown at once (no skeleton) and the
  /// last history read for it, when still authorized, replaces the history
  /// skeleton. [start] / [refresh] then revalidate both in place.
  void seedKnown() {
    if (hydrated) loading = false;
    if (legacy || !hydrated) return;
    final cached = parent.services.taskHistoryCache.peek('${task['id']}');
    if (cached == null) return;
    final channel = parentChannel;
    // Cold URL: the parent is not resolved yet; judge the cache on a later open.
    if (channel == null && hydrateParent) return;
    if (cached.channelId != task['channelId'] ||
        channel == null ||
        cleanup ||
        parentRemoved ||
        !parent.can('viewChannel', resource: channel)) {
      parent.services.taskHistoryCache.remove('${task['id']}');
      return;
    }
    history = cached.events;
    historyLoading = false;
    historyKnown = true;
  }

  void retireResolvedParent(Object? failure) {
    ++parentRevision;
    ++startRevision;
    ++revision;
    ++historyRevision;
    resolvedParent = null;
    parentError = failure;
    historyKnown = false;
    parent.services.taskHistoryCache.removeWhere(
      (_, value) => value.channelId == task['channelId'],
    );
    loading = historyLoading = true;
    final child = discussion;
    discussion = null;
    child?.dispose();
    changed();
  }

  Future<bool> loadParent() async {
    if (!hydrateParent || parentReady) return true;
    if (!current || parentRemoved || !parent.can('viewChannel')) return false;
    final request = ++parentRevision;
    parentError = null;
    changed();
    try {
      final id = task['channelId'] as String;
      final data = await RaftClient.runFresh(
        () => parent.query('/channels/${Uri.encodeComponent(id)}'),
      );
      if (!current || request != parentRevision) return false;
      if (data is! Map ||
          data['id'] != id ||
          data['name'] is! String ||
          data['serverId'] != parent.server?.id ||
          data['type'] is! String ||
          !const {'channel', 'private', 'joint', 'dm'}.contains(data['type'])) {
        throw const RaftApiException('This channel is not available.');
      }
      final real = RaftChannel(Map<String, dynamic>.from(data));
      if (!parent.can('viewChannel', resource: real)) {
        throw const RaftApiException(
          'This channel is not available.',
          status: 403,
        );
      }
      resolvedParent = real;
      changed();
      return true;
    } catch (e) {
      if (!current || request != parentRevision) return false;
      parentError = e;
      loading = historyLoading = false;
      onFailure?.call(e);
      changed();
      return false;
    }
  }

  Future<void> start() async {
    final request = ++startRevision;
    bool accepts() => current && request == startRevision;
    if (hydrateParent && !parentReady) {
      if (!await loadParent() || !accepts()) return;
    }
    if (resolveTask != null && !hydrated) {
      // URL anchors are identity only. Do not invent a task number, title,
      // status or author while the real parent-channel task bucket resolves.
      openDiscussion();
      try {
        final accepted = await resolveTask!(parentChannel);
        if (!accepts()) return;
        if (accepted == null) {
          loading = historyLoading = false;
          changed();
          return;
        }
        task = {...accepted};
      } catch (e) {
        if (!accepts()) return;
        error = e;
        loading = historyLoading = false;
        onFailure?.call(e);
        changed();
        return;
      }
    }
    // LegacyTaskPanel is a read-only accepted DTO; it has no thread/history API.
    if (legacy) {
      loading = historyLoading = false;
      changed();
      return;
    }
    String? acceptedConversationId;
    final conversationId = focusedConversationId;
    // The hint is about one task: it can only be authorized once the task's
    // identity is known.
    if (conversationId != null && conversation && hydrated && canViewParent) {
      try {
        await authorizeTaskConversation(
          parent.client,
          conversationId: conversationId,
          serverId: parent.server!.id,
          taskId: task['id'] as String,
          parentChannelId: task['channelId'] as String,
          current: accepts,
        );
        acceptedConversationId = conversationId;
      } on RaftApiException {
        // A rejected hint can never provide the conversation identity.
      }
    }
    if (!accepts()) return;
    openDiscussion(conversationId: acceptedConversationId);
    await refresh();
  }

  void openDiscussion({String? conversationId}) {
    if (!current || legacy || !canViewParent) return;
    final open = discussion;
    if (open != null) {
      // The task a message-keyed link named is known now: its dialog leaves
      // the borrowed message thread for the task's own conversation.
      if (conversation && !discussionIsConversation) {
        openConversation(
          open,
          conversationId ?? directTaskConversationChannelId(task),
        );
      } else if (conversationId != null) {
        bindConversation(conversationId);
      } else if (discussionIsConversation && open.threadChannelId == null) {
        // The full read may name a conversation the opening row lacked.
        _resolveConversation();
      }
      return;
    }
    if (conversation
        ? task['id'] is! String
        : task['messageId'] is! String || '${task['messageId']}'.isEmpty) {
      return;
    }
    final c = WorkspaceController(
      parent.client,
      cache: parent.deviceStore.cache,
      ownsClient: false,
      entityDirectory: parent.services.entityDirectory,
      followedThreads: parent.services.followedThreads,
      // Task surfaces remount when a side panel becomes a phone page. Their
      // thread draft belongs to the session through each layout projection.
      composer: parent.composer,
    );
    c.server = parent.server;
    c.servers = [...parent.servers];
    c.channels = [...parent.channels];
    c.dms = [...parent.dms];
    final real = parentChannel!;
    if (![...c.channels, ...c.dms].any((row) => row.id == real.id)) {
      if (real.type == 'dm') {
        c.dms.add(real);
      } else {
        c.channels.add(real);
      }
    }
    c.channel = [
      ...c.channels,
      ...c.dms,
    ].where((row) => row.id == task['channelId']).firstOrNull;
    c.messageDomain.ledger.switchServer(parent.server!.id);
    c.foreground = false;
    c.setConversationPresentation(
      presentationOwner,
      main: false,
      thread: false,
    );
    admitTaskDiscussion(c);
    _discussionScope = (
      parentId: real.id,
      authority: parent.navigationAuthority,
    );
    discussion = c;
    if (conversation) {
      openConversation(
        c,
        conversationId ?? directTaskConversationChannelId(task),
      );
    } else {
      discussionIsConversation = false;
      unawaited(
        c.openThreadIdentity(
          parentChannelId: '${task['channelId']}',
          parentMessageId: task['messageId'],
          initialThreadChannelId: task['threadChannelId'] as String?,
          navigate: false,
        ),
      );
    }
    changed();
  }

  /// Task v2: the discussion is the task's own conversation. A joint
  /// channel's local conversation is answered by the (idempotent) ensure
  /// endpoint, run only for a task that already has one: opening never
  /// creates a conversation.
  void openConversation(WorkspaceController c, String? channelId) {
    final id = '${task['id']}';
    discussionIsConversation = true;
    unawaited(
      c.messageDomain.windowReceiver.threads.openThreadLocal(
        '${task['channelId']}',
        taskConversationKey(id),
        focusedMessageId: focusedMessageId,
        initialThreadChannelId: channelId,
        navigate: false,
        taskId: id,
      ),
    );
    if (channelId == null) _resolveConversation();
  }

  /// The conversation the last ensure asked for (`channelId:id:canonical`).
  String? _resolved;

  /// Web TaskConversationDialog's ensure: a task whose local conversation is
  /// not known asks the idempotent endpoint, once per canonical conversation
  /// (an opening row without one asks when a later read names it).
  void _resolveConversation() {
    final id = '${task['id']}';
    final canonical = task['conversationChannelId'];
    if (focusedConversationId == null &&
        canonical is String &&
        canonical.isNotEmpty &&
        _resolved != '$_discussionVisit:$canonical') {
      _resolved = '$_discussionVisit:$canonical';
      final visit = _discussionVisit;
      final generation = parent.client.generation, server = parent.server?.id;
      bool pinned() =>
          current &&
          _discussionVisit == visit &&
          generation == parent.client.generation &&
          server == parent.server?.id;
      unawaited(() async {
        try {
          final data = await parent.client.post(
            '/tasks/${Uri.encodeComponent(id)}/conversation',
          );
          if (!pinned()) return;
          final local = data is Map ? data['conversationChannelId'] : null;
          if (local is String && local.isNotEmpty) bindConversation(local);
        } on RaftApiException catch (e) {
          // Only the server's own "nothing to read here" (Web keys on the
          // 403 of a `readOnlyReason` task; the route answers it with
          // `joint_task_read_only`): any other refusal is no sign the
          // discussion is on the host server.
          if (e.status != 403 ||
              e.code != 'joint_task_read_only' ||
              !pinned()) {
            return;
          }
          _unreadable = visit;
          changed();
        } catch (_) {
          // The conversation stays empty; a send creates or resolves it.
        }
      }());
    }
  }

  /// One created elsewhere (an agent's reply, a lifecycle line) arrives on
  /// the task (`task:updated`): the open dialog moves onto it.
  void bindConversation(String channelId) {
    final c = discussion;
    if (!current || c == null || !conversation) return;
    if (c.threadChannelId == channelId) return;
    if (c.threadChannelId != null) return;
    openConversation(c, channelId);
  }

  Future<void> refresh() async {
    if (!parentReady) return;
    final request = ++revision;
    bool accepts() => current && request == revision;
    // A known row stays on screen while the full read replaces it in place.
    loading = !hydrated;
    error = null;
    changed();
    try {
      if (task['channelId'] != null && task['taskNumber'] != null) {
        final path =
            '/tasks/channel/${task['channelId']}/number/${task['taskNumber']}';
        try {
          if (cleanup) {
            final full = await RaftClient.runFresh(() => parent.query(path));
            if (!accepts()) return;
            task = Map<String, dynamic>.from(full['task']);
          } else {
            await parent.client.observeGet(
              path,
              read: () => parent.query(path),
              onData: (full) {
                if (!accepts()) return;
                task = Map<String, dynamic>.from(full['task']);
                loading = false;
                openDiscussion();
                if ((conversation
                        ? directTaskConversationChannelId(task)
                        : null)
                    case final id?) {
                  bindConversation(id);
                }
                changed();
              },
            );
          }
        } on RaftApiException catch (e) {
          if (!accepts()) return;
          // Deleted-channel terminal cleanup needs the independent history
          // endpoint to freshly authorize the already-known task identity.
          if (e.status != 404 || !cleanup) rethrow;
        }
      }
      if (!accepts()) return;
      loading = false;
      followOverride = null;
      openDiscussion();
      if (conversation) {
        if (directTaskConversationChannelId(task) case final id?) {
          bindConversation(id);
        }
      }
      changed();
      await loadHistory();
    } catch (e) {
      if (!accepts()) return;
      error = e;
      onFailure?.call(e);
      loading = historyLoading = false;
      changed();
    }
  }

  Future<void> loadHistory() async {
    final request = ++historyRevision;
    historyLoading = !historyKnown;
    historyError = null;
    changed();
    try {
      final path = '/tasks/${task['id']}/history';
      Future<dynamic> read() => parent.query(path);
      final data = await (cleanup
          ? RaftClient.runFresh(read)
          : historyKnown
          ? RaftClient.runRevalidating(read)
          : read());
      if (!current || request != historyRevision) return;
      history = [
        for (final event in data['events'] as List)
          if (event is Map && event['eventType'] != 'resource_receipt_recorded')
            Map<String, dynamic>.from(event),
      ];
      historyKnown = true;
      if (!cleanup && task['id'] is String && task['channelId'] is String) {
        parent.services.taskHistoryCache.put(
          '${task['id']}',
          TaskHistorySnapshot('${task['channelId']}', history),
        );
      }
    } catch (e) {
      if (!current || request != historyRevision) return;
      historyKnown = false;
      if (task['id'] is String) {
        parent.services.taskHistoryCache.remove('${task['id']}');
      }
      historyError = e;
      onFailure?.call(e);
      if (cleanup) error = e; // Cleanup is never admitted by failed history.
    }
    if (!current || request != historyRevision) return;
    historyLoading = false;
    changed();
  }

  Future<void> loadAssignees() async {
    if (!canAssign) return;
    final data = await parent.query('/channels/${task['channelId']}/members');
    if (!canAssign) return;
    final seen = <String>{};
    assignees = [
      for (final type in ['user', 'agent'])
        for (final raw
            in data[type == 'user' ? 'humans' : 'agents'] as List? ?? [])
          if (raw is Map &&
              (raw['userId'] ?? raw['id']) is String &&
              '${raw['userId'] ?? raw['id']}'.trim().isNotEmpty &&
              seen.add('$type:${raw['userId'] ?? raw['id']}'))
            {...Map<String, dynamic>.from(raw), 'actorType': type},
    ];
    changed();
  }

  Future<void> update(String field, dynamic value, {String? reason}) async {
    if (!['status', 'assignee'].contains(field) ||
        busy ||
        (field == 'status' ? !canStatus : !canAssign)) {
      return;
    }
    if (field == 'status' && !statusOptions.contains(value)) return;
    final request = ++revision;
    bool accepts() => current && request == revision;
    busy = true;
    error = null;
    changed();
    try {
      final note = reason?.trim() ?? '';
      final move = field == 'status'
          ? taskStatusRequest(task, value, reason: note)
          : (
              path: '/tasks/${task['id']}/assignee',
              data: <String, dynamic>{
                'assignee': value,
                if (task['revision'] is num)
                  'expectedRevision': task['revision'],
                // A hand-off's "what it waits on them for" (blank: none).
                if (note.isNotEmpty) 'reason': note,
              },
            );
      final data = await parent.client.request(
        'PATCH',
        move.path,
        data: move.data,
      );
      if (!accepts()) return;
      if (data is Map && data['task'] is Map) {
        task = Map<String, dynamic>.from(data['task']);
        await loadHistory();
      } else {
        await refresh();
      }
      if (current) await onMutationAccepted?.call();
    } catch (e) {
      // A step that asked for a reason shows its own failure and stays.
      if (reason != null) rethrow;
      if (accepts()) {
        error = e;
        onFailure?.call(e);
      }
    } finally {
      if (current) {
        busy = false;
        changed();
      }
    }
  }

  int? _draftRevision;

  Future<bool> prepareAmend() async {
    if (!canAmend || deleted) return false;
    final id = task['id'];
    final opened = revision;
    final path =
        '/tasks/channel/${task['channelId']}/number/${task['taskNumber']}';
    final full = await RaftClient.runFresh(() => parent.query(path));
    if (!canAmend || deleted || task['id'] != id) return false;
    if (revision != opened) {
      throw const RaftUserError('The task changed. Open the editor again.');
    }
    if (full is! Map || full['task'] is! Map || full['task']['id'] != id) {
      throw const FormatException('Invalid task response');
    }
    task = Map<String, dynamic>.from(full['task']);
    _draftRevision = switch (task['revision']) {
      final num version => version.toInt(),
      _ => null,
    };
    retryRevision = null;
    changed();
    return canAmend;
  }

  /// Web taskStore.amendTask (PATCH /tasks/:id): the title, or the
  /// description (blank removes it). A 409 carrying `currentRevision` is a
  /// lost race: the editor says so and keeps the draft.
  Future<RaftTaskAmendOutcome> amend(
    RaftTaskHeadField field,
    String value,
  ) async {
    if (!canAmend) return const RaftTaskAmendFailed();
    final retry = retryRevision;
    final revision = _draftRevision;
    final expected = retry != null && (revision == null || retry > revision)
        ? retry
        : revision;
    try {
      final data = await parent.client.request(
        'PATCH',
        '/tasks/${task['id']}',
        data: {
          if (field == RaftTaskHeadField.title) 'title': value,
          if (field == RaftTaskHeadField.description && value.isNotEmpty)
            'description': value,
          if (field == RaftTaskHeadField.description && value.isEmpty)
            'clearDescription': true,
          'expectedRevision': ?expected,
        },
      );
      if (!current) return const RaftTaskAmendSaved();
      retryRevision = null;
      if (data is Map && data['task'] is Map) {
        task = Map<String, dynamic>.from(data['task']);
        changed();
        unawaited(loadHistory());
      } else {
        unawaited(refresh());
      }
      unawaited(onMutationAccepted?.call());
      return const RaftTaskAmendSaved();
    } on RaftApiException catch (e) {
      if (e.status == 409 && e.details.containsKey('currentRevision')) {
        final current = e.details['currentRevision'];
        retryRevision = current is num ? current.toInt() : null;
        return const RaftTaskAmendStale();
      }
      final shown = userErrorText(e, fallback: '', where: 'task amend');
      return RaftTaskAmendFailed(shown.isEmpty ? null : shown);
    } catch (_) {
      return const RaftTaskAmendFailed();
    }
  }

  /// Web useTaskConversationFollow: follow the task's conversation as one
  /// follows a thread. Following or unfollowing creates the conversation
  /// first (POST /tasks/:id/conversation, as the first send does).
  Future<void> toggleFollow() async {
    final c = discussion;
    if (!current || followBusy || c == null || !conversation) return;
    followBusy = true;
    changed();
    try {
      final channelId =
          c.threadChannelId ?? await c.messageDomain.threads.ensureThread();
      if (!current || channelId == null) return;
      final following = followed;
      await parent.client.post(
        following ? '/channels/threads/unfollow' : '/channels/threads/follow',
        data: {'threadChannelId': channelId},
      );
      if (!current) return;
      followOverride = !following;
      parent.services.followedThreads.acknowledgeTask(
        channelId,
        following: !following,
      );
    } catch (e) {
      onFailure?.call(e);
    } finally {
      if (current) {
        followBusy = false;
        changed();
      }
    }
  }

  /// DELETE /tasks/:id. Null once deleted (the dialog closes), else the
  /// sentence the confirmation shows.
  Future<String?> delete() async {
    if (!canDelete) return "Couldn't delete the task. Try again.";
    try {
      await parent.client.request('DELETE', '/tasks/${task['id']}');
    } on RaftApiException catch (e) {
      return userErrorText(
        e,
        fallback: "Couldn't delete the task. Try again.",
        where: 'task delete',
      );
    } catch (_) {
      return "Couldn't delete the task. Try again.";
    }
    if (current) {
      deleted = true;
      changed();
      unawaited(onMutationAccepted?.call());
    }
    return null;
  }

  @override
  void dispose() {
    closed = true;
    parent.removeListener(_parentChanged);
    parent.resumes.removeListener(_resumeDiscussion);
    revision++;
    historyRevision++;
    parentRevision++;
    startRevision++;
    unawaited(events.cancel());
    discussion?.dispose();
    super.dispose();
  }
}
