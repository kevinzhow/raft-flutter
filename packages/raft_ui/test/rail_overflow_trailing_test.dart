// RaftRailOverflow.trailingCount (Web RailPlacesNav `trailingCount`): the
// last destinations always show after the places that fit, before More, and
// never go into More.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

List<String>? _hidden;

Future<void> _mount(WidgetTester t, {required int trailing}) async {
  t.view.physicalSize = const Size(800, 360);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  _hidden = null;
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(dark: false),
      home: Scaffold(
        body: Row(
          children: [
            RaftWorkspaceRail(
              destinations: [
                for (var i = 0; i < 12; i++)
                  RaftRailDestination(
                    id: 'place$i',
                    label: 'Place $i',
                    glyph: RaftGlyph.circle,
                  ),
                const RaftRailDestination(
                  id: 'last',
                  label: 'Last',
                  glyph: RaftGlyph.bookmark,
                ),
              ],
              selected: 'place0',
              onSelected: (_) {},
              workspaceName: 'Fixture',
              onWorkspace: () {},
              overflow: RaftRailOverflow(
                fixedCount: 1,
                trailingCount: trailing,
                more: (hidden) {
                  _hidden = [for (final d in hidden) d.id];
                  return const SizedBox.square(
                    key: Key('rail-more'),
                    dimension: 36,
                  );
                },
              ),
            ),
            const Expanded(child: SizedBox()),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets('without a trailing destination the last one overflows', (
    t,
  ) async {
    await _mount(t, trailing: 0);
    expect(_hidden, contains('last'));
    expect(find.byKey(const ValueKey('rail-last')), findsNothing);
  });

  testWidgets('a trailing destination always shows, after the places', (
    t,
  ) async {
    await _mount(t, trailing: 1);
    expect(_hidden, isNotEmpty);
    expect(_hidden, isNot(contains('last')));
    final last = find.byKey(const ValueKey('rail-last'));
    expect(last, findsOneWidget);
    expect(find.byKey(const ValueKey('rail-place0')), findsOneWidget);
    // The places that fit come before it; the first hidden one is gone.
    final shown = [
      for (var i = 0; i < 12; i++)
        if (find.byKey(ValueKey('rail-place$i')).evaluate().isNotEmpty) i,
    ];
    expect(shown, isNotEmpty);
    expect(
      t.getTopLeft(last).dy,
      greaterThan(
        t.getTopLeft(find.byKey(ValueKey('rail-place${shown.last}'))).dy,
      ),
    );
    expect(_hidden!.first, 'place${shown.last + 1}');
    expect(t.takeException(), isNull);
  });
}
