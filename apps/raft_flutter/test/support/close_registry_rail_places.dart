import 'close_surface.dart';

const _x = Affordance.x,
    _esc = Affordance.esc,
    _scrim = Affordance.scrim,
    _sys = Affordance.systemBack;

/// The person's places on the rail (W45 domain 9), harnessed in
/// close_rail_places_test.dart.
const railPlacesSurfaces = <CloseSurface>[
  CloseSurface(
    'edit-navigation-bar',
    kind: SurfaceKind.dialog,
    webOutside: WebOutside.stays,
    web: 'layout/EditNavigationBarDialog.tsx:132-142 Dialog disablePointerDismissal: DialogClose X, Cancel and Esc (handleOpenChange), none while a save is out',
    phone: {_x, _esc, _sys},
    fold: {_x, _esc, _sys},
    desktop: {_x, _esc, _sys},
    files: ['lib/features/edit_navigation_bar_dialog.dart'],
  ),
  CloseSurface(
    'rail-place-menu',
    kind: SurfaceKind.popup,
    web: 'layout/RailPlaceMenu.tsx:55 Base UI ContextMenu: Esc, outside press',
    phone: {_esc, _scrim, _sys},
    fold: {_esc, _scrim, _sys},
    desktop: {_esc, _scrim, _sys},
    files: ['lib/features/workspace_rail_places.dart'],
  ),
];
