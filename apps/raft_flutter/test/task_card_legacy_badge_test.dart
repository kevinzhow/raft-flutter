import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  // Web TaskCard: `TaskCardLegacy` ("Legacy", task.badge.legacy) follows the
  // number of a pre-thread task and appears on no other card. The card is
  // asked for directly: the workspace Tasks page builds it through the new
  // page's board and list now (tasks_page_test), and a channel's tasks list
  // builds the same card.
  testWidgets('only a pre-thread task card carries the Legacy badge', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 360,
              child: Column(
                children: [
                  for (final task in [
                    (number: '2', legacy: true),
                    (number: '3', legacy: false),
                  ])
                    RaftTaskCard(
                      key: ValueKey('card-${task.number}'),
                      title: 'Task ${task.number}',
                      number: task.number,
                      status: 'todo',
                      legacy: task.legacy,
                      onTap: () {},
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final badge = find.text('Legacy');
    expect(badge, findsOneWidget);
    final card = find.ancestor(of: badge, matching: find.byType(RaftTaskCard));
    expect(
      find.descendant(of: card, matching: find.text('#2')),
      findsOneWidget,
    );
    expect(find.text('LEGACY'), findsNothing);
  });
}
