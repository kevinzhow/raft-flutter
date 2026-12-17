import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

import 'workspace_panes_test.dart' show MemoryStorage;

import 'package:raft_ui/raft_ui.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';

void main() {
  for (final size in [const Size(1280, 800), const Size(1920, 1080)]) {
    testWidgets('pane seams drag and retain focus at $size', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final model = WorkspacePanes(workspaceObjectModules());
      final a = model.open('a', ObjectRef('task', {'taskId': 'a'}));
      final b = model.open('a', ObjectRef('task', {'taskId': 'b'}));
      final c = model.open('a', ObjectRef('task', {'taskId': 'c'}));
      model.move(b, PaneDrop.split('right', of: model.paneOf(a)!.id));
      model.move(c, PaneDrop.split('bottom', of: model.paneOf(a)!.id));
      final r = OpenObjectRouter(model)
        ..anchor = 'a'
        ..enabled = true;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: r,
            enabled: true,
            label: (tab) => tab.id,
            content: (_, state) => const SizedBox.expand(),
            child: const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      final focused = model.entry('a').focused;
      final col = find.byKey(const ValueKey('shell-column-seam-1'));
      expect(col, findsOneWidget);
      await t.drag(col, const Offset(80, 0));
      await t.pumpAndSettle();
      expect(model.entry('a').columnSizes, isNotEmpty);
      final colHandle = find
          .descendant(of: col, matching: find.byType(GestureDetector))
          .first;
      Focus.of(t.element(colHandle)).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.home);
      await t.pumpAndSettle();
      expect(model.entry('a').columnSizes[model.paneOf(a)!.column], 160);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await t.pumpAndSettle();
      expect(model.entry('a').columnSizes[model.paneOf(a)!.column], 176);
      await t.tap(col);
      await t.pump(const Duration(milliseconds: 50));
      await t.tap(col);
      await t.pumpAndSettle();
      expect(
        model.entry('a').columnSizes.containsKey(model.paneOf(b)!.column),
        false,
      );
      final row = find.byKey(const ValueKey('shell-row-seam-1'));
      expect(row, findsOneWidget);
      await t.drag(row, const Offset(0, 60));
      await t.pumpAndSettle();
      expect(model.entry('a').paneSizes, isNotEmpty);
      expect(model.entry('a').focused, focused);
      final rowHandle = find
          .descendant(of: row, matching: find.byType(GestureDetector))
          .first;
      Focus.of(t.element(rowHandle)).requestFocus();
      await t.pump();
      final top = model.paneOf(a)!;
      final before = model.entry('a').paneSizes[top.id]!;
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
      expect(model.entry('a').paneSizes[top.id], before + size.height * .05);
      final persistence = PanePersistence(MemoryStorage(), (
        origin: 'test',
        principal: 'p',
        server: 's',
      ));
      await persistence.save(model, 'a', at: 1);
      final restored = await persistence.restore(model.registry);
      expect(restored.entry('a').columnSizes, model.entry('a').columnSizes);
      expect(restored.entry('a').paneSizes, model.entry('a').paneSizes);
      final heights = Map.of(model.entry('a').paneSizes);
      model.maximize('a', top.id);
      r.onChanged?.call(false);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('shell-row-seam-1')), findsNothing);
      model.maximize('a', null);
      r.onChanged?.call(false);
      await t.pumpAndSettle();
      expect(model.entry('a').paneSizes, heights);
      t.view.physicalSize = const Size(390, 844);
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('shell-column-seam-1')), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      final restarted = OpenObjectRouter(WorkspacePanes(model.registry))
        ..anchor = 'a'
        ..enabled = true;
      t.view.physicalSize = size;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShell(
            router: restarted,
            enabled: true,
            persistence: PanePersistence(
              persistence.storage,
              persistence.scope,
            ),
            label: (tab) => tab.id,
            content: (_, state) => const SizedBox.expand(),
            child: const SizedBox(),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        restarted.panes.entry('a').columnSizes,
        restored.entry('a').columnSizes,
      );
      expect(
        restarted.panes.entry('a').paneSizes,
        restored.entry('a').paneSizes,
      );
      expect(find.byKey(const ValueKey('shell-row-seam-1')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
