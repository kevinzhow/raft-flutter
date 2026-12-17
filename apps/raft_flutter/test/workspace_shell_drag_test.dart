import 'package:raft_flutter/workspace/workspace_drag.dart';

import 'workspace_panes_test.dart' show MemoryStorage;

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';

void main() {
  for (final scenario in [
    'empty source',
    'Escape',
    'touch scroll',
    'touch hold',
  ]) {
    testWidgets('drag boundary: $scenario', (t) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final a = m.open('a', ObjectRef('task', {'taskId': 'a'}));
      final b = m.open('a', ObjectRef('task', {'taskId': 'b'}));
      final source = m.paneOf(a)!;
      m.move(b, PaneDrop.split('right', of: source.id));
      final target = m.paneOf(b)!;
      final r = OpenObjectRouter(m)
        ..anchor = 'a'
        ..enabled = true;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            label: (tab) => tab.ref.fields['taskId']! as String,
            content: (_, _) => const SizedBox.expand(),
            child: const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final g = await t.startGesture(
        t.getCenter(find.text('a')),
        kind: scenario.startsWith('touch')
            ? PointerDeviceKind.touch
            : PointerDeviceKind.mouse,
      );
      if (scenario == 'touch hold') {
        await t.pump(const Duration(milliseconds: 501));
      }
      await g.moveBy(const Offset(10, 0));
      await g.moveTo(
        t.getCenter(find.byKey(ValueKey('shell-drop-pane-${target.id}'))),
      );
      await t.pump();
      if (scenario == 'Escape') await t.sendKeyEvent(LogicalKeyboardKey.escape);
      await g.up();
      await t.pumpAndSettle();
      final moved = scenario == 'empty source' || scenario == 'touch hold';
      expect(m.paneOf(a)!.id, moved ? target.id : source.id);
      expect(m.entry('a').panes.length, moved ? 1 : 2);
      expect(m.entry('a').closed, isEmpty);
      expect(find.byKey(const ValueKey('shell-drop-highlight')), findsNothing);
      await t.pumpWidget(const SizedBox());
    });
  }

  for (final size in [const Size(1280, 800), const Size(1920, 1080)]) {
    for (final landing in ['center', 'edge', 'conversation']) {
      testWidgets('last tab refuses $landing at $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final m = WorkspacePanes(workspaceObjectModules());
        final a = m.open('a', ObjectRef('task', {'taskId': 'alone'}));
        final pane = m.paneOf(a)!;
        final r = OpenObjectRouter(m)
          ..anchor = 'a'
          ..enabled = true;
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: WorkspaceShell(
              router: r,
              enabled: true,
              keepConversation: true,
              label: (_) => 'alone',
              content: (_, _) => const SizedBox.expand(),
              child: const Center(child: Text('conversation')),
            ),
          ),
        );
        await t.pumpAndSettle();
        final rect = t.getRect(
          find.byKey(ValueKey('shell-drop-pane-${pane.id}')),
        );
        final g = await t.startGesture(
          t.getCenter(find.text('alone')),
          kind: PointerDeviceKind.mouse,
        );
        await g.moveBy(const Offset(10, 0));
        await g.moveTo(
          landing == 'conversation'
              ? t.getCenter(find.text('conversation'))
              : landing == 'edge'
              ? Offset(rect.right - 2, rect.center.dy)
              : rect.center,
        );
        await t.pump();
        expect(
          find.byKey(const ValueKey('shell-drop-highlight')),
          findsNothing,
        );
        await g.up();
        await t.pumpAndSettle();
        expect(m.paneOf(a), same(pane));
        expect(m.entry('a').panes.length, 1);
        await t.pumpWidget(const SizedBox());
      });
    }
    testWidgets('tab keyboard move menu at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final m = WorkspacePanes(workspaceObjectModules());
      final a = m.open('a', ObjectRef('task', {'taskId': 'a'}));
      m.open('a', ObjectRef('task', {'taskId': 'b'}));
      final source = m.paneOf(a)!.id;
      final r = OpenObjectRouter(m)
        ..anchor = 'a'
        ..enabled = true;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            label: (tab) => tab.ref.fields['taskId']! as String,
            content: (_, _) => const SizedBox.expand(),
            child: const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('a'));
      await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await t.sendKeyEvent(LogicalKeyboardKey.f10);
      await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await t.pumpAndSettle();
      expect(find.text('Move to another pane'), findsOneWidget);
      await t.tap(find.text('Move to another pane'));
      await t.pumpAndSettle();
      await t.tap(find.text('Split right'));
      await t.pumpAndSettle();
      expect(m.paneOf(a)!.id, isNot(source));
      expect(m.entry('a').panes.length, 2);
      await t.pumpWidget(const SizedBox());
    });
    for (final existing in [false, true]) {
      testWidgets('message object drop existing=$existing at $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final m = WorkspacePanes(workspaceObjectModules());
        final ref = ObjectRef('task', {'taskId': 'message'});
        final target = m.open('a', ObjectRef('task', {'taskId': 'target'}));
        final prior = existing ? m.open('a', ref) : null;
        final r = OpenObjectRouter(m)
          ..anchor = 'a'
          ..enabled = true;
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: WorkspaceShell(
              router: r,
              enabled: true,
              keepConversation: true,
              label: (tab) => tab.ref.fields['taskId']! as String,
              content: (_, _) => const SizedBox.expand(),
              child: WorkspaceDragRegion(
                object: ref,
                child: const Center(child: Text('message source')),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final g = await t.startGesture(
          t.getCenter(find.text('message source')),
          kind: PointerDeviceKind.mouse,
        );
        await g.moveBy(const Offset(10, 0));
        await g.moveTo(
          t.getCenter(
            find.byKey(ValueKey('shell-drop-pane-${m.paneOf(target)!.id}')),
          ),
        );
        await t.pump();
        await g.up();
        await t.pumpAndSettle();
        final id = m.tabOf('a', m.registry.key(ref)!);
        expect(id, isNotNull);
        if (existing) expect(id, prior);
        expect(m.paneOf(id!)!.front, id);
        expect(m.tabs.length, 2);
        await t.pumpWidget(const SizedBox());
      });
    }
    for (final kind in [
      'reorder',
      'center',
      'left',
      'right',
      'top',
      'bottom',
      'conversation',
    ]) {
      testWidgets('$kind pointer drop at $size', (t) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final m = WorkspacePanes(workspaceObjectModules());
        final a = m.open('a', ObjectRef('task', {'taskId': 'a'}));
        final b = m.open('a', ObjectRef('task', {'taskId': 'b'}));
        final c = m.open('a', ObjectRef('task', {'taskId': 'c'}));
        final source = m.paneOf(a)!;
        m.move(c, PaneDrop.split('right', of: source.id));
        final target = m.paneOf(c)!;
        final persistence = PanePersistence(MemoryStorage(), (
          origin: 'test',
          principal: 'p',
          server: 's',
        ));
        final r = OpenObjectRouter(m)
          ..anchor = 'a'
          ..enabled = true;
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: WorkspaceShell(
              persistence: persistence,
              router: r,
              enabled: true,
              keepConversation: true,
              label: (tab) => tab.ref.fields['taskId']! as String,
              content: (_, s) => Center(child: Text('body-${s.tab.id}')),
              child: const Center(child: Text('conversation')),
            ),
          ),
        );
        await t.pumpAndSettle();
        final pane = t.getRect(
          find.byKey(ValueKey('shell-drop-pane-${target.id}')),
        );
        final landing = switch (kind) {
          'reorder' =>
            t.getTopRight(find.text('b').first) + const Offset(1, 10),
          'left' => Offset(pane.left + 4, pane.center.dy),
          'right' => Offset(pane.right - 4, pane.center.dy),
          'top' => Offset(pane.center.dx, pane.top + pane.height * .15),
          'bottom' => Offset(pane.center.dx, pane.bottom - 4),
          'conversation' => t.getCenter(find.text('conversation')),
          _ => pane.center,
        };
        final g = await t.startGesture(
          t.getCenter(find.text('a').first),
          kind: PointerDeviceKind.mouse,
        );
        await g.moveBy(const Offset(10, 0));
        await g.moveTo(landing);
        await t.pump();
        expect(
          find.byKey(const ValueKey('shell-drop-highlight')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('shell-drag-lift')), findsOneWidget);
        await g.up();
        await t.pumpAndSettle();
        final landed = m.paneOf(a)!;
        if (kind == 'reorder') {
          expect(source.tabs, [b, a]);
        } else if (kind == 'center') {
          expect(landed.id, target.id);
        } else {
          expect(landed.id, isNot(source.id));
          expect(landed.id, isNot(target.id));
          expect(
            landed.column == target.column,
            kind == 'top' || kind == 'bottom',
          );
        }
        expect(
          find.byKey(const ValueKey('shell-drop-highlight')),
          findsNothing,
        );
        expect(t.takeException(), isNull);
        final expected = [
          for (final p in m.entry('a').panes)
            [
              p.id,
              p.column,
              p.front,
              [...p.tabs],
            ],
        ];
        await t.pumpWidget(const SizedBox());
        final restarted = OpenObjectRouter(WorkspacePanes(m.registry))
          ..anchor = 'a'
          ..enabled = true;
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: WorkspaceShell(
              router: restarted,
              enabled: true,
              persistence: persistence,
              label: (tab) => tab.ref.fields['taskId']! as String,
              content: (_, _) => const SizedBox.expand(),
              child: const SizedBox(),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect([
          for (final p in restarted.panes.entry('a').panes)
            [
              p.id,
              p.column,
              p.front,
              [...p.tabs],
            ],
        ], expected);
        await t.pumpWidget(const SizedBox());
      });
    }
  }
}
