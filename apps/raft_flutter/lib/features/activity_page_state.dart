import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/activity_filter_choice.dart';
import '../data/activity_object_rows.dart';
import '../data/activity_unread_snapshot.dart';
import '../data/workspace_controller.dart';
import 'activity_counts_line.dart';
import 'activity_scope_reload.dart';
import 'activity_shown_rows.dart';
import 'activity_swipe_actions.dart';
import 'activity_to_answer_state.dart';
import 'activity_undo.dart';

/// What one mounted Activity list keeps beside its rows. Held outside the
/// State class (an [Expando] on it) so the resource page's field count does
/// not grow with each Activity facet.
class ActivityPageState {
  ActivityPageState._();
  static final _owners = Expando<ActivityPageState>();
  static ActivityPageState of(Object owner) =>
      _owners[owner] ??= ActivityPageState._();

  /// The header's settled counts (Web `useSettledValue`).
  final counts = ActivityCountsLine();

  /// The object (Artifact) counts of the accepted inbox window.
  ActivityObjectCounts objects = ActivityObjectCounts.none;

  void removeObject(Map row, String filter) {
    objects = objects.afterRead(row, filter, done: true);
  }

  /// Apply the read only to the frontier that opened the viewer. Unread
  /// keeps a display copy, outside the server list and its paging offset.
  List<Map<String, dynamic>> readObject(
    List<Map<String, dynamic>> rows,
    Map row,
    String filter,
    ActivityUnreadSnapshotStore snapshots,
  ) {
    final key = activityObjectKey(row);
    if (key == null) return rows;
    final index = rows.indexWhere(
      (item) =>
          isActivityObjectRow(item) &&
          activityObjectKey(item) == key &&
          item['doneFrontierSeq'] == row['doneFrontierSeq'],
    );
    if (index < 0) return rows;
    final current = rows[index];
    objects = objects.afterRead(current, filter);
    if (isUnreadActivityFilter(filter)) {
      snapshots.noteRead([key]);
      return List.of(rows)..removeAt(index);
    }
    return List.of(rows)..[index] = ActivityUnreadSnapshot.asRead(current);
  }

  final _reload = ActivityScopeReload();
  final toAnswer = ActivityToAnswerState();

  /// Pinned / Saved reload triggers.
  bool needsScopeReload(ActivityFilterChoice choice, WorkspaceController w) =>
      _reload.changed(
        choice: choice,
        pinned: w.sidebarOrder['pinned'],
        savedRevision: w.savedRevision,
      );

  (List<RaftChannel>, List<RaftChannel>)? _loungeSources;
  Map<(String, String), (String, String)> _loungeLinks = const {};

  /// Lounge links can update in a directory reply with identical access facts.
  /// Repaint the existing Activity rows when only those links change.
  bool observeLoungeLinks(List<RaftChannel> channels, List<RaftChannel> dms) {
    final sources = (channels, dms);
    if (_loungeSources == sources) return false;
    _loungeSources = sources;
    final links = {
      for (final channel in channels)
        if (channel.loungeAgentId case final agent?)
          ('channel', channel.id): (channel.id, agent),
      for (final dm in dms)
        if (dm.json case {'peerType': 'agent', 'peerId': final String agent})
          if (dm.lounge case final lounge?)
            ('dm', dm.id): (lounge.channelId, agent),
    };
    if (mapEquals(_loungeLinks, links)) return false;
    _loungeLinks = links;
    return true;
  }

  /// Reconcile this mounted filter when the shared inbox next converges.
  String? omissionView;

  /// 503 `rw_unconfigured`: Activity is unavailable, not failed.
  bool unavailable = false;

  /// The row open under a swipe, and the Done / Unfollow / Mute waiting out
  /// their Undo.
  final open = ActivitySwipeOpen();
  final shown = ActivityShownRows();
  ActivityUndo? undo;

  /// Ends the Activity visit / the phone re-tap registration on dispose.
  VoidCallback? leaveVisit, unregisterRetap;
}

/// What one mounted Saved page keeps beside its rows (held outside the State
/// class for the same reason as [ActivityPageState]).
class SavedPageState {
  SavedPageState._();
  static final _owners = Expando<SavedPageState>();
  static SavedPageState of(Object owner) =>
      _owners[owner] ??= SavedPageState._();

  /// Saved rows behind the plan's history window (`historyHidden.count` of the
  /// first page); the page says how many in a banner.
  int hiddenCount = 0;
  bool refreshing = false;
  int loadFailures = 0;
}
