import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  testWidgets('dropdown closes when scrolling clips its trigger out', (
    tester,
  ) async {
    final scroll = ScrollController();
    final menu = RaftMenuController();
    addTearDown(scroll.dispose);
    addTearDown(menu.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              height: 200,
              child: SingleChildScrollView(
                controller: scroll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 50),
                    RaftDropdownMenu(
                      label: 'Actions',
                      controller: menu,
                      entries: [RaftMenuEntry(label: 'Copy', onPressed: () {})],
                    ),
                    const SizedBox(height: 500),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Actions'));
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);

    scroll.jumpTo(52);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsOneWidget);

    scroll.jumpTo(180);
    await tester.pumpAndSettle();
    expect(find.text('Copy'), findsNothing);
    expect(menu.isOpen, isFalse);
  });
}
