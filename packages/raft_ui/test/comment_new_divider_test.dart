// RaftCommentNewDivider: where a comment card's new comments start.
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

Future<void> _mount(
  WidgetTester tester, {
  required double width,
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(400, 300);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(platform: TargetPlatform.linux),
      home: MediaQuery(
        data: MediaQueryData(
          size: const Size(400, 300),
          textScaler: TextScaler.linear(textScale),
        ),
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: const RaftCommentNewDivider(label: '12 new replies'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('it is read as its label', (tester) async {
    final semantics = tester.ensureSemantics();
    await _mount(tester, width: 300);
    expect(find.bySemanticsLabel('12 new replies'), findsOneWidget);
    semantics.dispose();
  });

  for (final scale in [1.0, 3.1]) {
    for (final width in [300.0, 60.0, 16.0, 0.0]) {
      testWidgets('it lays out at $width px wide, text scale $scale', (
        tester,
      ) async {
        await _mount(tester, width: width, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(find.byType(RaftCommentNewDivider)).width, width);
        final flex = tester.renderObject<RenderFlex>(
          find.descendant(
            of: find.byType(RaftCommentNewDivider),
            matching: find.byType(Row),
          ),
        );
        expect(flex.toStringShallow(), isNot(contains('OVERFLOWING')));
      });
    }
  }
}
