import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';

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
        if (ids.isNotEmpty)
          m.move(id, PaneDrop.split('right', of: m.paneOf(ids.last)!.id));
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
