import 'close_surface.dart';

// Escape is delegated to content layers; it is not a tab-strip close shortcut.
final workspaceTabSurfaces = <CloseSurface>[
  for (final kind in [
    'task',
    'thread',
    'artifact',
    'panel',
    'profile',
    'page',
    'file',
    'newTab',
  ])
    CloseSurface(
      'workspace-tab-$kind',
      kind: SurfaceKind.panel,
      web: 'workspace/shell/ShellPane.tsx, tabsStore.ts closeWorkspaceTab: X closes; right neighbour then left. escape.ts delegates to content, then restores maximization; unclaimed Escape keeps the tab.',
      phone: {Affordance.x},
      fold: {Affordance.x},
      desktop: {Affordance.x},
      files: [
        'lib/workspace/workspace_shell.dart',
        'lib/workspace/workspace_tab_strip.dart',
      ],
    ),
];
