// Thread object windows (Web 1.45 features/objectWindows/
// threadWindowOpening.ts, ThreadObjectWindows.tsx): one thread in a desktop
// window of its own, keyed `parentChannelId:parentMessageId`. The main window
// opens one from the side thread's menu (which then closes the side thread),
// a Cmd/Ctrl-click on a message's replies, or an Activity row (Cmd/Ctrl-click
// or its menu). The window shows that thread and sends every other place to
// the main window.
import '../workspace/workspace_object_routing.dart';

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart' show RaftNavigationKind;
import '../data/workspace_controller.dart';
import '../platform/app_services.dart';
import '../platform/desktop_object_windows.dart';
import 'chat_object_window.dart';
import 'chat_object_window_flag.dart';
import 'desktop_navigation_policy.dart' show desktopContentLocation;
import 'workspace_channel_access.dart';

/// Whether a thread window has shown its thread (threadObjectWindowAccess).
final _threadShown = Expando<bool>('thread window shown');

/// Never blank (W45-09-12): a thread window whose thread was closed under it
/// after it showed it (its channel removed, access denied: the thread's
/// replies are gone from this workspace), or whose channel went before its
/// thread first opened, reads as a conversation that is not available, the
/// channel access page, instead of an empty thread. Null otherwise.
WorkspaceChannelAccess? threadObjectWindowAccess(
  WorkspaceController w,
  DesktopObjectWindow? window,
) {
  final own = window == null ? null : threadObjectOf(window.object);
  if (own == null) return null;
  if (w.missingConversationChannelId == own.channelId ||
      w.sessionScope.revokedChannels.contains(own.channelId)) {
    return WorkspaceChannelAccess.unavailable;
  }
  // The thread this workspace holds, current or not: a navigation since it
  // opened retires its visit (threadIdentity), closing it forgets it.
  final open = w.messageDomain.state.threadIdentity;
  if (open?.parentChannelId == own.channelId &&
      open?.parentMessageId == own.itemId) {
    _threadShown[w] = true;
    return null;
  }
  return open == null && _threadShown[w] == true
      ? WorkspaceChannelAccess.unavailable
      : null;
}

/// Web threadWindowKey.
String threadObjectWindowKey(String parentChannelId, String parentMessageId) =>
    '$parentChannelId:$parentMessageId';

/// Where a thread opens in its window: its parent conversation with
/// `?thread=` (and `&msg=` for a reply to focus), the location the main
/// window gives a side thread.
Uri threadObjectLocation(
  WorkspaceController w, {
  required String parentChannelId,
  required String parentMessageId,
  required bool dm,
  String? focusedMessageId,
}) => Uri(
  path: RaftLocation.at(
    serverSlug: w.server!.string('slug'),
    route: dm ? RaftRoute.dm : RaftRoute.channel,
    entityId: parentChannelId,
  ).uri.path,
  queryParameters: {
    'thread': threadObjectWindowKey(parentChannelId, parentMessageId),
    if (focusedMessageId != null && focusedMessageId != parentMessageId)
      'msg': focusedMessageId,
  },
);

/// Web parentRouteKind: the parent is one of [w]'s DMs.
bool threadParentIsDm(WorkspaceController w, String parentChannelId) =>
    w.dms.any((c) => c.id == parentChannelId);

/// Web openThreadInWindowOrWarn (tryOpenThreadInWindow): opens the thread in
/// a window of its own, or raises the one it has. Once it shows there, the
/// same thread open beside this window's conversation closes (Web
/// closeMatchingInAppThread: two composers would share one draft).
Future<ObjectWindowOpenResult> openThreadObjectWindow(
  BuildContext context,
  WorkspaceController w, {
  required String parentChannelId,
  required String parentMessageId,
  bool? dm,
  String? focusedMessageId,
  FocusNode? opener,
}) async {
  if (parentChannelId.isEmpty ||
      parentMessageId.isEmpty ||
      parentMessageId.startsWith('task:') ||
      w.server == null) {
    return ObjectWindowOpenResult.disabled;
  }
  final result = await openObjectWindow(
    context,
    w,
    kind: ObjectWindowKind.thread,
    key: threadObjectWindowKey(parentChannelId, parentMessageId),
    location: threadObjectLocation(
      w,
      parentChannelId: parentChannelId,
      parentMessageId: parentMessageId,
      dm: dm ?? threadParentIsDm(w, parentChannelId),
      focusedMessageId: focusedMessageId,
    ),
    opener: opener,
  );
  if (result == ObjectWindowOpenResult.opened ||
      result == ObjectWindowOpenResult.raised) {
    _closeMatchingSideThread(w, parentChannelId, parentMessageId);
  }
  return result;
}

