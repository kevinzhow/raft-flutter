import 'close_surface.dart';

const _x = Affordance.x,
    _esc = Affordance.esc,
    _scrim = Affordance.scrim,
    _sys = Affordance.systemBack,
    _drag = Affordance.drag;

const _sheetOnPhone =
    'Below 768 the form is a bottom sheet (RaftPresentationPolicy.form, '
    'product-owner approved, as Transfer owner); from 768 the same centered '
    'dialog. X, Esc, Back, a scrim press and (sheet) a drag down all ask the '
    'route to close; while the handover is being sent nothing closes it';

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
  CloseSurface(
    'hand-over-computer-dialog',
    kind: SurfaceKind.dialog,
    webOutside: WebOutside.closes,
    web:
        'HandOverComputerDialog.tsx `<Dialog open '
        'disablePointerDismissal={saving}>`: Esc, an overlay press and the '
        'header X (common.close, disabled while saving) close it, as does '
        'ghost Cancel; a sheet on a phone (NarrowDialogContent narrow="sheet")',
    phone: {_x, _esc, _scrim, _sys, _drag},
    fold: {_x, _esc, _scrim, _sys},
    desktop: {_x, _esc, _scrim, _sys},
    files: ['lib/features/computer_handover.dart'],
    status: 'approved',
    fix: _sheetOnPhone,
  ),
];
