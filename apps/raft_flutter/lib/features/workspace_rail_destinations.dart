import 'package:raft_ui/raft_ui.dart';

import '../data/rail_places.dart';
import '../data/workspace_controller.dart';
import 'activity_first_unread.dart';
import 'app_permission_updates.dart';
import 'artifacts/artifact_session.dart';
import 'computers_rack/computer_attention_seen.dart';
import 'workspace_rail_places.dart';

/// Raft's own rail destinations this viewer can see now (flags, permissions),
/// Search included, in their default order. A place on the person's list
/// without one here isn't drawn (the assistant, a guest's Members).
Map<RailBuiltIn, RaftRailDestination> workspaceRailBuiltIns(
  WorkspaceController workspace, {
  required String Function(String) tr,
  required bool desktopFrame,
  required bool chatAttention,
  required bool activityAttention,
}) => {
  RailBuiltIn.search: RaftRailDestination(
    id: 'search',
    label: tr('Search'),
    glyph: RaftGlyph.search,
  ),
  RailBuiltIn.chat: RaftRailDestination(
    id: 'chat',
    label: tr('Chat'),
    glyph: desktopFrame ? RaftGlyph.message : RaftGlyph.messageSquare,
    attention: chatAttention,
  ),
  RailBuiltIn.activity: RaftRailDestination(
    id: 'activity',
    label: tr('Activity'),
    glyph: RaftGlyph.activity,
    attention: activityAttention,
    onDoubleClick: () => ActivityFirstUnread.of(workspace).request(workspace),
  ),
  RailBuiltIn.tasks: RaftRailDestination(
    id: 'tasks',
    label: tr('Tasks'),
    glyph: desktopFrame ? RaftGlyph.listTodo : RaftGlyph.checkSquare,
  ),
  if (ArtifactSession.of(workspace).enabled)
    RailBuiltIn.artifacts: RaftRailDestination(
      id: 'artifacts',
      label: tr('Artifacts'),
      glyph: desktopFrame ? RaftGlyph.artifact : RaftGlyph.fileText,
    ),
  if (workspace.can('viewMembers'))
    RailBuiltIn.members: RaftRailDestination(
      id: 'members',
      label: tr('Members'),
      glyph: RaftGlyph.users,
    ),
  if (workspace.can('viewMachines'))
    RailBuiltIn.computers: RaftRailDestination(
      id: 'computers',
      label: tr('Computers'),
      glyph: RaftGlyph.monitor,
      attention: computerAttentionDotFor(workspace),
    ),
  if (workspace.canVisitSection('apps'))
    RailBuiltIn.apps: RaftRailDestination(
      id: 'apps',
      label: tr('Apps'),
      glyph: RaftGlyph.blocks,
      attention: AppPermissionUpdates.of(workspace).summary.needsAdminReview,
    ),
};

/// A Guest's Saved list, the rail entry it has in place of the sidebar's
/// Saved row (Web LeftRail `guestSaved`): after the places, not one of them.
const guestSavedRailId = 'saved';

/// The rail's destinations: Search, then the person's places in their
/// order when [places] is given (rail_places_v0 on), else Raft's own in
/// their default order; a Guest's Saved last, labelled [savedLabel] (Web
/// `layout.sidebar.saved`, through raftTextKeyed).
List<RaftRailDestination> workspaceRailDestinations(
  WorkspaceController workspace, {
  required String Function(String) tr,
  required String savedLabel,
  required bool desktopFrame,
  required bool chatAttention,
  required bool activityAttention,
  RailPlacesView? places,
}) {
  final builtIns = workspaceRailBuiltIns(
    workspace,
    tr: tr,
    desktopFrame: desktopFrame,
    chatAttention: chatAttention,
    activityAttention: activityAttention,
  );
  return [
    if (places == null)
      ...builtIns.values
    else
      ...railPlaceDestinations(
        places,
        fixed: [?builtIns[RailBuiltIn.search]],
        builtIns: builtIns,
      ),
    if (workspace.server?.string('role') == 'guest')
      RaftRailDestination(
        id: guestSavedRailId,
        label: savedLabel,
        glyph: RaftGlyph.bookmark,
      ),
  ];
}