/// Web closeMatchingInAppThread: the thread beside a conversation closes
/// (useThreadStore), and so does Activity's or Search's detail when it is
/// that thread (useSearchContentStore slot kind thread), back to the list.
void _closeMatchingSideThread(
  WorkspaceController w,
  String parentChannelId,
  String parentMessageId,
) {
  final here = w.location, open = here.thread;
  if (open?.channelId != parentChannelId || open?.itemId != parentMessageId) {
    return;
  }
  final list =
      here.route == RaftRoute.activity || here.route == RaftRoute.search;
  if (list && here.content?.kind == RaftContentKind.thread) {
    w.navigation.navigate(
      desktopContentLocation(here),
      kind: RaftNavigationKind.replace,
    );
    w.closeThread(navigate: false);
  } else if (list ||
      here.route == RaftRoute.channel ||
      here.route == RaftRoute.dm) {
    w.closeThread();
  }
}

/// The thread window this engine is; null in the main window, a server window
/// or another kind of object window.
DesktopObjectWindow? threadObjectWindowOf(BuildContext context) =>
    switch (objectWindowOf(context)) {
      final window? when window.object.kind == ObjectWindowKind.thread =>
        window,
      _ => null,
    };

/// The thread a thread window shows, from its key.
RaftAnchor? threadObjectOf(ObjectWindowRoute object) =>
    object.kind == ObjectWindowKind.thread
    ? RaftAnchor.parse(object.key)
    : null;

/// A thread window shows its own thread (a reply in it) and nothing else:
/// not its conversation, another thread, a task (Web useOpenTask always opens
/// tasks in the main window), an Artifact or other content slot, a channel
/// page, a profile or any other page.
bool threadObjectWindowShows(ObjectWindowRoute object, RaftLocation next) {
  final thread = threadObjectOf(object);
  return thread != null &&
      (next.route == RaftRoute.channel || next.route == RaftRoute.dm) &&
      next.entityId == thread.channelId &&
      next.thread?.channelId == thread.channelId &&
      next.thread?.itemId == thread.itemId &&
      next.task == null &&
      next.legacyTask == null &&
      next.query('artifact') == null &&
      next.content == null &&
      next.channelPage == null &&
      next.profile == null;
}

/// Where the main window shows [next], a place the thread window does not:
/// as a chat window sends it ([chatObjectWindowMainTarget]: another
/// conversation's thread or task opens on that conversation), without the
/// window's own thread, which stays here. A profile goes there without any
/// thread (Web handleOpenProfileInMain opens the profile only).
Uri threadObjectWindowMainTarget(
  WorkspaceController w,
  ObjectWindowRoute object,
  RaftLocation next,
) {
  final own = threadObjectOf(object);
  final main = next.profile != null
      ? next.withQuery({'thread': null, 'msg': null, 'open': null})
      : next;
  final target = RaftLocation.fromUri(chatObjectWindowMainTarget(w, main));
  final ownThread =
      own != null &&
      target.thread?.channelId == own.channelId &&
      target.thread?.itemId == own.itemId;
  return ownThread
      ? target.withQuery({'thread': null, 'msg': null}).uri
      : target.uri;
}

/// The thread window's rule on [w]'s navigation: a place it does not show
/// goes to the main window ([threadObjectWindowMainTarget]), which comes
/// forward, and this window stays. Every entry point that opens a thread,
/// permalink, task, Artifact or Search asks this redirect first
/// (WorkspaceNavigation.redirects), as in a chat window.
void bindThreadObjectWindowNavigation(
  WorkspaceController w,
  DesktopObjectWindow window,
) {
  w.navigation.bindObjectWindow(
    shows: (next) => threadObjectWindowShows(window.object, next),
    showInMain: (next) => navigateObjectWindowMain(
      window,
      threadObjectWindowMainTarget(w, window.object, next),
    ),
    close: () => unawaited(window.close()),
  );
}

/// Web ThreadObjectWindows openInMain: the parent conversation with the
/// thread open, and the reply still to focus.
Uri threadObjectWindowMainLocation(
  WorkspaceController w,
  ObjectWindowRoute object,
) {
  final here = w.location;
  final thread = threadObjectOf(object);
  final focused = threadObjectWindowShows(object, here)
      ? here.threadFocusedMessageId
      : null;
  return Uri(
    path: objectWindowPath(w, object),
    queryParameters: {
      'thread': object.key,
      if (focused != null && focused != thread?.itemId) 'msg': focused,
    },
  );
}

/// Web navigateMainToThreadParent from View in channel: the parent
/// conversation at the parent message, which the main window shows.
Uri threadObjectWindowParentLocation(
  WorkspaceController w,
  ObjectWindowRoute object,
) {
  final thread = threadObjectOf(object);
  return Uri(
    path: objectWindowPath(w, object),
    queryParameters: thread == null ? null : {'msg': thread.itemId},
  );
}

