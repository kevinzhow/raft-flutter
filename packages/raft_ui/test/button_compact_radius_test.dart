import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  for (final platform in [TargetPlatform.linux, TargetPlatform.android]) {
    testWidgets('compact keeps recipe radius $platform', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(
            pack: packForThemeId(raftThemePackId),
          ).copyWith(platform: platform),
          home: Scaffold(
            body: Center(
              child: RaftButton(
                label: 'Compact',
                uiSize: RaftButtonSize.compact,
                onPressed: () {},
              ),
            ),
          ),
        ),
      );
      final decorations = tester
          .widgetList<DecoratedBox>(
            find.descendant(
              of: find.byType(RaftButton),
              matching: find.byType(DecoratedBox),
            ),
          )
          .map((w) => w.decoration)
          .whereType<BoxDecoration>()
          .where((d) => d.borderRadius != null);
      expect(decorations, isNotEmpty);
      expect(
        decorations.first.borderRadius,
        BorderRadius.circular(platform == TargetPlatform.android ? 6 : 4),
      );
    });
  }
}
