// The Artifacts home's sections (Web v1.45 #362, `buildArtifactHomeGroups` in
// packages/web/src/apps/artifacts/artifactHomeDateGroups.ts): the settled
// status filter, "For you", and the date groups.
import 'dart:math' show min;

import 'artifact_dashboard_data.dart';

/// The home's status filter, in Web's order (`ARTIFACT_HOME_STATUS_FILTERS`).
enum ArtifactHomeStatus { unsettled, all, settled }

/// Grid view splits This week or Last week into days at this many rows
/// (`ADAPTIVE_WEEK_SPLIT_THRESHOLD`).
const artifactHomeWeekSplit = 8;

/// What a date group is called. A weekday group carries its day, which the
/// caller writes in the reader's language.
sealed class ArtifactHomeGroupName {
  const ArtifactHomeGroupName();
}

enum ArtifactHomeNamedGroup implements ArtifactHomeGroupName {
  today,
  yesterday,
  thisWeek,
  lastWeek,
  earlier,
}

final class ArtifactHomeWeekday extends ArtifactHomeGroupName {
  const ArtifactHomeWeekday(this.day);

  /// The group's local calendar day.
  final DateTime day;
}

typedef ArtifactHomeDateGroup = ({
  String key,
  ArtifactHomeGroupName name,
  List<ArtifactDashboardRow> rows,
});

class ArtifactHomeGroups {
  const ArtifactHomeGroups({
    required this.settledEnabled,
    required this.status,
    required this.hiddenSettled,
    required this.dimmedSettled,
    required this.visible,
    required this.forYou,
    required this.dateGroups,
    required this.searching,
  });

  final bool settledEnabled, searching;

  /// The filter in force: always [ArtifactHomeStatus.all] without Settled.
  final ArtifactHomeStatus status;
  final int hiddenSettled, dimmedSettled;
  final List<ArtifactDashboardRow> visible, forYou;
  final List<ArtifactHomeDateGroup> dateGroups;
}

bool artifactHasNews(ArtifactDashboardNews news) =>
    news.mentioned || news.updated || news.comments > 0;

bool _settled(ArtifactDashboardRow row) => row.card.settlement?.settled != null;

/// Whether [row] is kept under [status] (`isArtifactVisibleForStatus`): a
/// settled one that mentions the reader or has comments they haven't seen
/// stays under Unsettled.
bool artifactHomeVisible(
  ArtifactDashboardRow row,
  ArtifactHomeStatus status, {
  required bool settledEnabled,
}) {
  if (!settledEnabled || status == ArtifactHomeStatus.all) return true;
  final settled = _settled(row);
  if (status == ArtifactHomeStatus.settled) return settled;
  return !settled || row.news.mentioned || row.news.comments > 0;
}

/// Settled rows stay in their groups, dimmed, under All (`isArtifactDimmed`).
bool artifactHomeDimmed(
  ArtifactDashboardRow row,
  ArtifactHomeStatus status, {
  required bool settledEnabled,
}) => settledEnabled && status == ArtifactHomeStatus.all && _settled(row);

/// Whether a server has Settled at all: a card says `settled` (null or not)
/// only where it does (Web `settledShown`).
bool artifactHomeSettledSupported(Iterable<ArtifactDashboardRow> rows) =>
    rows.any((row) => row.card.settlement != null);

const _dayMs = 86400000;

int _dayIndex(DateTime local) =>
    DateTime.utc(local.year, local.month, local.day).millisecondsSinceEpoch ~/
    _dayMs;

/// Monday-based week (1970-01-01 was a Thursday).
int _mondayWeek(int day) => (day + 3) ~/ 7;

typedef _Placed = ({
  ArtifactDashboardRow row,
  int? day,
  int daysAgo,
  int weekDiff,
});