/// Web canOpenActivityItemInNewWindow: a channel, DM or (not a task's)
/// thread row.
bool canOpenActivityRowInNewWindow(Map<String, dynamic> row) {
  bool id(String key) => row[key] is String && (row[key] as String).isNotEmpty;
  return switch (row['kind']) {
    'channel' || 'dm' => id('channelId'),
    'thread' =>
      row['conversationKind'] != 'task' &&
          id('parentChannelId') &&
          id('parentMessageId'),
    _ => false,
  };
}

/// Web tryOpenActivityItemInWindow: a thread row in a thread window, focused
/// on its first mention or first unread reply; a channel or DM row in a chat
/// window. [ObjectWindowOpenResult.disabled] for any other row.
Future<ObjectWindowOpenResult> openActivityRowInWindow(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> row, {
  FocusNode? opener,
}) async {
  if (!canOpenActivityRowInNewWindow(row)) {
    return ObjectWindowOpenResult.disabled;
  }
  if (row['kind'] == 'thread') {
    final unread = ((row['unreadCount'] as num?) ?? 0) > 0;
    final focus =
        row['firstMentionMessageId'] ??
        (unread ? row['firstUnreadMessageId'] : null);
    return openThreadObjectWindow(
      context,
      w,
      parentChannelId: row['parentChannelId'],
      parentMessageId: row['parentMessageId'],
      dm: row['parentChannelType'] == 'dm',
      focusedMessageId: focus is String ? focus : null,
      opener: opener,
    );
  }
  final String id = row['channelId'];
  final dm = row['kind'] == 'dm';
  final channel =
      (dm ? w.dms : w.channels).where((c) => c.id == id).firstOrNull ??
      RaftChannel({'id': id, 'type': dm ? 'dm' : 'channel'});
  return openChatObjectWindow(context, w, channel, opener: opener);
}

/// Web MessageItem handleOpenThreadReplies: a message's replies (its badge
/// or inline preview) open its thread here or, Cmd/Ctrl-clicked, in a thread
/// window focused on the first unread reply; a window that cannot open
/// leaves the click to open here. [focusUnread]: here too (the inline
/// preview: all previews are one parent-thread action, focusing an
/// authoritative unread target only, never a route of their own).
void openThreadReplies(
  BuildContext context,
  WorkspaceController w,
  RaftMessage parent, {
  bool focusUnread = false,
}) {
  final unread = switch (w.messageDomain.threadSummaries[parent.id]) {
    {'firstUnreadMessageId': final String id} => id,
    _ => null,
  };
  if (WorkspaceObjectRouting.open(
    w,
    ObjectRef('thread', {
      'parentMessageId': parent.id,
      'focusedMessageId': focusUnread ? unread : null,
      'channelId': parent.channelId,
    }),
    OpenOptions(
      source: OpenSource.conversation,
      modified: isChatNewWindowClick(),
      objectWindow: w.navigation.objectWindow,
    ),
  )) {
    return;
  }
  void openHere() => unawaited(
    w.messageDomain.threads.openThread(
      parent,
      focusedMessageId: focusUnread ? unread : null,
    ),
  );
  final parentChannelId = parent.channelId.isNotEmpty
      ? parent.channelId
      : w.channel?.id;
  if (parentChannelId == null ||
      !isChatNewWindowClick() ||
      !chatObjectWindowsAvailable(
        AppServicesScope.maybeReadOf(context)?.desktopWindows,
        w,
      )) {
    return openHere();
  }
  final opener = FocusManager.instance.primaryFocus;
  unawaited(() async {
    final result = await openThreadObjectWindow(
      context,
      w,
      parentChannelId: parentChannelId,
      parentMessageId: parent.id,
      focusedMessageId: unread,
      opener: opener,
    );
    if (context.mounted &&
        (result == ObjectWindowOpenResult.disabled ||
            result == ObjectWindowOpenResult.failed)) {
      openHere();
    }
  }());
}

/// Activity's Open in new window for [row] (Web tryActivateInNewWindow and
/// InboxContextMenu): null unless object windows are on and the row opens in
/// one. Focus goes back to [opener] (else the focus when it runs) when the
/// window closes; [fallback] runs when no window opens (a click's own open).
VoidCallback? activityRowNewWindow(
  BuildContext context,
  WorkspaceController w,
  Map<String, dynamic> row, {
  FocusNode? opener,
  VoidCallback? fallback,
}) {
  if (!canOpenActivityRowInNewWindow(row) ||
      !chatObjectWindowsAvailable(
        AppServicesScope.maybeReadOf(context)?.desktopWindows,
        w,
      )) {
    return null;
  }
  return () => unawaited(() async {
    final result = await openActivityRowInWindow(
      context,
      w,
      row,
      opener: opener ?? FocusManager.instance.primaryFocus,
    );
    if (context.mounted &&
        (result == ObjectWindowOpenResult.disabled ||
            result == ObjectWindowOpenResult.failed)) {
      fallback?.call();
    }
  }());
}
