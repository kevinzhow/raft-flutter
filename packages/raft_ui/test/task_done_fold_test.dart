// Web v1.45 TaskChipList `foldDone` (taskDoneFold.ts, TaskChipList.tsx:252):
// the thread's list keeps the open tasks in their order and folds Done and
// Closed into one "N completed" row after them, opened in place. With every
// task completed, or nothing completed, the list shows every row.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

RaftTaskChipRow _row(
  String id,
  int number,
  String status, {
  String? assignee = 'Alexandra Montgomery-Whitfield',
}) => RaftTaskChipRow(
  id: id,
  number: number,
  title: 'Task $number with a title long enough to need the whole row',
  status: status,
  assigneeName: assignee,
);

final _fold = find.byKey(const ValueKey('message-task-chip-done-fold'));

Future<void> _mount(
  WidgetTester t,
  List<RaftTaskChipRow> tasks, {
  bool foldDone = true,
  double scale = 1,
  List<String>? opened,
}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(360, 800);
  t.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => RaftTextScaling(child: child!),
      home: Scaffold(
        body: SingleChildScrollView(
          child: RaftTaskChipList(
            tasks: tasks,
            foldDone: foldDone,
            onOpen: (row) => opened?.add(row.id),
          ),
        ),
      ),
    ),
  );
  await t.pump();
}

List<int> _shown(WidgetTester t) => [
  for (final e in find.textContaining(RegExp(r'^#\d+$')).evaluate())
    int.parse((e.widget as Text).data!.substring(1)),
];

void main() {
  for (final scale in [1.0, 3.1]) {
    testWidgets('every status with an assignee fits a row (360x800, text '
        'x$scale)', (t) async {
      await _mount(
        t,
        [
          for (final (i, status) in const [
            'backlog',
            'todo',
            'in_progress',
            'in_review',
            'done',
            'closed',
          ].indexed)
            _row(
              '$i',
              20 + i,
              status,
              assignee: i.isEven ? null : 'Alexandra Montgomery-Whitfield',
            ),
        ],
        foldDone: false,
        scale: scale,
      );
      expect(t.takeException(), isNull);
      expect(_shown(t), [20, 21, 22, 23, 24, 25]);
      expect(find.text('In progress'), findsOneWidget);
    });

    testWidgets('Done and Closed fold behind one row after the open tasks '
        '(360x800, text x$scale)', (t) async {
      final opened = <String>[];
      await _mount(
        t,
        [
          _row('a', 11, 'done'),
          _row('b', 12, 'in_progress'),
          _row('c', 13, 'closed'),
          _row('d', 14, 'todo'),
        ],
        scale: scale,
        opened: opened,
      );
      expect(t.takeException(), isNull);
      expect(_shown(t), [12, 14]);
      expect(find.text('2 completed'), findsOneWidget);
      expect(
        t.getSemantics(_fold),
        isSemantics(
          label: '2 completed',
          isButton: true,
          hasExpandedState: true,
          isExpanded: false,
        ),
      );
      await t.tap(_fold);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      expect(_shown(t), [12, 14, 11, 13]);
      expect(t.getSemantics(_fold), isSemantics(isExpanded: true));
      await t.tap(find.text('#13'));
      expect(opened, ['c']);
      await t.tap(_fold);
      await t.pumpAndSettle();
      expect(_shown(t), [12, 14]);
    });
  }

  testWidgets('nothing folds when every task is completed, when none is, '
      'or outside a thread', (t) async {
    await _mount(t, [_row('a', 11, 'done'), _row('b', 12, 'closed')]);
    expect(_fold, findsNothing);
    expect(_shown(t), [11, 12]);
    await _mount(t, [_row('a', 11, 'todo'), _row('b', 12, 'backlog')]);
    expect(_fold, findsNothing);
    expect(_shown(t), [11, 12]);
    await _mount(t, [
      _row('a', 11, 'done'),
      _row('b', 12, 'todo'),
    ], foldDone: false);
    expect(_fold, findsNothing);
    expect(_shown(t), [11, 12]);
  });
}
