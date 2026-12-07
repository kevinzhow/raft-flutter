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

import '../data/raft_location.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/app_services.dart';
import '../platform/desktop_object_windows.dart';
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
/// window of its own, or raises the one it has. Past [maxObjectWindows] a
/// toast says so. [ObjectWindowOpenResult.disabled] without object windows
/// here (a child window, the flag off, signed out).
Future<ObjectWindowOpenResult> openChatObjectWindow(
  BuildContext context,
  WorkspaceController w,
  RaftChannel c, {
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
      kind: ObjectWindowKind.chat,
      key: c.id,
      location: chatObjectLocation(w, c),
      opener: opener,
    ),
  );
  if (result == ObjectWindowOpenResult.limit && context.mounted) {
    showRaftToast(context, limit, tone: RaftToastRecipeTone.info);
  }
  return result;
}

/// The chat window this engine is; null in the main window, a server window
/// or another kind of object window.
DesktopObjectWindow? chatObjectWindowOf(BuildContext context) =>
    switch (AppServicesScope.maybeReadOf(context)?.desktopWindows) {
      final DesktopObjectWindow window
          when window.object.kind == ObjectWindowKind.chat =>
        window,
      _ => null,
    };

/// A chat window shows its own conversation: a message in it, its threads,
/// tasks, files and pages. Never a profile (Web opens those in the main
/// window), another conversation or any other page.
bool chatObjectWindowShows(ObjectWindowRoute object, RaftLocation next) =>
    (next.route == RaftRoute.channel || next.route == RaftRoute.dm) &&
    next.entityId == object.key &&
    next.profile == null;

/// The chat window's rule on [w]'s navigation: a place it does not show
/// ([chatObjectWindowShows]) goes to the main window, which comes forward,
/// and this window stays.
void bindChatObjectWindowNavigation(
  WorkspaceController w,
  DesktopObjectWindow window,
) {
  w.navigation.redirect ??= (next) {
    if (chatObjectWindowShows(window.object, next)) return false;
    unawaited(
      window
          .navigateMain(next.uri)
          .catchError(
            (Object e) => logUserError(e, where: 'object window navigation'),
          ),
    );
    return true;
  };
}

/// Web ChatObjectWindows openInMain: the conversation, with the thread open
/// here (and the reply focused in it).
Uri chatObjectWindowMainLocation(
  WorkspaceController w,
  ObjectWindowRoute object,
) {
  final here = w.location;
  if (!chatObjectWindowShows(object, here)) {
    return Uri(path: object.location.path);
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
      onPressed: () async {
        try {
          await window.openInMain(
            chatObjectWindowMainLocation(w, window.object),
          );
        } catch (e) {
          if (context.mounted) {
            showRaftToast(
              context,
              userErrorText(e, where: 'open object window in main'),
            );
          }
        }
      },
    ),
  ];
}
