import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/activity_object_rows.dart';

class ActivityCountsLine {
  int _active = 0, _unread = 0;
  bool _started = false, _known = false;

  bool get known => _known;
  int get active => _active;
  int get unread => _unread;

  void settle({
    required bool loaded,
    required int totalCount,
    required ActivityObjectCounts objects,
    required int totalUnread,
    required String filter,
    required int activeUnreadHint,
  }) {
    final active = totalCount + objects.objectCount;
    final unread = totalUnread + objects.unreadForFilter(filter);
    if (!_started) {
      _started = true;
      _active = active;
      _unread = loaded ? unread : activeUnreadHint + objects.objectUnreadCount;
    }
    if (loaded) {
      _active = active;
      _unread = unread;
      _known = true;
    }
  }

  void reset() {
    _active = _unread = 0;
    _started = _known = false;
  }
}

List<InlineSpan> activityCountsSpans(
  BuildContext context,
  ActivityCountsLine line,
) => raftRichText(
  context,
  '<mono>{activeCount}</mono> in progress · <mono>{unreadCount}</mono> unread',
  {
    'mono': (inner) => TextSpan(
      text: inner,
      // ds-allow: only the face changes (Web `font-mono`); size and colour come from the header's own text
      style: TextStyle(fontFamily: RaftTokens.of(context).monoFont),
    ),
  },
  values: {'activeCount': line.active, 'unreadCount': line.unread},
);

Widget activityCountsLine(
  BuildContext context,
  ActivityCountsLine line, {
  TextStyle? style,
}) {
  final text = Text.rich(
    TextSpan(children: activityCountsSpans(context, line)),
    key: const ValueKey('activity-counts-line'),
    style: style,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
  if (line.known) return text;
  return ExcludeSemantics(
    child: Opacity(
      opacity: 0,
      key: const ValueKey('activity-counts-loading'),
      child: text,
    ),
  );
}

String activityCountsString(BuildContext context, ActivityCountsLine line) =>
    line.known
    ? raftFormat(context, '{activeCount} in progress · {unreadCount} unread', {
        'activeCount': line.active,
        'unreadCount': line.unread,
      })
    : ' ';
