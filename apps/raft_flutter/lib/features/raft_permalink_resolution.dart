import 'package:raft_client/raft_client.dart';

import '../data/raft_permalink.dart';
import '../data/workspace_controller.dart';

enum ForeignPermalinkOutcome { local, keep, unavailable }

class ForeignPermalink {
  const ForeignPermalink(this.outcome, [this.local]);
  final ForeignPermalinkOutcome outcome;
  final RaftPermalink? local;
}

Future<ForeignPermalink> resolveForeignPermalink(
  WorkspaceController w,
  RaftPermalink link, {
  bool Function()? current,
}) async {
  final slug = w.server?.string('slug');
  if (slug == null ||
      slug.isEmpty ||
      link.serverSlug == slug ||
      link.routeKind != 'channel') {
    return const ForeignPermalink(ForeignPermalinkOutcome.keep);
  }
  final Object? data;
  try {
    data = await w.query(
      '/messages/context/${Uri.encodeComponent(link.messageId)}',
      query: {'channelId': link.channelId},
    );
  } catch (e) {
    if (current != null && !current()) {
      return const ForeignPermalink(ForeignPermalinkOutcome.keep);
    }
    if (e is RaftApiException && e.status == 404) {
      return const ForeignPermalink(ForeignPermalinkOutcome.keep);
    }
    return const ForeignPermalink(ForeignPermalinkOutcome.unavailable);
  }
  if (current != null && !current()) {
    return const ForeignPermalink(ForeignPermalinkOutcome.keep);
  }
  if (data is! Map || data['channelId'] is! String) {
    return const ForeignPermalink(ForeignPermalinkOutcome.unavailable);
  }
  final target = data['canonicalTarget'];
  final thread = target is Map && target['kind'] == 'thread';
  final threadChannel = thread ? target['channelId'] : null;
  final parent = thread ? target['threadParentMessageId'] : null;
  return ForeignPermalink(
    ForeignPermalinkOutcome.local,
    RaftPermalink(
      routeKind: link.routeKind,
      serverSlug: slug,
      channelId: threadChannel is String
          ? threadChannel
          : data['channelId'] as String,
      messageId: data['targetMessageId'] is String
          ? data['targetMessageId'] as String
          : link.messageId,
      threadParentMessageId: parent is String
          ? parent
          : link.threadParentMessageId,
    ),
  );
}
