import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

import '../../../tool/testing/tap_target_audit.dart';

/// The single touch host above the app (test/flutter_test_config.dart mounts
/// the same one): who gets a touch that lands beside a small control.
void main() {
  final taps = <String>[];
  setUp(taps.clear);

  Widget control(String name, {double size = 12}) => RaftTapTarget(
    child: GestureDetector(
      key: ValueKey(name),
      behavior: HitTestBehavior.opaque,
      onTap: () => taps.add(name),
      child: SizedBox.square(dimension: size),
    ),
  );

  Future<void> pump(
    WidgetTester t,
    Widget child, {
    TargetPlatform platform = TargetPlatform.android,
  }) => t.pumpWidget(
    MaterialApp(
      theme: raftTheme(platform: platform).copyWith(platform: platform),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  Future<List<String>> tapNear(WidgetTester t, String name, Offset by) async {
    taps.clear();
    await t.tapAt(t.getCenter(find.byKey(ValueKey(name))) + by);
    await t.pump(const Duration(milliseconds: 400));
    return [...taps];
  }

  testWidgets('a 12 px control in a 12 px row takes touches 23 px away', (
    t,
  ) async {
    await pump(
      t,
      Row(mainAxisSize: MainAxisSize.min, children: [control('a')]),
    );
    for (final by in const [
      Offset(-23, 0),
      Offset(23, 0),
      Offset(0, -23),
      Offset(0, 23),
    ]) {
      expect(await tapNear(t, 'a', by), ['a'], reason: '$by');
    }
    expect(await tapNear(t, 'a', const Offset(26, 0)), isEmpty);
    expect(tapTargetFindings(t), isEmpty);
  });

  testWidgets('the row around a control gives way to it, only near it', (
    t,
  ) async {
    await pump(
      t,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps.add('row'),
        child: SizedBox(
          width: 300,
          height: 60,
          child: Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 40),
              child: control('close'),
            ),
          ),
        ),
      ),
    );
    expect(await tapNear(t, 'close', const Offset(-20, 0)), ['close']);
    expect(await tapNear(t, 'close', const Offset(20, 20)), ['close']);
    expect(await tapNear(t, 'close', const Offset(-60, 0)), ['row']);
  });

  testWidgets('text of the row under the finger stays with the row', (t) async {
    await pump(
      t,
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => taps.add('row'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            control('author', size: 20),
            const Text('first line of the message'),
            const SizedBox(width: 300),
          ],
        ),
      ),
    );
    // 16 px below the middle of the name, inside its 48 px area.
    expect(await tapNear(t, 'author', const Offset(0, 16)), ['row']);
    expect(await tapNear(t, 'author', const Offset(0, -16)), ['author']);
    expect(await tapNear(t, 'author', const Offset(20, 0)), ['author']);
  });

  testWidgets('between two controls the nearer one wins; boxes are kept', (
    t,
  ) async {
    await pump(
      t,
      Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [control('a', size: 24), control('b', size: 24)],
      ),
    );
    // The gap runs from 12 to 24 px right of the middle of a.
    expect(await tapNear(t, 'a', const Offset(16, 0)), ['a']);
    expect(await tapNear(t, 'a', const Offset(20, 0)), ['b']);
    // Inside b, although a's area is wider than the gap.
    expect(await tapNear(t, 'b', const Offset(-11, 0)), ['b']);
  });

  testWidgets('a scaled-down control keeps a finger-sized area', (t) async {
    await pump(
      t,
      Transform.scale(scale: .5, child: control('small', size: 24)),
    );
    expect(await tapNear(t, 'small', const Offset(0, 22)), ['small']);
  });

  testWidgets('a control hanging over the edge of its parent is reached', (
    t,
  ) async {
    await pump(
      t,
      SizedBox(
        width: 60,
        height: 30,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(right: -8, top: 5, child: control('x', size: 20)),
          ],
        ),
      ),
    );
    expect(await tapNear(t, 'x', const Offset(20, 0)), ['x']);
    expect(await tapNear(t, 'x', const Offset(0, 20)), ['x']);
  });

  testWidgets('a touch past the end of a list never picks its last item', (
    t,
  ) async {
    await pump(
      t,
      SizedBox(
        width: 200,
        height: 60,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            control('first', size: 30),
            for (var i = 0; i < 9; i++) control('$i', size: 30),
          ],
        ),
      ),
    );
    final top = t.getTopLeft(find.byType(ListView));
    await t.tapAt(top + const Offset(100, -4));
    await t.pump(const Duration(milliseconds: 400));
    expect(taps, isEmpty);
    await t.tapAt(top + const Offset(100, 4));
    await t.pump(const Duration(milliseconds: 400));
    expect(taps, ['first']);
  });

  testWidgets('a chip row that scrolls sideways reaches above and below', (
    t,
  ) async {
    await pump(
      t,
      SizedBox(
        width: 200,
        height: 24,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [control('chip', size: 24)]),
        ),
      ),
    );
    expect(await tapNear(t, 'chip', const Offset(0, -20)), ['chip']);
    expect(await tapNear(t, 'chip', const Offset(0, 20)), ['chip']);
  });

  testWidgets('a dialog keeps its barrier: no touch reaches past it', (
    t,
  ) async {
    await pump(t, control('page'));
    showDialog<void>(
      context: t.element(find.byKey(const ValueKey('page'))),
      builder: (_) => const Align(
        alignment: Alignment.topCenter,
        child: SizedBox(width: 100, height: 50, child: Text('dialog')),
      ),
    ).ignore();
    await t.pumpAndSettle();
    expect(find.text('dialog'), findsOneWidget);
    expect(await tapNear(t, 'page', const Offset(15, 0)), isEmpty);
    await t.pumpAndSettle();
    expect(find.text('dialog'), findsNothing);
    expect(await tapNear(t, 'page', const Offset(15, 0)), ['page']);
  });

  testWidgets('a mouse platform keeps the drawn size', (t) async {
    await pump(t, control('a'), platform: TargetPlatform.macOS);
    expect(await tapNear(t, 'a', const Offset(15, 0)), isEmpty);
    expect(await tapNear(t, 'a', Offset.zero), ['a']);
  });

  testWidgets('the audit reports a small control without a touch area', (
    t,
  ) async {
    await pump(
      t,
      GestureDetector(
        onTap: () {},
        behavior: HitTestBehavior.opaque,
        child: const SizedBox.square(dimension: 20),
      ),
    );
    expect(tapTargetFindings(t).single, contains('reaches 20x20'));
  });
}
