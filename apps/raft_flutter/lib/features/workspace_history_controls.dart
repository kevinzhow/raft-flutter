import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';
import '../platform/content_coordinator.dart';
import '../platform/content_links.dart';
import '../platform/content_target.dart';
import 'apps_route.dart';
import 'mobile_workspace_pages.dart' show backMobilePage;
import 'quick_switcher.dart';
import 'quick_switcher_host.dart';
import 'resource_search.dart';
import 'sender_avatar_projection.dart';

/// Visits an observed entry without appending another history entry. Only the
/// bound workspace owns these entries; late popup actions cannot cross epochs.
Future<void> visitWorkspaceHistory(
  WorkspaceController w,
  int index, {
  required String authority,
  required Uri expectedUri,
}) async {
  final history = w.navigation;
  if (w.navigationAuthority != authority ||
      index < 0 ||
      index >= history.entries.length ||
      history.entries[index].uri != expectedUri) {
    return;
  }
  final previous = w.location;
  if (!history.visit(index)) return;
  await followHistoryEntry(w, previous);
}

/// Leaves the task open over a page: its own history entry goes, so what the
/// page showed before it comes back. Both the shell's panel order and a pane
/// that covers the conversation back out of a task this way.
void leaveOpenTask(WorkspaceController w, {required bool compact}) {
  final previous = w.location;
  compact ? backMobilePage(w.navigation) : w.navigation.back();
  unawaited(followHistoryEntry(w, previous));
}

/// After a Back or Forward moved the location away from [previous] (an
/// observed entry, or the fallback that replaced it), show what it names:
/// close a thread it no longer names, select the conversation it shows, then
/// open its thread unless that thread is still open. A navigation made while
/// the conversation loads, or another workspace, owns the rest; an Artifact
/// address beside it is not a navigation (#383) and keeps it.
Future<void> followHistoryEntry(
  WorkspaceController w,
  RaftLocation previous,
) async {
  final next = w.location,
      authority = w.navigationAuthority,
      revision = w.navigationRevision;
  if (next.thread == null) w.closeThread(navigate: false);
  w.notifyListeners();
  final conversation = _conversationOf(next);
  if (conversation != null &&
      (w.channel?.id != conversation || next.messageId != previous.messageId)) {
    // A thread permalink's msg belongs to the reply window. Restore the
    // channel's accepted window, then hydrate the independent thread below.
    await w.jumpToMessage(
      conversation,
      next.thread == null ? next.messageId : null,
      navigate: false,
    );
    if (w.navigationAuthority != authority ||
        w.navigationRevision != revision ||
        w.location.query('thread') != next.query('thread')) {
      return;
    }
  }
  await _openThreadFor(w, next);
}

/// The conversation [location] shows: its own route's, or the channel or DM
/// in Activity's or Search's content slot (`?open=channel:`).
String? _conversationOf(RaftLocation location) {
  if ({RaftRoute.channel, RaftRoute.dm}.contains(location.route)) {
    return location.entityId;
  }
  final content = location.content;
  return {RaftRoute.activity, RaftRoute.search}.contains(location.route) &&
          {RaftContentKind.channel, RaftContentKind.dm}.contains(content?.kind)
      ? content!.id
      : null;
}

/// The routes that show the thread their address names: beside the chat
/// (`?thread=`), and in the content slot of Activity and Search
/// (`?open=thread:`, or beside a channel there). The thread shown is the
/// address's, so the thread open must be too, or its composer has no parent.
const _threadRoutes = {
  RaftRoute.channel,
  RaftRoute.dm,
  RaftRoute.activity,
  RaftRoute.search,
};

/// Opens the thread [location] shows. One still open (its visit current: no
/// navigation and no other thread window since) stays as it is, with its
/// replies, parent and draft.
Future<void> _openThreadFor(
  WorkspaceController w,
  RaftLocation location,
) async {
  final thread = location.thread, open = w.threadIdentity;
  if (thread == null ||
      !_threadRoutes.contains(location.route) ||
      open?.parentChannelId == thread.channelId &&
          open?.parentMessageId == thread.itemId) {
    return;
  }
  await w.openThreadIdentity(
    parentChannelId: thread.channelId,
    parentMessageId: thread.itemId,
    focusedMessageId: location.threadFocusedMessageId,
    initialThreadChannelId: location.knownThreadChannelId,
    navigate: false,
  );
}

