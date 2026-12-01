import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/raft_permalink.dart';
import '../data/workspace_controller.dart';
import 'private_route_guard.dart';
import 'raft_permalink_resolution.dart';
import 'quoted_message_preview.dart';

Future<bool> openPermalinkInApp(
  BuildContext context,
  WorkspaceController w,
  RaftPermalink link, {
  Future<void> Function(RaftPermalink)? openLocal,
}) async {
  Future<void> open(RaftPermalink target) =>
      openLocal?.call(target) ?? openRaftPermalink(w, target);
  if (link.serverSlug == w.server?.string('slug')) {
    await open(link);
    return true;
  }
  final authority = workspaceAuthority(w);
  bool current() => context.mounted && authority == workspaceAuthority(w);
  final resolved = await resolveForeignPermalink(w, link, current: current);
  if (!context.mounted || authority != workspaceAuthority(w)) return true;
  switch (resolved.outcome) {
    case ForeignPermalinkOutcome.keep:
      return false;
    case ForeignPermalinkOutcome.unavailable:
      showRaftToast(
        context,
        raftText(
          context,
          'Could not resolve this message link. Please try again.',
        ),
      );
      return true;
    case ForeignPermalinkOutcome.local:
      await open(resolved.local!);
      return true;
  }
}
