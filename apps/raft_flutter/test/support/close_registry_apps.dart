import 'close_surface.dart';

const appsSurfaces = <CloseSurface>[
  CloseSurface(
    'settings-apps-add-menu',
    kind: SurfaceKind.popup,
    web: 'IntegrationsSection.tsx: Add app closes on Escape and outside press.',
    phone: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    fold: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    desktop: {Affordance.esc, Affordance.scrim, Affordance.systemBack},
    files: ['../../packages/raft_ui/lib/src/settings_applications.dart'],
  ),
  CloseSurface(
    'apps-page',
    kind: SurfaceKind.panel,
    web: 'IntegrationsSection.tsx: Apps is a route with a narrow Back action and browser history.',
    phone: {Affordance.back, Affordance.systemBack},
    none: {
      'fold': 'Select another rail destination or use navigation history.',
      'desktop': 'Select another rail destination or use navigation history.',
    },
    files: ['lib/features/apps_route.dart'],
  ),
  CloseSurface(
    'apps-app-detail',
    kind: SurfaceKind.panel,
    web:
        'Web 1.45 ConnectedAppDetail.tsx + appDetailHost.ts: beside the list '
        'from 768px with × (the region holds 360 + 360), else over the list '
        'with Back; Escape closes it; its history entry makes browser Back '
        'close it (useAppDetailAddress.ts).',
    phone: {Affordance.back, Affordance.esc, Affordance.systemBack},
    fold: {Affordance.x, Affordance.esc, Affordance.systemBack},
    desktop: {Affordance.x, Affordance.esc, Affordance.systemBack},
    files: ['../../packages/raft_ui/lib/src/app_detail_panel.dart'],
    status: 'fixed',
    fix: 'Android back closes the details first (RaftBackDismiss in AppDetailSlot).',
  ),
];
