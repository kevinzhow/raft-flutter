import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_drag.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';

class DelayedStorage implements PaneDeviceStorage {
  final loaded = Completer<String?>();
  @override
  Future<String?> read(PaneScope scope) => loaded.future;
  @override
  Future<void> write(PaneScope scope, String value) async {}
}

void main() {
  testWidgets('B2 mounted object drags after asynchronous restore', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final storage = DelayedStorage();
    final m = WorkspacePanes(workspaceObjectModules());
    final router = OpenObjectRouter(m)
      ..anchor = 'a'
      ..enabled = true;
    final ref = ObjectRef('task', {'taskId': 'message'});
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: router,
          enabled: true,
          keepConversation: true,
          persistence: PanePersistence(storage, (
            origin: 'test',
            principal: 'p',
            server: 's',
          )),
          label: (_) => 'tab',
          content: (_, _) => const SizedBox(),
          child: WorkspaceDragRegion(
            object: ref,
            child: const Center(child: _InitProbe()),
          ),
        ),
      ),
    );
    await t.pump();
    storage.loaded.complete(null);
    await t.pumpAndSettle();
    final g = await t.startGesture(
      t.getCenter(find.text('source')),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(20, 0));
    await g.up();
    await t.pumpAndSettle();
    expect(router.panes.tabOf('a', m.registry.key(ref)!), isNotNull);
    // The attachment/card under the region keeps its state when the owner
    // (and its Listener) arrives after the restore.
    expect(_InitProbe.inits, 1);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('B3 pointer cancel restores keyboard activation', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = WorkspacePanes(workspaceObjectModules());
    final a = m.open('a', ObjectRef('task', {'taskId': 'a'}));
    final b = m.open('a', ObjectRef('task', {'taskId': 'b'}));
    m.front(a);
    final router = OpenObjectRouter(m)
      ..anchor = 'a'
      ..enabled = true;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: router,
          enabled: true,
          label: (tab) => tab.ref.fields['taskId']! as String,
          content: (_, _) => const SizedBox(),
          child: const SizedBox(),
        ),
      ),
    );
    await t.pumpAndSettle();
    final g = await t.startGesture(
      t.getCenter(find.text('a')),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(20, 0));
    await t.pump();
    await g.cancel();
    await t.pump();
    final button = find.ancestor(
      of: find.text('b'),
      matching: find.byType(RaftTabButton),
    );
    t.widget<RaftTabButton>(button).focusNode!.requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(m.paneOf(b)!.front, b);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('B4 overflowing left strip cannot claim right strip', (t) async {
    t.view.physicalSize = const Size(1280, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final m = WorkspacePanes(workspaceObjectModules());
    final ids = [
      for (var i = 0; i < 13; i++)
        m.open('a', ObjectRef('task', {'taskId': 'tab$i'})),
    ];
    final left = m.paneOf(ids.first)!;
    m.move(ids.last, PaneDrop.split('right', of: left.id));
    final right = m.paneOf(ids.last)!;
    m.front(ids.first);
    final router = OpenObjectRouter(m)
      ..anchor = 'a'
      ..enabled = true;
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: WorkspaceShell(
          router: router,
          enabled: true,
          label: (tab) => tab.ref.fields['taskId']! as String,
          content: (_, _) => const SizedBox(),
          child: const SizedBox(),
        ),
      ),
    );
    await t.pumpAndSettle();
    final g = await t.startGesture(
      t.getCenter(find.text('tab0').first),
      kind: PointerDeviceKind.mouse,
    );
    await g.moveBy(const Offset(20, 0));
    await g.moveTo(t.getCenter(find.text('tab12').first));
    await t.pump();
    await g.up();
    await t.pumpAndSettle();
    expect(m.paneOf(ids.first), same(right));
    await t.pumpWidget(const SizedBox());
  });
  for (final maximized in [false, true]) {
    testWidgets('object drop stays or preserves maximized=$maximized', (
      t,
    ) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final ref = ObjectRef('task', {'taskId': 'object'});
      final a = m.open('a', ref);
      var target = m.paneOf(a)!;
      if (maximized) {
        final b = m.open('a', ObjectRef('task', {'taskId': 'other'}));
        m.move(b, PaneDrop.split('right', of: target.id));
        target = m.paneOf(b)!;
        m.maximize('a', target.id);
      }
      final router = OpenObjectRouter(m)
        ..anchor = 'a'
        ..enabled = true;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: router,
            enabled: true,
            label: (tab) => tab.ref.fields['taskId']! as String,
            content: (_, _) => WorkspaceDragRegion(
              object: ref,
              child: const Center(child: Text('source')),
            ),
            child: const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final rect = t.getRect(
        find.byKey(ValueKey('shell-drop-pane-${target.id}')),
      );
      final g = await t.startGesture(
        t.getCenter(find.text('source')),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveBy(const Offset(20, 0));
      await g.moveTo(
        maximized ? rect.center : Offset(rect.right - 3, rect.center.dy),
      );
      await t.pump();
      expect(find.byType(RaftCard), findsNothing);
      expect(
        find.byKey(const ValueKey('shell-drop-highlight')),
        findsOneWidget,
      );
      await g.up();
      await t.pumpAndSettle();
      expect(m.paneOf(a), same(target));
      expect(m.tabs[a]!.openSeq, 2);
      expect(m.entry('a').maximized, maximized ? target.id : null);
      await t.pumpWidget(const SizedBox());
    });
  }

  // #988 R2-B1 (Martin): an open object dropped back on its own pane, with
  // another tab in it, stays where it is (no reorder); on its own tab bar the
  // highlight is the thin insertion line, not the whole pane.
  for (final target in ['centre', 'bar']) {
    testWidgets('open object dropped on its own pane $target stays', (t) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final ref = ObjectRef('task', {'taskId': 'objA'});
      final a = m.open('a', ref);
      final b = m.open('a', ObjectRef('task', {'taskId': 'objB'}));
      final pane = m.paneOf(a)!;
      expect(pane.front, b);
      final router = OpenObjectRouter(m)
        ..anchor = 'a'
        ..enabled = true;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: router,
            enabled: true,
            keepConversation: true,
            label: (tab) => tab.ref.fields['taskId']! as String,
            content: (_, _) => const SizedBox.expand(),
            child: WorkspaceDragRegion(
              object: ref,
              child: const Center(child: Text('source')),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final g = await t.startGesture(
        t.getCenter(find.text('source')),
        kind: PointerDeviceKind.mouse,
      );
      await g.moveBy(const Offset(20, 0));
      if (target == 'centre') {
        await g.moveTo(
          t.getCenter(find.byKey(ValueKey('shell-drop-pane-${pane.id}'))),
        );
      } else {
        final tabB = t.getRect(find.text('objB').first);
        await g.moveTo(Offset(tabB.left + 2, tabB.center.dy));
        await t.pump();
        final highlight = t.getRect(
          find.byKey(const ValueKey('shell-drop-highlight')),
        );
        expect(highlight.width, lessThan(8));
      }
      await t.pump();
      await g.up();
      await t.pumpAndSettle();
      expect(m.paneOf(a)!.tabs, [a, b]);
      if (target == 'centre') {
        expect(m.paneOf(a)!.front, a);
        expect(m.tabs[a]!.openSeq, 2);
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}

class _InitProbe extends StatefulWidget {
  const _InitProbe();
  static int inits = 0;
  @override
  State<_InitProbe> createState() => _InitProbeState();
}

class _InitProbeState extends State<_InitProbe> {
  @override
  void initState() {
    super.initState();
    _InitProbe.inits++;
  }

  @override
  Widget build(BuildContext context) => const Text('source');
}
