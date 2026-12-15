import 'close_surface.dart';

const _esc = Affordance.esc,
    _scrim = Affordance.scrim,
    _sys = Affordance.systemBack;

/// The failed-turn line's list when several agents couldn't reply (Web
/// AgentFailedTurnLine.tsx): a Popover under a pointer, a Drawer on touch.
/// Its own list and harness file (close_failed_turn_test.dart).
const failedTurnSurfaces = <CloseSurface>[
  CloseSurface(
    'failed-turn-list',
    kind: SurfaceKind.popup,
    web: 'components/message/AgentFailedTurnLine.tsx: several notices open a Popover (Esc, outside press) under a pointer and a Drawer (outside press, swipe down, Esc) on touch; the Flutter sheet has no drag handle, so Android back stands in for the swipe',
    phone: {_esc, _scrim, _sys},
    fold: {_esc, _scrim, _sys},
    desktop: {_esc, _scrim},
    files: ['../../packages/raft_ui/lib/src/failed_turn_line.dart'],
  ),
];
