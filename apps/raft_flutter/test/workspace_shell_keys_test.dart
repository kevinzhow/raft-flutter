import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';

void main() {
  for (final enabled in [false, true]) {
    testWidgets('shell field IME modal and mount boundaries enabled=$enabled', (
      t,
    ) async {
      t.view.physicalSize = const Size(1280, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final model = WorkspacePanes(workspaceObjectModules());
      final r = OpenObjectRouter(model)
        ..anchor = 'channel:a'
        ..enabled = true;
      final id = model.open(r.anchor!, ObjectRef('task', {'taskId': 'a'}));
      final controller = TextEditingController();
      addTearDown(controller.dispose);
      Widget field() => Material(child: TextField(controller: controller));
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme().copyWith(platform: TargetPlatform.linux),
          home: WorkspaceShell(
            router: r,
            enabled: enabled,
            label: (tab) => tab.id,
            content: (_, state) => field(),
            child: field(),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).hitTestable());
      Future<void> ctrl(LogicalKeyboardKey key) async {
        await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await t.sendKeyEvent(key);
        await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await t.pumpAndSettle();
      }

      await ctrl(LogicalKeyboardKey.enter);
      expect(model.entry(r.anchor!).maximized, isNull);
      controller.value = const TextEditingValue(
        text: 'a',
        selection: TextSelection.collapsed(offset: 1),
        composing: TextRange(start: 0, end: 1),
      );
      await ctrl(LogicalKeyboardKey.keyW);
      expect(model.tabs.containsKey(id), true);
      controller.value = const TextEditingValue();
      final context = t.element(find.byType(TextField).hitTestable());
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(content: TextField(autofocus: true)),
      );
      await t.pumpAndSettle();
      await ctrl(LogicalKeyboardKey.keyW);
      expect(model.tabs.containsKey(id), true);
      Navigator.of(context).pop();
      await t.pumpAndSettle();
      await t.tap(find.byType(TextField).hitTestable());
      await ctrl(LogicalKeyboardKey.keyW);
      expect(model.tabs.containsKey(id), !enabled);
      expect(t.takeException(), isNull);
    });
  }
  for (final width in [1280.0, 1920.0]) {
    for (final platform in [TargetPlatform.linux, TargetPlatform.macOS]) {
      testWidgets('shell keys $width $platform', (t) async {
        t.view.physicalSize = Size(width, width == 1280 ? 800 : 1080);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final model = WorkspacePanes(workspaceObjectModules());
        final r = OpenObjectRouter(model)
          ..anchor = 'channel:a'
          ..enabled = true;
        final a = model.open(r.anchor!, ObjectRef('task', {'taskId': 'a'}));
        final b = model.open(r.anchor!, ObjectRef('task', {'taskId': 'b'}));
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: platform),
            home: WorkspaceShell(
              router: r,
              enabled: true,
              label: (tab) => tab.id,
              content: (_, state) => const SizedBox.expand(),
              child: const Text('conversation'),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text(b));
        Future<void> key(
          LogicalKeyboardKey k, {
          bool shift = false,
          bool mod = false,
          bool ctrl = false,
          bool alt = false,
        }) async {
          final modifier = platform == TargetPlatform.macOS
              ? LogicalKeyboardKey.metaLeft
              : LogicalKeyboardKey.controlLeft;
          if (mod) await t.sendKeyDownEvent(modifier);
          if (ctrl) await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
          if (alt) await t.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
          if (shift) await t.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
          await t.sendKeyEvent(k);
          if (shift) await t.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
          if (alt) await t.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
          if (ctrl) await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
          if (mod) await t.sendKeyUpEvent(modifier);
          await t.pumpAndSettle();
        }

        await key(LogicalKeyboardKey.tab, ctrl: true);
        expect(model.paneOf(a)!.front, a);
        await key(LogicalKeyboardKey.tab, ctrl: true, shift: true);
        expect(model.paneOf(b)!.front, b);
        if (platform == TargetPlatform.macOS) {
          await key(LogicalKeyboardKey.arrowRight, mod: true, alt: true);
          expect(model.paneOf(a)!.front, a);
          await key(LogicalKeyboardKey.arrowLeft, mod: true, alt: true);
          expect(model.paneOf(b)!.front, b);
        }
        await key(LogicalKeyboardKey.enter, mod: true);
        expect(model.entry(r.anchor!).maximized, model.paneOf(b)!.id);
        await key(LogicalKeyboardKey.enter, mod: true);
        expect(model.entry(r.anchor!).maximized, isNull);
        await key(LogicalKeyboardKey.keyW, mod: true);
        expect(model.tabs.containsKey(b), false);
        await key(LogicalKeyboardKey.keyT, mod: true, shift: true);
        expect(model.tabs.containsKey(b), true);
        await key(LogicalKeyboardKey.keyT, mod: true);
        expect(model.tabs.values.last.ref.kind, 'newTab');
        final newId = model.tabs.keys.last;
        model.move(newId, PaneDrop.split('right', of: model.paneOf(b)!.id));
        r.onChanged?.call(true);
        await t.pumpAndSettle();
        final e = model.entry(r.anchor!);
        final last = e.focused;
        await key(LogicalKeyboardKey.f6);
        expect(e.focused, isNot(last));
        await key(LogicalKeyboardKey.f6, shift: true);
        expect(e.focused, last);
        expect(t.takeException(), isNull);
      });
    }
  }
}
