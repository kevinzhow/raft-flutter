import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

/// Web `EditedMarker`: "(edited)" sits right after the header's time, and
/// pointing at it says when. The header keeps its clock at the end and never
/// shrinks it, so the marker travels with it.
void main() {
  Widget tile({bool coarsePointer = false}) => MaterialApp(
    theme: raftTheme(),
    home: Scaffold(
      body: Align(
        alignment: Alignment.topLeft,
        child: RaftTooltipProvider(
          delay: const Duration(milliseconds: 600),
          child: RaftMessageTile(
            author: 'Alice',
            timestamp: '16:48',
            timestampTooltip: 'Oct 15, 2026, 16:48',
            editedLabel: '(edited)',
            editedTooltip: 'Edited Oct 15, 2026, 17:02',
            content: 'A body its author fixed',
            coarsePointer: coarsePointer,
          ),
        ),
      ),
    ),
  );

  testWidgets('the marker follows the time on the same header line', (t) async {
    await t.pumpWidget(tile());
    final clock = t.getRect(find.text('16:48'));
    final marker = t.getRect(find.text('(edited)'));
    expect(marker.left, greaterThanOrEqualTo(clock.right));
    // One line: the marker shares the clock's baseline band.
    expect(marker.center.dy, closeTo(clock.center.dy, 2));
    // The author keeps the start of the header.
    expect(t.getRect(find.text('Alice')).right, lessThanOrEqualTo(clock.left));
    expect(t.takeException(), isNull);
  });

  testWidgets('pointing at the marker says when it was edited', (t) async {
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(2, 400));
    addTearDown(mouse.removePointer);
    await t.pumpWidget(tile());
    expect(find.text('Edited Oct 15, 2026, 17:02'), findsNothing);
    await mouse.moveTo(t.getCenter(find.text('(edited)')));
    await t.pump(const Duration(milliseconds: 601));
    await t.pump(const Duration(milliseconds: 200));
    expect(find.text('Edited Oct 15, 2026, 17:02'), findsOneWidget);
    await mouse.moveTo(const Offset(2, 400));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });

  testWidgets('a row without the marker keeps the header it had', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: const Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: RaftMessageTile(
              author: 'Alice',
              timestamp: '16:48',
              content: 'A body nobody touched',
            ),
          ),
        ),
      ),
    );
    expect(find.text('(edited)'), findsNothing);
    expect(find.text('16:48'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
