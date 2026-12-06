// Web TaskChipList / TaskCardRow (compactRow.ts `COMPACT_ROW_BODY`): the title
// group is `min-w-0`, so a long number and a reply count beside a title never
// push the row past its edge. A phone at large text, and a narrow pane, keep
// the number, the reply count and the row inside the screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

const _title = 'Polish the onboarding copy for every first-run screen';

Future<void> _mount(
  WidgetTester t,
  Widget child, {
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
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await t.pump();
}

void _expectInside(WidgetTester t, double width) {
  expect(t.takeException(), isNull);
  for (final f in [
    find.byKey(const ValueKey('message-task-chip-replies')),
    find.textContaining(RegExp(r'^#\d+$')),
  ]) {
    final r = t.getRect(f);
    expect(r.left, greaterThanOrEqualTo(0));
    expect(r.right, lessThanOrEqualTo(width + .5));
  }
}

void main() {
  for (final (width, scale) in const [
    (360.0, 1.0),
    (360.0, 1.3),
    (360.0, 3.1),
    (280.0, 1.0),
  ]) {
    testWidgets('a chip list row with a long number and 128 replies stays '
        'inside ${width.toInt()}x800 (text x$scale)', (t) async {
      await _mount(
        t,
        RaftTaskChipList(
          tasks: const [
            RaftTaskChipRow(
              id: 't1',
              number: 12345,
              title: _title,
              status: 'in_progress',
              replyCount: 128,
              unread: true,
              assigneeName: 'Alexandra Montgomery-Whitfield',
            ),
          ],
          onOpen: (_) {},
        ),
        width: width,
        scale: scale,
      );
      _expectInside(t, width);
    });

    testWidgets('a task card row with a long number and 42 replies stays '
        'inside ${width.toInt()}x800 (text x$scale)', (t) async {
      await _mount(
        t,
        RaftTaskCardRow(
          task: const RaftTaskChipRow(
            id: 't2',
            number: 99999,
            title: _title,
            status: 'todo',
            replyCount: 42,
            assigneeName: 'Alexandra Montgomery-Whitfield',
          ),
          divider: false,
          onOpen: () {},
        ),
        width: width,
        scale: scale,
      );
      _expectInside(t, width);
    });
  }
}
