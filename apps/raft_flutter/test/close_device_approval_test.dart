import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/device_login_approval_dialog.dart';

import 'close_dialogs_test.dart' show anyX, openFromButton;
import 'support/close_registry_dialogs.dart';
import 'support/close_runner.dart';
import 'support/close_surface.dart';

void main() {
  const id = 'account-device-approval';
  registerCloseTests(
    [dialogSurfaces.singleWhere((surface) => surface.id == id)],
    {id: openApproval},
  );
}

Future<SurfaceProbe> openApproval(WidgetTester tester, Size size) async {
  final client = RaftClient(
    origin: 'https://fixture.invalid',
    sessionStore: MemorySessionStore(),
  );
  final accountChanges = ChangeNotifier();
  addTearDown(client.dispose);
  addTearDown(accountChanges.dispose);
  await openFromButton(
    tester,
    size,
    (context) => unawaited(
      showDeviceLoginApproval(
        context,
        client: client,
        accepts: () => true,
        accountChanges: accountChanges,
      ),
    ),
  );
  final dialog = find.byType(DeviceLoginApprovalDialog);
  return SurfaceProbe(
    isOpen: () => dialog.evaluate().isNotEmpty,
    x: find.descendant(of: dialog, matching: anyX),
    scrim: const Offset(6, 6),
    dragHandle: find.byKey(const ValueKey('raft-sheet-handle')),
  );
}
