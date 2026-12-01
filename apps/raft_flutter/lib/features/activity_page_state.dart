import 'package:flutter/foundation.dart';

import '../data/activity_object_rows.dart';
import 'activity_counts_line.dart';
import 'activity_scope_reload.dart';
import 'activity_shown_rows.dart';
import 'activity_swipe_actions.dart';
import 'activity_undo.dart';

class ActivityPageState {
  ActivityPageState._();
  static final _owners = Expando<ActivityPageState>();
  static ActivityPageState of(Object owner) =>
      _owners[owner] ??= ActivityPageState._();

  final counts = ActivityCountsLine();

  ActivityObjectCounts objects = ActivityObjectCounts.none;

  final reload = ActivityScopeReload();

  bool unavailable = false;

  final open = ActivitySwipeOpen();
  final shown = ActivityShownRows();
  ActivityUndo? undo;

  VoidCallback? leaveVisit, unregisterRetap;
}

class SavedPageState {
  SavedPageState._();
  static final _owners = Expando<SavedPageState>();
  static SavedPageState of(Object owner) =>
      _owners[owner] ??= SavedPageState._();

  int hiddenCount = 0;
  bool refreshing = false;
  int loadFailures = 0;
}
