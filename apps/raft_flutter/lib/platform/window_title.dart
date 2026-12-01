import 'package:raft_client/raft_client.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';

const appWindowTitle = 'Raft';

String serverRouteWindowTitle({
  required String serverName,
  required String serverSlug,
  String? channelLabel,
  String? threadChannelLabel,
}) {
  String? segment(String? value) {
    final text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  final server = segment(serverName) ?? serverSlug;
  final thread = segment(threadChannelLabel);
  if (thread != null) return '$thread - Thread | $server | $appWindowTitle';
  final channel = segment(channelLabel);
  if (channel != null) return '$channel | $server | $appWindowTitle';
  return '$server | $appWindowTitle';
}

String? windowTitleChannelLabel(RaftChannel? channel) {
  if (channel == null) return null;
  final label = channel.type == 'dm'
      ? channel.firstNonEmpty(const ['peerDisplayName', 'peerName', 'name'])
      : channel.string('name');
  final text = label.trim();
  if (text.isEmpty) return null;
  return channel.type == 'dm' ? '@$text' : '#$text';
}

String workspaceWindowTitle(WorkspaceController? w) {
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

  final inConversation = {
    RaftRoute.channel,
    RaftRoute.dm,
  }.contains(location.route);
  return serverRouteWindowTitle(
    serverName: server.string('name'),
    serverSlug: slug,
    channelLabel: inConversation ? label(location.entityId) : null,
    threadChannelLabel: label(location.thread?.channelId),
  );
}
