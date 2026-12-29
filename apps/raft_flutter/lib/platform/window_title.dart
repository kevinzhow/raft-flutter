import 'package:raft_client/raft_client.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import '../features/agent_lounge.dart' show isLoungeChannel, loungeAgentName;
import '../features/agent_metadata_projection.dart' show agentRowName;
import 'desktop_object_windows.dart';

/// Web `genericAppDocumentTitle`: the title outside a workspace.
const appWindowTitle = 'Rafft';

/// Web `getServerRouteDocumentTitle` (browserDocumentTitle.ts): `#channel |
/// Workspace | Raft`, `#channel - Thread | Workspace | Raft` while a thread is
/// open, `Workspace | Raft` on every other page. The workspace label is its
/// name, or its slug when the name is blank.
String serverRouteWindowTitle({
  required String serverName,
  required String serverSlug,
  String? channelLabel,
  String? threadChannelLabel,
  String? pageLabel,
}) {
  String? segment(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  final server = segment(serverName) ?? serverSlug;
  final page = segment(pageLabel);
  if (page != null) return '$page | $server | $appWindowTitle';
  final thread = segment(threadChannelLabel);
  if (thread != null) return '$thread - Thread | $server | $appWindowTitle';
  final channel = segment(channelLabel);
  if (channel != null) return '$channel | $server | $appWindowTitle';
  return '$server | $appWindowTitle';
}

/// Web `documentTitleChannelLabel`: `@peer` for a DM, `#name` for a channel;
/// null when the conversation is unknown or has no readable name.
String? windowTitleChannelLabel(RaftChannel? channel) {
  if (channel == null) return null;
  final label = channel.type == 'dm'
      ? channel.firstNonEmpty(const ['peerDisplayName', 'peerName', 'name'])
      : channel.string('name');
  final text = label.trim();
  if (text.isEmpty) return null;
  return channel.type == 'dm' ? '@$text' : '#$text';
}

/// Web formatChatWindowTitle: `<conversation> · <server>`.
String chatWindowTitle(String conversation, String serverName) {
  final server = serverName.trim();
  return server.isEmpty ? conversation : '$conversation · $server';
}

/// Fixed copy in a title: [source] with its `{name}` values, untranslated.
String englishTitleText(
  String source, [
  Map<String, Object?> values = const {},
]) => source.replaceAllMapped(
  RegExp(r'\{([a-zA-Z0-9_]+)\}'),
  (m) => values.containsKey(m[1]) ? '${values[m[1]] ?? ''}' : m[0]!,
);

/// The window title for the workspace's accepted location, as the Web
/// ServerResolver computes it from the route, the open thread and the channel
/// lists. [appWindowTitle] while no workspace is open. A chat window
/// ([object]) is titled by its conversation once that is known, a thread
/// window by its thread's place (Web ThreadObjectWindows: "Thread in
/// {place}", "Thread" while the place is unknown). [text] localizes that copy.
String workspaceWindowTitle(
  WorkspaceController? w, {
  ObjectWindowRoute? object,
  String Function(String source, [Map<String, Object?> values]) text =
      englishTitleText,
}) {
  final server = w?.server;
  final slug = server?.string('slug') ?? '';
  if (w == null || server == null || slug.isEmpty) return appWindowTitle;
  final location = w.location;
  final conversations = [...w.channels, ...w.dms];
  String? label(String? id) {
    if (id == null) return null;
    final channel = conversations.where((c) => c.id == id).firstOrNull;
    return windowTitleChannelLabel(channel);
  }

  // An object window's place (Web ChatObjectWindows, ThreadObjectWindows):
  // a Lounge under its agent's name, else as the document title has it.
  String? place(String? id) {
    if (id == null) return null;
    final channel =
        conversations.where((c) => c.id == id).firstOrNull ??
        (w.channel?.id == id ? w.channel : null);
    if (channel != null && isLoungeChannel(channel)) {
      return text("{name}'s Lounge", {'name': loungeAgentName(w, channel)});
    }
    // An agent's DM under the agent's current name (Web
    // resolveAgentDmProfileSource), not the DM's snapshot of it.
    final agent =
        channel != null &&
            channel.type == 'dm' &&
            channel.string('peerType') == 'agent'
        ? w.services.entityDirectory.agent(channel.string('peerId'))
        : null;
    if (agent != null) return '@${agentRowName(agent)}';
    return windowTitleChannelLabel(channel);
  }

  if (object?.kind == ObjectWindowKind.chat) {
    final conversation = place(object!.key);
    if (conversation != null) {
      return chatWindowTitle(conversation, server.string('name'));
    }
  }

  if (object?.kind == ObjectWindowKind.thread) {
    final parent = place(RaftAnchor.parse(object!.key)?.channelId);
    return chatWindowTitle(
      parent == null
          ? text('Thread')
          : text('Thread in {place}', {'place': parent}),
      server.string('name'),
    );
  }

  final inConversation = {
    RaftRoute.channel,
    RaftRoute.dm,
  }.contains(location.route);
  return serverRouteWindowTitle(
    serverName: server.string('name'),
    serverSlug: slug,
    channelLabel: inConversation ? label(location.entityId) : null,
    threadChannelLabel: label(location.thread?.channelId),
    pageLabel: location.route == RaftRoute.artifacts ? 'Artifacts' : null,
  );
}
