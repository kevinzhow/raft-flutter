import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/tab_escape.dart';

void main() {
  OpenObjectRouter router() =>
      OpenObjectRouter(WorkspacePanes(workspaceObjectModules()))
        ..anchor = 'channel:a'
        ..enabled = true;
  ObjectRef task(String id) => ObjectRef('task', {'taskId': id});
  const options = OpenOptions(source: OpenSource.conversation);
  Widget host(OpenObjectRouter r, {bool enabled = true, bool dark = false}) =>
      MaterialApp(
        theme: raftTheme(dark: dark),
        home: WorkspaceShell(
          router: r,
          enabled: enabled,
          label: (tab) => tab.ref.fields['taskId'] as String,
          content: (context, state) => Material(
            child: TextField(
              key: ValueKey('body-${state.tab.ref.fields['taskId']}'),
            ),
          ),
          child: const Text('legacy'),
        ),
      );
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('hidden tabs menu activates and reveals at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final r = router();
      final ids = [
        for (var i = 0; i < 24; i++)
          r.panes.open('channel:a', task('Long workspace task $i')),
      ];
      await t.pumpWidget(host(r));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('shell-more-tabs')), findsOneWidget);
      await t.tap(find.byTooltip('More workspace tabs'));
      await t.pumpAndSettle();
      final menu = find.byKey(const ValueKey('shell-more-tabs-menu'));
      expect(menu, findsOneWidget);
      await t.tap(
        find.descendant(of: menu, matching: find.text('Long workspace task 0')),
      );
      await t.pumpAndSettle();
      expect(r.visible(ids.first), true);
      expect(
        find.byKey(ValueKey('shell-close-${ids.first}')).hitTestable(),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('shell-more-tabs-menu')), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('tab Escape closes right neighbour then last selects left', (
    t,
  ) async {
    final r = router();
    final ids = [
      for (final id in ['a', 'b', 'c']) r.panes.open('channel:a', task(id)),
    ];
    r.panes.front(ids[1]);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          label: (tab) => tab.ref.fields['taskId'] as String,
          escape: (id) {
            r.panes.close(id);
            r.onChanged?.call(true);
            return true;
          },
          content: (_, state) => const Material(child: TextField()),
          child: const Text('legacy'),
        ),
      ),
    );
    await t.pumpAndSettle();
    // Strip focus still targets the pane's front tab, as Web does.
    await t.tap(
      find.ancestor(of: find.text('b'), matching: find.byType(RaftTabButton)),
    );
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(r.panes.tabs.containsKey(ids[1]), false);
    expect(r.visible(ids[2]), true);
    await t.tap(find.byKey(ValueKey('shell-close-${ids[2]}')));
    await t.pumpAndSettle();
    expect(r.visible(ids[0]), true);
  });
  testWidgets('unclaimed Escape preserves active tab', (t) async {
    final r = router();
    r.panes.open('channel:a', task('a'));
    await t.pumpWidget(host(r));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('body-a')));
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(r.panes.tabs.length, 1);
  });
  testWidgets('production shell keeps conversation beside opened content', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final r = router();
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          keepConversation: true,
          label: (_) => 'Task',
          content: (_, state) => const Text('task content'),
          child: const Text('conversation content'),
        ),
      ),
    );
    r.openInShell(task('a'), options);
    await t.pump();
    expect(find.text('conversation content'), findsOneWidget);
    expect(find.text('task content'), findsOneWidget);
  });
  testWidgets('mount, foreground/background, visibility and disposal', (
    t,
  ) async {
    final r = router();
    await t.pumpWidget(host(r));
    await t.pump();
    expect(r.registered, true);
    r.openInShell(task('a'), options);
    await t.pump();
    await t.pump();
    final a = r.panes.tabs.keys.single;
    expect(r.visible(a), true);
    final focused = FocusManager.instance.primaryFocus;
    r.openInShell(
      task('b'),
      const OpenOptions(source: OpenSource.conversation, background: true),
    );
    await t.pump();
    final b = r.panes.tabs.keys.last;
    expect(r.visible(b), false);
    expect(FocusManager.instance.primaryFocus, focused);
    r.openInShell(task('b'), options);
    await t.pump();
    await t.pump();
    expect(r.visible(b), true);
    expect(r.visible(a), false);
    await t.tap(find.byKey(ValueKey('shell-close-$b')));
    await t.pump();
    expect(r.panes.tabs.containsKey(b), false);
    await t.pumpWidget(const SizedBox());
    expect(r.registered, false);
  });
  for (final size in [
    const Size(390, 844),
    const Size(856, 944),
    const Size(1280, 800),
    const Size(1920, 1080),
  ]) {
    testWidgets('resize restores model and maximize Escape at $size', (
      t,
    ) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final r = router();
      final a = r.panes.open('channel:a', task('a'));
      final b = r.panes.open('channel:a', task('b'));
      r.panes.move(b, PaneDrop.split('right', of: r.panes.paneOf(a)!.id));
      await t.pumpWidget(host(r));
      await t.pump();
      final snapshot = r.panes
          .entry('channel:a')
          .panes
          .map((p) => p.id)
          .toList();
      await t.tap(
        find.byKey(ValueKey('shell-maximize-${r.panes.paneOf(b)!.id}')).last,
      );
      await t.pump();
      expect(r.panes.entry('channel:a').maximized, isNotNull);
      await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await t.pump();
      expect(r.panes.entry('channel:a').maximized, null);
      t.view.physicalSize = const Size(300, 220);
      await t.pump();
      t.view.physicalSize = size;
      await t.pump();
      expect(r.panes.entry('channel:a').panes.map((p) => p.id), snapshot);
      expect(t.takeException(), null);
    });
  }
  test('Escape layers run last first and unregister independently', () {
    final layers = TabEscape();
    final calls = <String>[];
    layers.register('a', () {
      calls.add('lower');
      return true;
    });
    final remove = layers.register('a', () {
      calls.add('upper');
      return true;
    });
    expect(layers.run('a'), true);
    expect(calls, ['upper']);
    remove();
    calls.clear();
    expect(layers.run('a'), true);
    expect(calls, ['lower']);
    layers.clear();
    expect(layers.run('a'), false);
  });
  testWidgets('draft survives hidden phone tab and restoration', (t) async {
    final r = router();
    await t.pumpWidget(host(r));
    await t.pump();
    r.openInShell(task('a'), options);
    await t.pump();
    await t.pump();
    await t.enterText(find.byKey(const ValueKey('body-a')), 'draft');
    r.openInShell(task('b'), options);
    await t.pump();
    await t.pump();
    r.openInShell(task('a'), options);
    await t.pump();
    await t.pump();
    expect(find.text('draft'), findsOneWidget);
  });
  for (final dark in [false, true]) {
    for (final size in [
      const Size(390, 844),
      const Size(856, 944),
      const Size(1280, 800),
      const Size(1920, 1080),
    ]) {
      testWidgets('shell fixture capture $dark $size', (t) async {
        if (Platform.environment['RAFT_SHELL_SHOTS'] == null) return;
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final r = router();
        r.panes.open('channel:a', task('Example task'));
        final key = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: RepaintBoundary(
              key: key,
              child: WorkspaceShell(
                router: r,
                enabled: true,
                label: (tab) => 'Example task',
                content: (context, state) => const Material(
                  child: Center(child: Text('Shell test fixture')),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await t.pump();
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = (await t.runAsync(() => boundary.toImage()))!;
        final bytes = await t.runAsync(
          () => image.toByteData(format: ui.ImageByteFormat.png),
        );
        image.dispose();
        await t.runAsync(
          () => File(
            '${Platform.environment['RAFT_SHELL_SHOTS']}/fixture-${dark ? 'dark' : 'light'}-${size.width.toInt()}x${size.height.toInt()}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List()),
        );
      });
    }
  }
  testWidgets('restores before admitting opens, then persists closes', (
    t,
  ) async {
    final storage = MemoryPaneStorage();
    final persistence = PanePersistence(storage, (
      origin: 'fixture',
      principal: 'user',
      server: 'server',
    ));
    final seed = WorkspacePanes(workspaceObjectModules());
    seed.open('channel:a', task('saved'));
    await t.runAsync(() => persistence.save(seed, 'channel:a', at: 1));
    final r = router();
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          persistence: persistence,
          label: (tab) => tab.ref.fields['taskId'] as String,
          content: (context, state) => const Text('saved body'),
          child: const Text('legacy'),
        ),
      ),
    );
    await t.runAsync(() async {});
    await t.pump();
    expect(r.panes.tabs.values.single.ref.fields['taskId'], 'saved');
    final id = r.panes.tabs.keys.single;
    await t.tap(find.byKey(ValueKey('shell-close-$id')));
    await t.pump();
    await t.runAsync(() async {});
    final restored = await t.runAsync(() => persistence.restore(seed.registry));
    expect(restored!.tabs, isEmpty);
  });
  for (final dark in [false, true]) {
    for (final size in [
      const Size(390, 844),
      const Size(856, 944),
      const Size(1280, 800),
      const Size(1920, 1080),
    ]) {
      testWidgets(
        'losing the anchor unregisters until renderable again $size $dark',
        (t) async {
          t.view.physicalSize = size;
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.reset);
          final r = router();
          await t.pumpWidget(host(r, dark: dark));
          await t.pump();
          expect(r.registered, true);
          r.openInShell(task('a'), options);
          await t.pump();
          final id = r.panes.tabs.keys.single;
          expect(r.visible(id), true);

          r.anchor = null;
          await t.pumpWidget(host(r, dark: dark));
          expect(find.text('legacy'), findsOneWidget);
          expect(r.registered, false);
          expect(r.visible(id), false);
          expect(r.onChanged, isNull);

          r.anchor = 'channel:a';
          await t.pumpWidget(host(r, dark: dark));
          await t.pump();
          expect(r.registered, true);
          expect(r.visible(id), true);
          expect(r.openInShell(task('b'), options), true);
          await t.pump();
          expect(find.byKey(const ValueKey('body-b')), findsOneWidget);
        },
      );
    }
  }
  testWidgets('flag off preserves legacy tree and declines opens', (t) async {
    final r = router();
    await t.pumpWidget(host(r, enabled: false));
    expect(find.text('legacy'), findsOneWidget);
    expect(find.byKey(const ValueKey('shell')), findsNothing);
    expect(r.openInShell(task('a'), options), false);
  });

  // PR #982 R1 B5: opening a tab must not dispose or re-create the
  // conversation (scroll position, drafts), on a phone or beside the panes.
  for (final size in [const Size(390, 844), const Size(1280, 800)]) {
    testWidgets('conversation survives the first tab at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      _Probe.inits = _Probe.disposes = 0;
      final r = router();
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            keepConversation: true,
            label: (_) => 'Task',
            content: (_, state) => const Text('task content'),
            child: const _Probe(),
          ),
        ),
      );
      r.openInShell(task('a'), options);
      await t.pump();
      await t.pump();
      expect(find.text('task content'), findsOneWidget);
      r.panes.close(r.panes.tabs.keys.single);
      r.onChanged?.call(true);
      await t.pump();
      expect((_Probe.inits, _Probe.disposes), (1, 0));
    });
  }

  // PR #982 R1 B4: a restored tab of an anchor not visited this session is
  // not mounted (Web mounts only `mounted[anchor]`).
  testWidgets('restored tabs of unvisited anchors stay unmounted', (t) async {
    final built = <String>[];
    final r = router();
    r.panes.open('channel:other', task('elsewhere'));
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          label: (_) => 'Task',
          content: (_, state) {
            built.add(state.tab.ref.fields['taskId'] as String);
            return const SizedBox();
          },
          child: const Text('legacy'),
        ),
      ),
    );
    await t.pump();
    expect(built, isEmpty);
    r.anchor = 'channel:other';
    r.onChanged?.call(true);
    await t.pump();
    expect(built, contains('elsewhere'));
  });
}

class MemoryPaneStorage implements PaneDeviceStorage {
  String? value;
  @override
  Future<String?> read(PaneScope scope) async => value;
  @override
  Future<void> write(PaneScope scope, String record) async {
    value = record;
  }
}

class _Probe extends StatefulWidget {
  const _Probe();
  static int inits = 0, disposes = 0;
  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    _Probe.inits++;
  }

  @override
  void dispose() {
    _Probe.disposes++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Text('conversation');
}
