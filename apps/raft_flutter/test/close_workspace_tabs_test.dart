import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/page_object.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/close_registry_workspace_tabs.dart';
import 'support/close_runner.dart';
import 'support/close_support.dart';
import 'support/close_surface.dart';

/// Workspace shell tabs (X closes the tab) and the More menu of tabs that do
/// not fit (Escape, an outside press, system Back).
void main() {
  final harnesses = <String, OpenSurface>{
    for (final surface in workspaceTabSurfaces)
      surface.id: (tester, size) async {
        await tester.pumpWidget(const SizedBox.shrink());
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final pages = PageObjects(desktop: true);
        final r =
            OpenObjectRouter(
                WorkspacePanes(workspaceObjectModules(pages: pages)),
                pages: pages,
              )
              ..anchor = 'channel:c1'
              ..enabled = true;
        final menu = surface.id == 'workspace-tabs-menu';
        final kind = surface.id.replaceFirst('workspace-tab-', '');
        final ids = [
          for (var i = 0; i < (menu ? 14 : 1); i++)
            r.panes.open(
              'channel:c1',
              ObjectRef(menu ? 'task' : kind, {
                'taskId': 'task-$i',
                'id': 'new-$i',
                'artifactId': 'artifact-$i',
                'parentMessageId': 'parent-$i',
                'fileId': 'file-$i',
                'channelId': 'c1',
                'panel': 'tasks',
                'url': 'https://example.org/$i',
              }),
            ),
        ];
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Material(
              child: WorkspaceShell(
                router: r,
                enabled: true,
                label: (tab) => 'A long workspace tab title ${tab.id}',
                content: (_, state) => Text('body ${state.tab.id}'),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );
        await frames(tester);
        if (menu) {
          await tester.tap(find.byKey(const ValueKey('shell-more-tabs')));
          await frames(tester);
          return SurfaceProbe(
            isOpen: () => find
                .byKey(const ValueKey('shell-more-tabs-menu'))
                .evaluate()
                .isNotEmpty,
            scrim: Offset(size.width / 2, size.height - 20),
          );
        }
        final id = ids.single;
        return SurfaceProbe(
          isOpen: () => r.panes.tabs.containsKey(id),
          x: find.byKey(ValueKey('shell-close-$id')),
        );
      },
  };
  registerCloseTests(workspaceTabSurfaces, harnesses);
}
