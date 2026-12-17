import 'close_surface.dart';

// Escape is delegated to content layers; it is not a tab-strip close shortcut.
final workspaceTabSurfaces = <CloseSurface>[
  CloseSurface(
    'workspace-tab-move-menu',
    kind: SurfaceKind.popup,
    web: 'ShellPane.tsx: tab move submenu dismisses without moving; uses shared RaftDropdownMenu.',
    phone: {Affordance.esc},
    fold: {Affordance.esc},
    desktop: {Affordance.esc},
    files: ['lib/workspace/workspace_tab_strip.dart'],
  ),
  CloseSurface(
    'workspace-tab-drag',
    kind: SurfaceKind.popup,
    web: 'shellDrag.tsx: Escape cancels the active drag; release/cancel clears the shade without closing the tab.',
    phone: {Affordance.esc},
    fold: {Affordance.esc},
    desktop: {Affordance.esc},
    files: ['lib/workspace/workspace_drag.dart'],
  ),
  for (final kind in [
    'task',
    'thread',
    'artifact',
    'panel',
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
  CloseSurface(
    'workspace-tabs-menu',
    kind: SurfaceKind.popup,
    web: 'raft-ui tab-bar.mjs: the More menu of tabs that do not fit is a dropdown; Escape and an outside press dismiss it.',
    webOutside: WebOutside.closes,
    phone: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    fold: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    desktop: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    files: ['lib/workspace/workspace_tab_strip.dart'],
  ),
];
