import 'close_surface.dart';

const _x = Affordance.x,
    _esc = Affordance.esc,
    _scrim = Affordance.scrim,
    _sys = Affordance.systemBack;

/// Dialogs the Computer page opens for W45 domain 7 (raft proc jobs, Computer
/// handover). Their own list and harness file
/// (close_computer_detail_dialogs_test.dart) so the dialog parts keep their
/// case budget.
const computerDetailSurfaces = <CloseSurface>[
  CloseSurface(
    'proc-job-stop-dialog',
    kind: SurfaceKind.dialog,
    webOutside: WebOutside.closes,
    web:
        'MachineAgentProcJobs.tsx `<Dialog open onOpenChange>` (no '
        'disablePointerDismissal; ignored while busy): Esc, an overlay press, '
        'the header X (common.confirm.closeDialog) and ghost Cancel close it',
    phone: {_x, _esc, _scrim, _sys},
    fold: {_x, _esc, _scrim, _sys},
    desktop: {_x, _esc, _scrim, _sys},
    files: ['lib/features/computer_proc_jobs.dart'],
    status: 'ok',
  ),
];