ArtifactHomeGroups buildArtifactHomeGroups(
  List<ArtifactDashboardRow> rows, {
  required bool grid,
  required ArtifactHomeStatus status,
  required bool searching,
  required bool byOpened,
  required bool settledEnabled,
  required DateTime now,
}) {
  final shownStatus = settledEnabled ? status : ArtifactHomeStatus.all;
  final visible = [
    for (final row in rows)
      if (artifactHomeVisible(row, shownStatus, settledEnabled: settledEnabled))
        row,
  ];
  final hidden = settledEnabled && shownStatus == ArtifactHomeStatus.unsettled
      ? rows.length - visible.length
      : 0;
  final dimmed = visible
      .where(
        (row) => artifactHomeDimmed(
          row,
          shownStatus,
          settledEnabled: settledEnabled,
        ),
      )
      .length;
  ArtifactHomeGroups result(
    List<ArtifactDashboardRow> forYou,
    List<ArtifactHomeDateGroup> groups,
  ) => ArtifactHomeGroups(
    settledEnabled: settledEnabled,
    status: shownStatus,
    hiddenSettled: hidden,
    dimmedSettled: dimmed,
    visible: visible,
    forYou: forYou,
    dateGroups: groups,
    searching: searching,
  );
  if (searching) return result(const [], const []);

  final forYou = [
    for (final row in visible)
      if (artifactHasNews(row.news)) row,
  ];
  final today = _dayIndex(now.toLocal());
  final thisWeekIndex = _mondayWeek(today);
  final placed =
      [
        for (final (index, row) in visible.indexed)
          if (!artifactHasNews(row.news))
            (
              index: index,
              row: row,
              at: byOpened
                  ? row.openedAt ?? row.card.updatedAt
                  : row.card.updatedAt,
            ),
      ]..sort((a, b) {
        final left = a.at, right = b.at;
        if ((left == null) != (right == null)) return left == null ? 1 : -1;
        if (left != null && right != null && left != right) {
          return right.compareTo(left);
        }
        return a.index - b.index;
      });
  final days = <_Placed>[
    for (final entry in placed)
      if (entry.at case final at?)
        // Minor clock skew ahead of now counts as today.
        _place(
          entry.row,
          min(_dayIndex(at.toLocal()), today),
          today,
          thisWeekIndex,
        )
      else
        (row: entry.row, day: null, daysAgo: -1, weekDiff: -1),
  ];

  if (!grid) return result(forYou, _byDay(days));

  final thisWeek = <_Placed>[], lastWeek = <_Placed>[];
  final earlier = <ArtifactDashboardRow>[];
  for (final entry in days) {
    if (entry.day == null || entry.weekDiff >= 2) {
      earlier.add(entry.row);
    } else if (entry.weekDiff == 0) {
      thisWeek.add(entry);
    } else {
      lastWeek.add(entry);
    }
  }
  return result(forYou, [
    if (thisWeek.length >= artifactHomeWeekSplit)
      ..._byDay(thisWeek)
    else if (thisWeek.isNotEmpty)
      (
        key: 'week:this',
        name: ArtifactHomeNamedGroup.thisWeek,
        rows: [for (final entry in thisWeek) entry.row],
      ),
    if (lastWeek.length >= artifactHomeWeekSplit)
      ..._byDay(lastWeek, wholeWeek: true)
    else if (lastWeek.isNotEmpty)
      (
        key: 'week:last',
        name: ArtifactHomeNamedGroup.lastWeek,
        rows: [for (final entry in lastWeek) entry.row],
      ),
    if (earlier.isNotEmpty)
      (key: 'earlier', name: ArtifactHomeNamedGroup.earlier, rows: earlier),
  ]);
}

_Placed _place(ArtifactDashboardRow row, int day, int today, int thisWeek) => (
  row: row,
  day: day,
  daysAgo: today - day,
  weekDiff: thisWeek - _mondayWeek(day),
);

/// Today, Yesterday, a weekday for the rest of the past seven days (of the
/// whole of last week when it is split), and Earlier.
List<ArtifactHomeDateGroup> _byDay(
  List<_Placed> days, {
  bool wholeWeek = false,
}) {
  final groups = <String, ArtifactHomeDateGroup>{};
  for (final entry in days) {
    final day = entry.day;
    final (String key, ArtifactHomeGroupName name) = switch (entry.daysAgo) {
      _ when day == null => ('earlier', ArtifactHomeNamedGroup.earlier),
      0 => ('day:$day', ArtifactHomeNamedGroup.today),
      1 => ('day:$day', ArtifactHomeNamedGroup.yesterday),
      final ago when ago < 7 || wholeWeek => (
        'day:$day',
        ArtifactHomeWeekday(
          DateTime.fromMillisecondsSinceEpoch(day * _dayMs, isUtc: true),
        ),
      ),
      _ => ('earlier', ArtifactHomeNamedGroup.earlier),
    };
    (groups[key] ??= (key: key, name: name, rows: [])).rows.add(entry.row);
  }
  return [...groups.values];
}
