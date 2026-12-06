// Web PropertyRow (`flex min-w-0 items-center gap-2`, DescriptionTerm
// `shrink-0`): beside its term a value keeps a readable width. When the line
// is too tight for that (a phone at larger text, a narrow pane), the value
// goes under its term instead of being crushed into a column or pushed past
// the edge.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _label = '128 replies';
final _earlier = find.byKey(
  const ValueKey('task-modal-earlier-discussion-open'),
  skipOffstage: false,
);

Future<void> _mount(
  WidgetTester t, {
  required double width,
  required double scale,
}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = Size(width, 800);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => RaftTextScaling(child: child!),
      home: RaftDensityScope(
        density: RaftDensity.touch,
        child: Scaffold(
          body: RaftTaskSurface(
            conversation: RaftTaskConversation(
              ref: '#general:#8',
              onViewInChannel: () {},
              createdAt: 'Oct 10, 2026, 09:00',
              earlierDiscussion: (label: _label, onOpen: () {}),
            ),
            task: const {
              'id': 't1',
              'taskNumber': 8,
              'channelName': 'general',
              'title': 'Review the release',
              'status': 'in_progress',
              'claimedByType': 'user',
              'claimedById': 'u1',
              'createdByName': 'Alice',
            },
            history: const [],
            assignees: const [],
            legacy: false,
            loading: false,
            historyLoading: false,
            busy: false,
            canStatus: true,
            canAssign: false,
            canCleanupDelete: false,
            statusOptions: raftTaskStatuses,
            displayNameFor: (_, _) => 'Dana',
            onClose: () {},
            onRetry: () async {},
            onLoadAssignees: () async {},
            onUpdate: (field, value) async {},
            formatTime: (_) => 'Oct 10, 2026, 09:00',
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

void main() {
  for (final (width, scale) in const [
    (360.0, 1.0),
    (360.0, 1.3),
    (360.0, 3.1),
    (280.0, 1.0),
  ]) {
    testWidgets('Earlier discussion reads on one line inside '
        '${width.toInt()}x800 (text x$scale)', (t) async {
      await _mount(t, width: width, scale: scale);
      expect(t.takeException(), isNull);
      final link = t.getRect(_earlier);
      expect(link.left, greaterThanOrEqualTo(0));
      expect(link.right, lessThanOrEqualTo(width + .5));
      final label = t.renderObject<RenderParagraph>(
        find.descendant(
          of: _earlier,
          matching: find.text(_label, skipOffstage: false),
        ),
      );
      final term = t.getRect(
        find.text('Earlier discussion', skipOffstage: false),
      );
      // Beside the term the whole label has its width; a label too long for
      // the line has the line to itself, under its term.
      final oneLine =
          label.size.width >= label.getMaxIntrinsicWidth(double.infinity) - .5;
      expect(oneLine || link.top >= term.bottom, isTrue);
    });
  }
}
