import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

void main() {
  test('the top strip fits only with its 16px air on both sides', () {
    expect(
      RaftWorkspaceTopBar.decorLeft(actionsLeft: 800, searchRight: 500),
      800 - 16 - 190,
    );
    // 200px between the field and the actions: short of 190 + 32.
    expect(
      RaftWorkspaceTopBar.decorLeft(actionsLeft: 700, searchRight: 500),
      isNull,
    );
  });

  testWidgets('the top bar draws the decor 16px left of the trailing actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const decor = SizedBox(
      key: Key('top-decor'),
      width: 190,
      height: 48,
      child: ColoredBox(color: Color(0xFF112233)),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: Column(
            children: [
              RaftWorkspaceTopBar(
                workspace: const SizedBox(width: 80, height: 32),
                onSearch: () {},
                trailing: const [SizedBox(width: 40, height: 32)],
                decor: decor,
              ),
            ],
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byType(RaftWorkspaceTopBar));
    final strip = tester.getRect(find.byKey(const Key('top-decor')));
    expect(strip.width, 190);
    // The trailing action ends at the bar's right padding; the strip sits
    // 16px left of the action row's left edge.
    expect(bar.right - strip.right, greaterThan(16));
    expect(strip.center.dy, closeTo(bar.center.dy, 1));
  });

  testWidgets('the rail lays the decor at the bottom of its items area', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: SizedBox(
            width: 56,
            height: 600,
            child: RaftWorkspaceRail(
              destinations: const [],
              selected: '',
              onSelected: (_) {},
              workspaceName: 'Raft',
              onWorkspace: () {},
              decor: const SizedBox(
                key: Key('rail-decor'),
                width: 48,
                height: 112,
                child: ColoredBox(color: Color(0xFF112233)),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('rail-decor')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('rail-decor'))),
      const Size(48, 112),
    );
    // Below the header (48) the strip sits above the footer air at the
    // bottom of the rail's item area.
    final strip = tester.getRect(find.byKey(const Key('rail-decor')));
    expect(strip.bottom, greaterThan(500));
  });
}