Uri? storedServerSurface(String? stored, String slug) {
  final uri = stored == null ? null : Uri.tryParse(stored);
  return uri != null &&
          !uri.hasScheme &&
          !uri.hasAuthority &&
          uri.pathSegments.firstOrNull == 's' &&
          uri.pathSegments.elementAtOrNull(1) == slug
      ? rememberedWorkspaceSurface(uri)
      : null;
}

/// After selecting the workspace, send explicit message links through content
/// authorization and restore other routes from the accepted workspace URI.
void restoreAcceptedLocation(
  WorkspaceController w,
  Uri uri, {
  NativeContentCoordinator? externalLinks,
}) {
  final target = appsRouteLocation(
    uri,
    guest: w.server?.string('role') == 'guest',
  );
  if (externalLinks != null && target.messageId != null) {
    final frontend = ContentLinks.originFor(w.client.origin);
    final landing = ContentTarget.parse(
      frontend.resolveUri(target.uri),
      origin: frontend,
    );
    if (landing != null) {
      unawaited(
        externalLinks.navigate(landing, replaceEntry: true, externalLink: true),
      );
      return;
    }
  }
  final routeChanged = w.location.uri != target.uri;
  if (routeChanged) {
    w.navigation.navigate(target, kind: RaftNavigationKind.replace);
  }
  restoreAcceptedConversation(w, target, routeChanged: routeChanged);
}

/// A conversation route the app root accepted over the cache-painted workspace
/// (a remembered surface, a cold link). The accepted route wins over a
/// different cached selection: resolve without blocking the cached first frame
/// or rewriting that route. A thread it names is already on screen (the
/// phone's page, the wide panel, Activity's or Search's content slot); a cold
/// start or a restore has no thread open, so read it, or the page stays "No
/// replies yet" and its composer has no parent (#384).
void restoreAcceptedConversation(
  WorkspaceController w,
  RaftLocation target, {
  required bool routeChanged,
}) {
  final conversation = _conversationOf(target);
  if (conversation != null && (routeChanged || w.channel?.id != conversation)) {
    unawaited(
      w.resolveConversationChannel(
        conversation,
        preserveThread: target.thread != null,
      ),
    );
  }
  unawaited(_openThreadFor(w, target));
}

VoidCallback? _historyStep(
  WorkspaceController workspace, {
  required bool forward,
}) {
  final history = workspace.navigation;
  final entries = history.entries;
  final index = nextRaftHistoryPlace(
    [for (final entry in entries) entry.uri],
    history.index,
    forward: forward,
  );
  // An object window never steps out to a place it does not show.
  if (index == null || !history.canVisit(index)) return null;
  final expectedUri = entries[index].uri;
  final authority = workspace.navigationAuthority;
  return () => unawaited(
    visitWorkspaceHistory(
      workspace,
      index,
      authority: authority,
      expectedUri: expectedUri,
    ),
  );
}

bool handleWorkspaceHistoryShortcut(
  WorkspaceController workspace,
  LogicalKeyboardKey key,
  HardwareKeyboard keyboard,
  TargetPlatform platform,
) {
  if (keyboard.isControlPressed || keyboard.isShiftPressed) return false;
  final mac = platform == TargetPlatform.macOS;
  if (keyboard.isMetaPressed != mac || keyboard.isAltPressed == mac) {
    return false;
  }
  final back = mac
      ? LogicalKeyboardKey.bracketLeft
      : LogicalKeyboardKey.arrowLeft;
  final forward = mac
      ? LogicalKeyboardKey.bracketRight
      : LogicalKeyboardKey.arrowRight;
  if (key != back && key != forward) return false;
  _historyStep(workspace, forward: key == forward)?.call();
  return true;
}

