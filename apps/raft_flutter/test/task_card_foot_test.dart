import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  // Web v1.21.23 TaskCard foot: `mt-2 flex min-w-0 items-center gap-2`, the
  // status chip is the first item (v1.21.12 pushed it to the end with
  // `justify-end`) and its menu is left-aligned (dropdownAlign="left"). The
  // card itself is asked for here: the one page that showed this card through
  // the workspace loader is the new Tasks page now (tasks_page_test), and both
  // it and a channel's tasks build this same card.
  testWidgets('the status chip sits at the start of the card foot', (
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
              child: RaftTaskCard(
                title: 'Task a',
                number: '1',
                status: 'todo',
                channel: 'General',
                onTap: () {},
                onStatus: (_) {},
                statusOptions: raftTaskStatuses,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final card = tester.getRect(find.byType(RaftTaskCard));
    final chip = tester.getRect(find.byType(RaftInlineBadgeEditor));
    expect(chip.left - card.left, lessThan(24));
    expect(card.right - chip.right, greaterThan(card.width / 2));
    expect(
      tester
          .widget<RaftInlineBadgeEditor>(find.byType(RaftInlineBadgeEditor))
          .alignRight,
      isFalse,
    );
  });
}
