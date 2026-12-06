import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/computer_handover.dart';
import 'package:raft_flutter/features/computer_proc_jobs.dart';
import 'package:raft_ui/raft_ui.dart';

import 'close_dialogs_test.dart' show anyX, inWorkspace, openFromButton;
import 'support/close_registry_computer_detail.dart';
import 'support/close_runner.dart';
import 'support/close_surface.dart';

/// The Computer page's W45 domain 7 dialogs (Web MachineAgentProcJobs'
/// Stop confirmation, HandOverComputerDialog): Esc, the X, a press on the
/// overlay, the system back and, for the phone sheet, a drag down.
/// They have their own file so the six `close_dialogs` parts keep their deal.
void main() {
  final harness = <String, OpenSurface>{
    'proc-job-stop-dialog': (t, size) async {
      await openFromButton(
        t,
        size,
        (context) => unawaited(
          Navigator.of(context, rootNavigator: true).push(
            procJobStopDialogRoute(
              context,
              name: 'dev-server',
              agentName: 'Builder Bot',
              onStop: () async {},
            ),
          ),
        ),
      );
      final dialog = find.byKey(const ValueKey('proc-job-stop-dialog'));
      return SurfaceProbe(
        isOpen: () => dialog.evaluate().isNotEmpty,
        x: find.descendant(of: find.byType(RaftConfirmDialog), matching: anyX),
        scrim: const Offset(6, 6),
      );
    },
    'hand-over-computer-dialog': (t, size) => inWorkspace(
      t,
      size,
      RaftFormDialog,
      (context, w) => unawaited(
        Navigator.of(context, rootNavigator: true).push(
          handOverComputerDialogRoute(context, w, const {
            'id': 'm1',
            'name': 'Studio Mac',
            'isComputer': true,
            'creator': {'id': 'erin', 'name': 'erin'},
          }, handOver: (_) async {}),
        ),
      ),
    ),
  };
  registerCloseTests(computerDetailSurfaces, harness);
}