Widget _recentIdentity(SearchEntity entity, QuickSwitcherData data) {
  if (entity.kind == 'channel') {
    return RaftIcon(switch (entity.row['type']) {
      'private' => RaftGlyph.lock,
      _ => RaftGlyph.hash,
    }, size: 16);
  }
  final agent = entity.kind == 'agent';
  final kind = agent ? RaftAvatarKind.agent : RaftAvatarKind.human;
  final avatar = projectSenderAvatar(
    origin: data.origin,
    senderId: entity.id,
    senderType: agent ? 'agent' : 'user',
    agents: data.agents,
    members: data.members,
    currentUser: data.currentUser,
  );
  return RaftAvatar(
    name: entity.title,
    kind: kind,
    size: 20,
    content: RaftAvatarContent(
      name: entity.title,
      kind: agent ? RaftAvatarContentKind.agent : RaftAvatarContentKind.human,
      uploadedUrl: avatar.uploadedUrl,
      pixelKey: agent ? avatar.pixelKey ?? 'robot' : null,
    ),
  );
}

List<RaftMenuEntry> _recentEntries(
  BuildContext context,
  WorkspaceController workspace,
  QuickSwitcherHost host,
) {
  final data = host.data(includeComputers: false);
  final recent = data.catalog.recent(
    visited: data.visited,
    excludeChannelId: data.excludeChannelId,
    fillFromActivity: false,
  );
  if (recent.isEmpty) {
    return [
      RaftMenuEntry(label: raftText(context, 'No recent conversations yet')),
    ];
  }
  return [
    for (final entity in recent)
      RaftMenuEntry(
        label: entity.title,
        leading: SizedBox.square(
          dimension: RaftSpace.x5,
          child: Center(child: _recentIdentity(entity, data)),
        ),
        onPressed: () {
          final channel = [...workspace.channels, ...workspace.dms]
              .where(
                (channel) =>
                    channel.id == data.catalog.conversationIdOf(entity),
              )
              .firstOrNull;
          if (channel != null) {
            unawaited(host.actions.openConversation(channel));
          }
        },
      ),
  ];
}

/// Desktop history shares the same accepted locations as phone Back and deep links.
class WorkspaceHistoryControls extends StatelessWidget {
  const WorkspaceHistoryControls({
    super.key,
    required this.controller,
    required this.quickSwitcher,
  });
  final WorkspaceController controller;
  final QuickSwitcherHost quickSwitcher;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: quickSwitcher.recents,
    builder: _buildControls,
  );

  Widget _buildControls(BuildContext context, Widget? child) {
    final w = controller;
    final authority = w.navigationAuthority;
    final back = _historyStep(w, forward: false);
    final forward = _historyStep(w, forward: true);
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    // AppTopBar places the history controls in a gap-0.5 group.
    final historyGap = RaftTokens.of(context).desktop ? RaftSpace.half : 0.0;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: historyGap,
      children: [
        RaftIconButton(
          key: const Key('topbar-back'),
          uiVariant: RaftButtonVariant.onFrame,
          glyph: RaftGlyph.arrowLeft,
          tooltip: '${raftText(context, 'Go back')} ${mac ? '⌘[' : 'Alt+←'}',
          semanticLabel: raftText(context, 'Go back'),
          onPressed: back,
        ),
        RaftIconButton(
          key: const Key('topbar-forward'),
          uiVariant: RaftButtonVariant.onFrame,
          glyph: RaftGlyph.arrowRight,
          tooltip: '${raftText(context, 'Go forward')} ${mac ? '⌘]' : 'Alt+→'}',
          semanticLabel: raftText(context, 'Go forward'),
          onPressed: forward,
        ),
        RaftDropdownMenu(
          key: ValueKey('topbar-history-$authority'),
          label: raftText(context, 'History'),
          tooltip: 'History',
          kind: RaftMenuKind.dropdownMenu,
          width: 240,
          sideOffset: 4,
          surfaceKey: const Key('topbar-history-menu'),
          header: RaftDropdownMenuLabel(
            label: raftText(context, 'Recent conversations'),
          ),
          triggerBuilder: (context, focus, open) => Focus(
            focusNode: focus,
            child: RaftIconButton(
              key: const Key('topbar-history'),
              uiVariant: RaftButtonVariant.onFrame,
              glyph: RaftGlyph.history,
              tooltip: 'History',
              semanticLabel: raftText(context, 'History'),
              onPressed: open,
            ),
          ),
          entries: _recentEntries(context, w, quickSwitcher),
        ),
      ],
    );
  }
}
