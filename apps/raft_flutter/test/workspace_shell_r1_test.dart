import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_tab_strip.dart';

Future<void> key(
  WidgetTester t,
  LogicalKeyboardKey key, {
  bool ctrl = false,
  bool shift = false,
}) async {
  if (ctrl) await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
  await t.sendKeyEvent(key);
  if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
  if (ctrl) await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await t.pumpAndSettle();
}

void main() {
  for (final outside in [false, true]) {
    testWidgets('B1 last close reopen outside=$outside', (t) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final r = OpenObjectRouter(m)
        ..anchor = 'channel:a'
        ..enabled = true;
      final id = m.open(r.anchor!, ObjectRef('task', {'taskId': 'a'}));
      final sidebar = FocusNode(debugLabel: 'sidebar');
      addTearDown(sidebar.dispose);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: Row(
            children: [
              Focus(focusNode: sidebar, child: const Text('sidebar')),
              Expanded(
                child: WorkspaceShell(
                  router: r,
                  enabled: true,
                  label: (tab) => tab.id,
                  content: (_, state) => Text('body-${state.tab.id}'),
                  child: const Text('conversation'),
                ),
              ),
            ],
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(id));
      await t.pumpAndSettle();
      if (outside) {
        sidebar.requestFocus();
        await t.pump();
      }
      await key(t, LogicalKeyboardKey.keyW, ctrl: true);
      expect(m.tabs, isEmpty);
      expect(t.takeException(), isNull);
      await key(t, LogicalKeyboardKey.keyT, ctrl: true, shift: true);
      expect(m.tabs.containsKey(id), true);
      expect(t.takeException(), isNull);
      sidebar.requestFocus();
      await t.pump();
      await key(t, LogicalKeyboardKey.enter, ctrl: true);
      expect(m.entry(r.anchor!).maximized, isNull);
      await key(t, LogicalKeyboardKey.f6);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'shell-$id');
      sidebar.requestFocus();
      await t.pump();
      await key(t, LogicalKeyboardKey.keyT, ctrl: true);
      final added = m.tabs.keys.last;
      sidebar.requestFocus();
      await t.pump();
      await key(t, LogicalKeyboardKey.tab, ctrl: true);
      expect(m.paneOf(id)!.front, id);
      await key(t, LogicalKeyboardKey.tab, ctrl: true, shift: true);
      expect(m.paneOf(id)!.front, added);
      await key(t, LogicalKeyboardKey.f6, shift: true);
      expect(FocusManager.instance.primaryFocus?.debugLabel, 'shell-$added');
    });
  }
  testWidgets('B3 dark F6 preserves strips and token alpha', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = WorkspacePanes(workspaceObjectModules());
    final r = OpenObjectRouter(m)
      ..anchor = 'channel:a'
      ..enabled = true;
    final a = m.open(r.anchor!, ObjectRef('task', {'taskId': 'a'}));
    final b = m.open(r.anchor!, ObjectRef('task', {'taskId': 'b'}));
    m.move(b, PaneDrop.split('right', of: m.paneOf(a)!.id));
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(dark: true).copyWith(platform: TargetPlatform.linux),
        home: WorkspaceShell(
          router: r,
          enabled: true,
          label: (tab) => tab.id,
          content: (_, state) => Text('body-${state.tab.id}'),
          child: const Text('conversation'),
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text(a));
    await t.pumpAndSettle();
    final strips = t.stateList(find.byType(WorkspaceTabStrip)).toList();
    await t.sendKeyEvent(LogicalKeyboardKey.f6);
    await t.pump();
    final mark = find.byKey(ValueKey('shell-located-${m.paneOf(b)!.id}'));
    final base = RaftTokens.of(t.element(mark)).ui['info-soft'];
    expect(t.widget<ColoredBox>(mark).color.a, closeTo(base.a, .001));
    final after = t.stateList(find.byType(WorkspaceTabStrip)).toList();
    for (var i = 0; i < strips.length; i++) {
      expect(after[i], same(strips[i]));
    }
    await t.pumpAndSettle();
  });
  for (final reopen in [false, true]) {
    testWidgets('B4 conversation focus reopen=$reopen', (t) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final r = OpenObjectRouter(m)
        ..anchor = 'channel:a'
        ..enabled = true;
      final a = m.open(r.anchor!, ObjectRef('task', {'taskId': 'a'}));
      final b = m.open(r.anchor!, ObjectRef('task', {'taskId': 'b'}));
      m.move(b, PaneDrop.split('right', of: m.paneOf(a)!.id));
      m.focus(r.anchor!, m.paneOf(a)!.id);
      m.focus(r.anchor!, null);
      var saves = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            keepConversation: true,
            onSave: () => saves++,
            label: (tab) => tab.id,
            content: (_, state) => Text('body-${state.tab.id}'),
            child: const Material(child: TextField()),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField));
      final before = FocusManager.instance.primaryFocus;
      await key(t, LogicalKeyboardKey.keyT, ctrl: true, shift: reopen);
      if (reopen) {
        expect(FocusManager.instance.primaryFocus, same(before));
        expect(saves, 0);
      } else {
        expect(m.entry(r.anchor!).focused, m.paneOf(m.tabs.keys.last)!.id);
        expect(
          FocusManager.instance.primaryFocus?.debugLabel,
          'shell-${m.tabs.keys.last}',
        );
      }
    });
  }
  for (final command in [
    'close',
    'new',
    'next',
    'previous-pane',
    'maximize',
    'maximize-button',
  ]) {
    testWidgets('B2 merged owner $command', (t) async {
      t.view.physicalSize = const Size(639, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final r = OpenObjectRouter(m)
        ..anchor = 'channel:a'
        ..enabled = true;
      final ids = <String>[];
      for (var i = 0; i < 4; i++) {
        final id = m.open(r.anchor!, ObjectRef('task', {'taskId': '$i'}));
        if (ids.isNotEmpty) {
          m.move(id, PaneDrop.split('right', of: m.paneOf(ids.last)!.id));
        }
        ids.add(id);
      }
      m.front(ids.last);
      m.focus(r.anchor!, m.paneOf(ids.last)!.id);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            label: (tab) => tab.id,
            content: (_, state) => Text('body-${state.tab.id}'),
            child: const Text('conversation'),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text(ids.last).hitTestable());
      await t.pumpAndSettle();
      m.front(ids.last);
      r.onChanged?.call(false);
      await t.pumpAndSettle();
      // Preserve an owner id as in a squeeze after focus was established.
      m.focus(r.anchor!, m.paneOf(ids.last)!.id);
      final host = m.paneOf(ids[2])!.id;
      if (command == 'previous-pane') {
        await key(t, LogicalKeyboardKey.f6, shift: true);
        expect(m.entry(r.anchor!).focused, m.paneOf(ids[1])!.id);
      } else if (command.startsWith('maximize')) {
        final owner = m.paneOf(ids.last)!.id;
        if (command == 'maximize') {
          await key(t, LogicalKeyboardKey.enter, ctrl: true);
        } else {
          await t.tap(find.byKey(ValueKey('shell-maximize-$host')));
          await t.pumpAndSettle();
        }
        expect(m.entry(r.anchor!).maximized, owner);
        expect(find.text('body-${ids.last}').hitTestable(), findsOneWidget);
      } else if (command == 'close') {
        await key(t, LogicalKeyboardKey.keyW, ctrl: true);
        expect(m.tabs.containsKey(ids.last), false);
        expect(m.tabs.containsKey(ids.first), true);
      } else if (command == 'new') {
        await key(t, LogicalKeyboardKey.keyT, ctrl: true);
        expect(m.paneOf(m.tabs.keys.last)!.id, host);
      } else {
        await key(t, LogicalKeyboardKey.tab, ctrl: true);
        expect(m.paneOf(ids[2])!.front, ids[2]);
        expect(find.text('body-${ids[2]}').hitTestable(), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
}
