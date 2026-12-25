// Chat object windows (Web 1.45 features/objectWindows/chatWindowOpening.ts,
// ChatObjectWindows.tsx): a channel, DM or Lounge in a desktop window of its
// own. The main window opens one from a sidebar row (Cmd/Ctrl-click or its
// menu). The window shows that conversation with its thread, Tasks and Files
// and sends every other place to the main window.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/phone_stack.dart' show artifactSlotRemoval;
import '../data/raft_location.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/app_services.dart';
import '../platform/conversation_bubbles.dart';
import '../platform/desktop_object_windows.dart';
import 'artifacts/artifact_content_slot.dart' show artifactAddressTarget;
import 'artifacts/artifact_place.dart' show showArtifactBesideConversation;
import 'chat_object_window_flag.dart';

/// Web isChatNewWindowClick: Cmd alone on Apple platforms, Ctrl alone
/// elsewhere, never with Alt or Shift. Read when a row is clicked; a row's
/// tap is always the primary button.
bool isChatNewWindowClick([
  HardwareKeyboard? keyboard,
  TargetPlatform? platform,
]) {
  final state = keyboard ?? HardwareKeyboard.instance;
  return !state.isAltPressed &&
      !state.isShiftPressed &&
      primaryShortcutModifierDown(state, platform);
}

/// Web chatNewWindowShortcutMessageId: the menu item's hint.
String chatNewWindowShortcutHint(BuildContext context) =>
    raftText(context, usesCommandShortcuts() ? '⌘ Click' : 'Ctrl+Click');

/// Where [c] opens in its window: `/s/<slug>/channel|dm/<id>`.
Uri chatObjectLocation(WorkspaceController w, RaftChannel c) => RaftLocation.at(
  serverSlug: w.server!.string('slug'),
  route: c.type == 'dm' ? RaftRoute.dm : RaftRoute.channel,
  entityId: c.id,
).uri;

/// Web tryOpenChatInWindow + warnIfObjectWindowLimitReached: opens [c] in a
/// window of its own, or raises the one it has.
Future<ObjectWindowOpenResult> openChatObjectWindow(
  BuildContext context,
  WorkspaceController w,
  RaftChannel c, {
  FocusNode? opener,
}) => openObjectWindow(
  context,
  w,
  kind: ObjectWindowKind.chat,
  key: c.id,
  location: chatObjectLocation(w, c),
  opener: opener,
);

/// Opens the object [kind]/[key] of [w]'s server at [location] in a window of
/// its own, or raises the one it has. Past [maxObjectWindows] a toast says so
/// (Web warnIfObjectWindowLimitReached). [ObjectWindowOpenResult.disabled]
/// without object windows here (a child window, the flag off, signed out).
Future<ObjectWindowOpenResult> openObjectWindow(
  BuildContext context,
  WorkspaceController w, {
  required ObjectWindowKind kind,
  required String key,
  required Uri location,
  FocusNode? opener,
}) async {
  final windows = AppServicesScope.maybeReadOf(context)?.desktopWindows;
  final server = w.server;
  if (server == null ||
      windows is! DesktopObjectWindowHost ||
      !chatObjectWindowsAvailable(windows, w)) {
    return ObjectWindowOpenResult.disabled;
  }
  final limit = raftFormat(
    context,
    'You can open up to {max} windows at once',
    {'max': maxObjectWindows},
  );
  final result = await (windows as DesktopObjectWindowHost).openObject(
    ObjectWindowRequest(
      serverId: server.id,
      slug: server.string('slug'),
      kind: kind,
      key: key,
      location: location,
      opener: opener,
    ),
  );
  if (result == ObjectWindowOpenResult.limit && context.mounted) {
    showRaftToast(context, limit, tone: RaftToastRecipeTone.info);
  }
  return result;
}

/// The object window this engine is; null in the main window or a server
/// window. An open Android bubble is one too.
DesktopObjectWindow? objectWindowOf(BuildContext context) =>
    switch (AppServicesScope.maybeReadOf(context)?.desktopWindows) {
      final DesktopObjectWindow window => window,
      // Android: the conversation bubble this app is shown in now.
      _ => ConversationBubbles.instance.window,
    };

/// The chat window this engine is; null in the main window, a server window
/// or another kind of object window.
DesktopObjectWindow? chatObjectWindowOf(BuildContext context) =>
    switch (objectWindowOf(context)) {
      final window? when window.object.kind == ObjectWindowKind.chat => window,
      _ => null,
    };

/// A chat window shows its own conversation: a message in it, its threads,
/// its Tasks and Files cards and its pages. Never a profile (Web opens those
/// in the main window), another conversation's thread (MessageItem
/// openThreadFromLink), a task (useOpenTask), an Artifact
/// (ChatWindowRightColumn has none), another conversation or any other page.
bool chatObjectWindowShows(ObjectWindowRoute object, RaftLocation next) =>
    (next.route == RaftRoute.channel || next.route == RaftRoute.dm) &&
    next.entityId == object.key &&
    next.profile == null &&
    (next.thread == null || next.thread!.channelId == object.key) &&
    next.task == null &&
    next.legacyTask == null &&
    next.query('artifact') == null &&
    (next.content == null || next.content!.kind == RaftContentKind.thread);

