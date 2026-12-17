import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/workspace_pane_axis.dart';
import 'package:raft_ui/raft_ui.dart';

/// PR #987 R1 (Martin): seam cascade, short columns, tight conversation
/// squeeze and the row-seam cursor. The harness feeds resizes back in, as
/// the shell does through the panes model.
class _Axis extends StatefulWidget {
  const _Axis({
    required this.axis,
    required this.ids,
    this.saved = const {},
    this.fixed = const {},
  });
  final Axis axis;
  final List<String> ids;
  final Map<String, double> saved, fixed;
  @override
  State<_Axis> createState() => _AxisState();
}

class _AxisState extends State<_Axis> {
  late Map<String, double> saved = {...widget.saved};
  @override
  Widget build(BuildContext context) => WorkspacePaneAxis(
    axis: widget.axis,
    ids: widget.ids,
    saved: saved,
    fixed: widget.fixed,
    label: 'Resize',
    onResize: (next) => setState(() => saved = {...saved, ...next}),
    children: [
      for (final id in widget.ids) SizedBox.expand(key: ValueKey('cell-$id')),
    ],
  );
}

Future<void> _pumpAxis(WidgetTester t, Size size, _Axis axis) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Material(child: axis),
    ),
  );
  await t.pump();
}

double _extent(WidgetTester t, String id, Axis axis) {
  final size = t.getSize(find.byKey(ValueKey('cell-$id')));
  return axis == Axis.horizontal ? size.width : size.height;
}

void main() {
  testWidgets('B1 a left drag on seam 2 cascades once, not repeatedly', (
    t,
  ) async {
    await _pumpAxis(
      t,
      const Size(1280, 800),
      const _Axis(
        axis: Axis.horizontal,
        ids: ['conversation', 'a', 'b'],
        saved: {'conversation': 580, 'a': 300, 'b': 400},
      ),
    );
    final seam = find.byKey(const ValueKey('shell-column-seam-2'));
    final gesture = await t.startGesture(t.getCenter(seam));
    for (var i = 0; i < 18; i++) {
      await gesture.moveBy(const Offset(-10, 0));
      await t.pump();
    }
    await gesture.up();
    // Let the seam's double-tap window close.
    await t.pump(const Duration(milliseconds: 500));
    expect(_extent(t, 'conversation', Axis.horizontal), closeTo(540, 1));
    expect(_extent(t, 'a', Axis.horizontal), closeTo(160, 1));
    expect(_extent(t, 'b', Axis.horizontal), closeTo(580, 1));
  });

  testWidgets('B2 a column shorter than the row minimum does not throw', (
    t,
  ) async {
    await _pumpAxis(
      t,
      const Size(1280, 180),
      const _Axis(axis: Axis.vertical, ids: ['p1']),
    );
    expect(t.takeException(), isNull);
    expect(_extent(t, 'p1', Axis.vertical), closeTo(180, 1));
  });

  testWidgets('B2 folded bars taller than the column fit without overflow', (
    t,
  ) async {
    await _pumpAxis(
      t,
      const Size(1280, 220),
      const _Axis(
        axis: Axis.vertical,
        ids: ['f1', 'f2', 'f3', 'f4', 'p1'],
        fixed: {'f1': 56, 'f2': 56, 'f3': 56, 'f4': 56},
      ),
    );
    expect(t.takeException(), isNull);
    expect(_extent(t, 'p1', Axis.vertical), greaterThanOrEqualTo(0));
  });

  testWidgets('B3 a tight squeeze keeps the conversation visible', (t) async {
    await _pumpAxis(
      t,
      const Size(767, 800),
      const _Axis(axis: Axis.horizontal, ids: ['conversation', 'a', 'b', 'c']),
    );
    expect(t.takeException(), isNull);
    expect(_extent(t, 'conversation', Axis.horizontal), greaterThan(100));
  });

  testWidgets('B4 a row seam shows the row resize cursor', (t) async {
    await _pumpAxis(
      t,
      const Size(1280, 800),
      const _Axis(axis: Axis.vertical, ids: ['p1', 'p2']),
    );
    final regions = t.widgetList<MouseRegion>(
      find.descendant(
        of: find.byKey(const ValueKey('shell-row-seam-1')),
        matching: find.byType(MouseRegion),
      ),
    );
    expect(
      regions.map((r) => r.cursor),
      contains(SystemMouseCursors.resizeRow),
    );
    expect(
      regions.map((r) => r.cursor),
      isNot(contains(SystemMouseCursors.resizeColumn)),
    );
  });
}
