import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_tab_strip.dart';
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
  testWidgets(
    'a tab Escape handler that closes its tab selects right, then left',
    (t) async {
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
    },
  );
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
  for (final language in ['en', 'zh']) {
    testWidgets('shell control tooltips localized $language', (t) async {
      final r = router();
      final id = r.panes.open('channel:a', task('a'));
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('zh')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: WorkspaceShell(
            router: r,
            enabled: true,
            label: (_) => 'Task',
            content: (_, state) => const Text('body'),
            child: const Text('legacy'),
          ),
        ),
      );
      expect(find.byTooltip(language == 'zh' ? '关闭' : 'Close'), findsOneWidget);
      await t.tap(find.byTooltip(language == 'zh' ? '最大化' : 'Maximize'));
      await t.pump();
      expect(
        find.byTooltip(language == 'zh' ? '恢复' : 'Restore'),
        findsOneWidget,
      );
      await t.tap(find.byKey(ValueKey('shell-close-$id')));
      await t.pump();
      expect(r.panes.tabs, isEmpty);
    });
  }
  testWidgets('single pane maximize covers conversation and restores', (
    t,
  ) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final r = router();
    r.panes.open('channel:a', task('a'));
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          keepConversation: true,
          label: (_) => 'Task',
          content: (_, state) => const Text('body'),
          child: const Text('conversation'),
        ),
      ),
    );
    await t.tap(find.byTooltip('Maximize'));
    await t.pump();
    expect(find.text('conversation'), findsNothing);
    expect(t.getSize(find.text('body')).width, 1280);
    await t.tap(find.byTooltip('Restore'));
    await t.pump();
    expect(find.text('conversation'), findsOneWidget);
  });
  testWidgets('stale maximize callback ignores missing anchor', (t) async {
    final r = router();
    r.panes.open('channel:a', task('a'));
    await t.pumpWidget(host(r));
    final button = t.widget<RaftButton>(
      find.byKey(
        ValueKey(
          'shell-maximize-${r.panes.paneOf(r.panes.tabs.keys.single)!.id}',
        ),
      ),
    );
    r.anchor = null;
    expect(() => button.onPressed!(), returnsNormally);
  });
  // Web v1.71.2 workspaceShellState.test.ts (routeOpen a3/a4/a5): opening a
  // tab never moves the focused pane, so the next conversation open still
  // lands in the pane the user focused (PR #984 R1 B2).
  test('opening a tab elsewhere keeps the focused pane', () {
    final r = router()..registered = true;
    final a = r.panes.open('channel:a', task('a'));
    final b = r.panes.open('channel:a', task('b'));
    r.panes.move(b, PaneDrop.split('right', of: r.panes.paneOf(a)!.id));
    final other = r.panes.paneOf(b)!.id;
    r.panes.focus('channel:a', other);
    r.openInShell(task('c'), const OpenOptions(source: OpenSource.panel));
    final c = r.panes.tabs.keys.last;
    expect(r.panes.paneOf(c)!.id, isNot(other));
    expect(r.panes.entry('channel:a').focused, other);
    r.openInShell(task('d'), options);
    expect(r.panes.paneOf(r.panes.tabs.keys.last)!.id, other);
    // Reopening an existing tab in front does not move the focus either.
    r.openInShell(task('c'), options);
    expect(r.panes.entry('channel:a').focused, other);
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
  // PR #983 R1 B1: closing a tab while the More menu is open takes its row
  // away (no empty row left to tap into a missing pane).
  testWidgets('More menu drops a tab closed while it is open', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final r = router();
    final ids = [
      for (var i = 0; i < 10; i++) r.panes.open('channel:a', task('t$i')),
    ];
    await t.pumpWidget(host(r));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('shell-more-tabs')));
    await t.pumpAndSettle();
    final menu = find.byKey(const ValueKey('shell-more-tabs-menu'));
    final rows = find.descendant(of: menu, matching: find.byType(RaftMenuItem));
    expect(
      find.descendant(of: menu, matching: find.text('t0')),
      findsOneWidget,
    );
    r.panes.close(ids.first);
    r.onChanged?.call(true);
    // One frame: the strip re-measures only after it (Martin's repro).
    await t.pump();
    // Every row still names an open tab: none is empty, none is t0.
    final open = {
      for (final tab in r.panes.tabs.values) tab.ref.fields['taskId'],
    };
    for (var i = 0; i < rows.evaluate().length; i++) {
      final text = t
          .widgetList<RichText>(
            find.descendant(of: rows.at(i), matching: find.byType(RichText)),
          )
          .map((w) => w.text.toPlainText())
          .join()
          .trim();
      expect(open, contains(text), reason: 'row $i: "$text"');
    }
    expect(t.takeException(), isNull);
  });

  // PR #983 R1 B2: the More button goes away again when the window widens
  // to where every tab fits without it (Web fit-tabs counts its width).
  testWidgets('More button leaves when the strip widens again', (t) async {
    t.view.physicalSize = const Size(2400, 600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    double width = 2000;
    late StateSetter resize;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Material(
          child: StatefulBuilder(
            builder: (context, set) {
              resize = set;
              return Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: width,
                  child: WorkspaceTabStrip(
                    ids: const ['a', 'b'],
                    selected: 'a',
                    label: (id) => 'A fairly long tab title $id',
                    select: (_) {},
                    close: (_) {},
                    moves: (_, _) => const [],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    final more = find.byKey(const ValueKey('shell-more-tabs'));
    expect(more, findsNothing);
    final left = t.getTopLeft(find.byType(WorkspaceTabStrip)).dx;
    final fits =
        t.getTopRight(find.byKey(const ValueKey('shell-close-b'))).dx -
        left +
        1;
    resize(() => width = fits - 40);
    await t.pumpAndSettle();
    expect(more, findsOneWidget);
    resize(() => width = fits);
    await t.pumpAndSettle();
    expect(more, findsNothing);
  });

  // PR #983 R1 B3: Escape pressed in the conversation beside the panes is
  // not a pane's Escape (Web escapeTab: focus in no pane, no tab).
  testWidgets('Escape in the conversation does not reach a pane', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final r = router();
    final calls = <String>[];
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          keepConversation: true,
          label: (_) => 'Task',
          escape: (id) {
            calls.add(id);
            return true;
          },
          content: (_, state) => const Material(child: Text('task body')),
          child: const Material(
            child: TextField(key: ValueKey('conversation-input')),
          ),
        ),
      ),
    );
    r.openInShell(task('a'), options);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('conversation-input')));
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pump();
    expect(calls, isEmpty);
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
