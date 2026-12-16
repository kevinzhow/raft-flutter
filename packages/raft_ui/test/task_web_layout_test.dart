import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

import 'task_typography_test.dart' show loadTaskFonts;

void main() {
  testWidgets('task card matches Web body type and keeps status activation', (
    tester,
  ) async {
    await loadTaskFonts(tester);
    final theme = raftTheme(pack: packForThemeId(raftThemePackId));
    var opened = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 358,
              child: RaftTaskCard(
                title: 'Align the tabbar capture crops',
                number: '214',
                status: 'todo',
                channel: 'design',
                description: 'Both providers must agree.',
                onTap: () => opened++,
              ),
            ),
          ),
        ),
      ),
    );
    // Web v1.21.23 TaskCardTitle: text-body (16/24), weight 600.
    final title = tester.widget<Text>(
      find.text('Align the tabbar capture crops'),
    );
    expect(title.style!.fontSize, 16);
    expect(title.style!.height, 1.5);
    expect(title.style!.fontWeight, FontWeight.w600);
    await tester.tap(find.text('Align the tabbar capture crops'));
    expect(opened, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
