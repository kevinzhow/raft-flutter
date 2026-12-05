import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Where a painted row sits inside its viewport, and how tall it is.
typedef PaintedRow = ({double top, double height});

/// Rows the viewport inside [of] paints, by the string value of their
/// `ValueKey` (a list that keys rows by a JSON field makes a
/// `ValueKey<dynamic>`). Offstage keys are searched too: a row whose element is
/// built but whose sliver paints nothing must not count as visible, which is
/// what the overlap test below decides.
Map<String, PaintedRow> paintedRows(
  WidgetTester tester, {
  required Finder of,
  bool Function(String key)? where,
}) {
  final view = tester.renderObject<RenderBox>(
    find
        .descendant(
          of: of,
          matching: find.byWidgetPredicate((widget) => widget is Viewport),
        )
        .first,
  );
  final clip = view.localToGlobal(Offset.zero) & view.size;
  final rows = <String, PaintedRow>{};
  for (final element
      in find
          .byWidgetPredicate(
            (widget) => switch (widget.key) {
              ValueKey(value: final String id) => where == null || where(id),
              _ => false,
            },
            skipOffstage: false,
          )
          .evaluate()) {
    final box = element.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) continue;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    if (!rect.overlaps(clip)) continue;
    rows[(element.widget.key! as ValueKey).value as String] = (
      top: rect.top - clip.top,
      height: rect.height,
    );
  }
  return rows;
}

/// What the reader must keep while a live frame lands.
enum Pinning {
  /// Resting at the latest end: it stays there, so the newest row stays in
  /// view without the reader touching anything.
  end,

  /// Reading above the latest end: the rows under the reader's eyes keep
  /// their pixels, and the offset does not drift.
  rows,
}

/// A list surface this watcher can read. [rows] is sampled once per frame, so
/// it must return the rows actually painted at that moment.
class ListSurface {
  const ListSurface({
    required this.position,
    required this.rows,
    this.endThreshold = 100,
  });

  final ScrollPosition Function() position;
  final Map<String, PaintedRow> Function() rows;

  /// How close to [ScrollPosition.maxScrollExtent] still counts as resting at
  /// the latest end. Chat uses the Web `AT_BOTTOM_THRESHOLD` of 100.
  final double endThreshold;
}

/// Watches a list across live frames and collects every frame that moved the
/// reader. Live frames are the ones a reader never asked for: a message from
/// someone else, a reaction, an edit, a typing line, a read receipt, an idle
/// window trim. None of them may move what the reader is looking at.
///
/// Collect problems across a whole sweep and assert once with
/// [expectSteady], so one run reports every bad frame instead of the first.
class LiveFrameWatch {
  LiveFrameWatch(this.tester, this.surface);

  final WidgetTester tester;
  final ListSurface surface;
  final problems = <String>[];

  /// Lands one live frame and checks every frame it takes to settle.
  ///
  /// [label] names the frame in a failure. [hold] is what the reader must
  /// keep. [frames] is how many 16 ms frames to watch afterwards.
  Future<void> land(
    String label,
    Pinning hold,
    FutureOr<void> Function() frame, {
    int frames = 20,
  }) async {
    final before = surface.rows();
    final startedEmpty = before.isEmpty;
    await frame();
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      _check('$label frame $i', hold, before, startedEmpty);
    }
    await tester.pumpAndSettle();
    _check('$label settled', hold, before, startedEmpty);
  }

  void _check(
    String at,
    Pinning hold,
    Map<String, PaintedRow> before,
    bool startedEmpty,
  ) {
    final rows = surface.rows();
    if (rows.isEmpty && !startedEmpty) {
      problems.add('$at: the viewport paints no rows');
      return;
    }
    final position = surface.position();
    if (!position.hasContentDimensions) return;
    switch (hold) {
      case Pinning.end:
        final gap = position.maxScrollExtent - position.pixels;
        if (gap > surface.endThreshold) {
          problems.add('$at: ${gap.toStringAsFixed(1)}px above the latest end');
        }
      case Pinning.rows:
        final moves = <String, double>{
          for (final MapEntry(key: id, value: row) in rows.entries)
            if (before[id] case final old?
                when (old.height - row.height).abs() <= .5 &&
                    (old.top - row.top).abs() > .5)
              id: row.top - old.top,
        };
        if (moves.isNotEmpty) {
          problems.add(
            '$at: ${moves.map((id, d) => MapEntry(id, d.toStringAsFixed(1)))}',
          );
        }
    }
  }

  void expectSteady() => expect(problems, isEmpty);
}