/// Where the main window shows [next], a place a chat window does not: as it
/// is, but another conversation's thread or task named on a conversation's
/// address opens on that conversation (Web navigates to the thread's parent
/// first), without this conversation's own cards, pages or thread.
Uri chatObjectWindowMainTarget(WorkspaceController w, RaftLocation next) {
  final anchor = next.task ?? next.legacyTask ?? next.thread;
  if ((next.route != RaftRoute.channel && next.route != RaftRoute.dm) ||
      anchor == null ||
      anchor.channelId == next.entityId) {
    return next.uri;
  }
  final thread = next.thread?.channelId == anchor.channelId;
  return RaftLocation.at(
    serverSlug: next.serverSlug,
    route: w.dms.any((c) => c.id == anchor.channelId)
        ? RaftRoute.dm
        : RaftRoute.channel,
    entityId: anchor.channelId,
  ).withQuery({
    for (final MapEntry(:key, :value) in next.uri.queryParameters.entries)
      if (!const {'chatTab', 'channelPage', 'thread', 'msg'}.contains(key) ||
          thread && (key == 'thread' || key == 'msg'))
        key: value,
  }).uri;
}

/// The chat window's rule on [w]'s navigation: a place it does not show
/// ([chatObjectWindowShows]) goes to the main window
/// ([chatObjectWindowMainTarget]), which comes forward, and this window
/// stays.
void bindChatObjectWindowNavigation(
  WorkspaceController w,
  DesktopObjectWindow window,
) {
  w.navigation.bindObjectWindow(
    shows: (next) => chatObjectWindowShows(window.object, next),
    showInMain: (next) =>
        navigateObjectWindowMain(window, chatObjectWindowMainTarget(w, next)),
    close: () => unawaited(window.close()),
  );
}

/// The main window's side of what an object window sends it
/// (AppServicesHost.onNavigate): [open] shows [location] as a link would,
/// with two differences. A server this account does not have is refused (an
/// error: the object window keeps its place and says so) instead of showing
/// the server list. An Artifact on a conversation's address (`?artifact=`)
/// opens beside that conversation (Web openArtifactInPlace raises the main
/// window with it).
Future<void> showObjectWindowLocation(
  Uri location, {
  required WorkspaceController? Function() workspace,
  required Future<void> Function(Uri location) open,
}) async {
  final w = workspace();
  final slug = location.pathSegments.elementAtOrNull(1);
  if (w != null &&
      w.servers.isNotEmpty &&
      !w.servers.any((s) => s.string('slug') == slug)) {
    throw StateError('The main window has no server "$slug".');
  }
  final at = RaftLocation.fromUri(location);
  final address = at.query('artifact');
  final conversation = at.route == RaftRoute.channel || at.route == RaftRoute.dm
      ? at.entityId
      : null;
  final target = address == null || conversation == null
      ? null
      : artifactAddressTarget(at, address);
  if (target == null) return open(location);
  await open(at.withQuery(artifactSlotRemoval).uri);
  final shown = workspace();
  if (shown != null && shown.location.entityId == conversation) {
    showArtifactBesideConversation(shown, conversation!, target);
  }
}

/// The path of [object]'s place under the slug its server has now (a
/// rename since the window opened).
String objectWindowPath(WorkspaceController w, ObjectWindowRoute object) {
  final path = [...object.location.pathSegments];
  final slug = w.server?.string('slug') ?? '';
  if (path.length > 1 && slug.isNotEmpty) path[1] = slug;
  return Uri(pathSegments: ['', ...path]).path;
}

/// Web ChatObjectWindows openInMain: the conversation, with the thread open
/// here (and the reply focused in it).
Uri chatObjectWindowMainLocation(
  WorkspaceController w,
  ObjectWindowRoute object,
) {
  final here = w.location;
  if (!chatObjectWindowShows(object, here)) {
    return Uri(path: objectWindowPath(w, object));
  }
  final thread = here.thread, focused = here.threadFocusedMessageId;
  return Uri(
    path: here.uri.path,
    queryParameters: thread == null
        ? null
        : {'thread': '$thread', 'msg': ?focused},
  );
}

/// The header's Open in main window (Web ObjectWindowOpenInMainAction, in
/// place of the conversation's Expand); nothing outside a chat window.
List<Widget> chatObjectWindowHeaderActions(
  BuildContext context,
  WorkspaceController w,
) {
  final window = chatObjectWindowOf(context);
  if (window == null) return const [];
  return [
    raftConversationHeaderAction(
      key: const Key('chat-window-open-in-main'),
      glyph: RaftGlyph.panelsTopLeft,
      tooltip: raftText(context, 'Open in main window'),
      onPressed: () => openObjectWindowInMain(
        context,
        window,
        chatObjectWindowMainLocation(w, window.object),
      ),
    ),
  ];
}

/// Web openObjectWindowInMain: the main window shows [location] and this
/// window closes; a failure says so here.
Future<void> openObjectWindowInMain(
  BuildContext context,
  DesktopObjectWindow window,
  Uri location,
) async {
  try {
    await window.openInMain(location);
  } catch (e) {
    if (context.mounted) {
      showRaftToast(
        context,
        userErrorText(e, where: 'open object window in main'),
      );
    }
  }
}

/// Web ObjectWindowsHost navigation intent: a link in an object window shows
/// [location] in the main window, which comes forward; this window stays.
void navigateObjectWindowMain(DesktopObjectWindow window, Uri location) =>
    unawaited(
      window
          .navigateMain(location)
          .catchError(
            (Object e) => logUserError(e, where: 'object window navigation'),
          ),
    );
