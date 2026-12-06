import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// The Computer page on a 360x800 phone at large text: nothing runs past the
/// screen, for a Computer and for a legacy machine (whose page a revoked
/// Computer's notice also sits on), down to the Delete computer card.
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client) {
    server = RaftRecord({'id': 's', 'role': 'member', 'slug': 'acme'});
  }
}

Map<String, dynamic> machine({required bool computer}) => {
  'id': 'c',
  'name': 'build-box',
  'isComputer': computer,
  'status': computer ? 'online' : 'offline',
  'os': 'linux',
  'computerVersion': computer ? '1.4.0' : null,
  'runtimes': computer ? ['claude'] : <String>[],
  'computerAttachedByCurrentUser': true,
};

void main() {
  for (final computer in [true, false]) {
    for (final scale in [1.0, 3.1]) {
      testWidgets('a ${computer ? 'Computer' : 'legacy machine'} page fits '
          '360x800 at text scale $scale', (t) async {
        final client = FixtureClient();
        final w = _Workspace(client);
        addTearDown(() async {
          w.dispose();
          await client.stream.close();
          await client.dispose();
        });
        await w.entityDirectory.preload();
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: TargetPlatform.android),
            home: Scaffold(
              body: ComputerDetailPanel(
                controller: w,
                machine: machine(computer: computer),
              ),
            ),
          ),
        );
        await settle(t, 8);
        expect(t.takeException(), isNull);
        await t.ensureVisible(find.byKey(const ValueKey('computer-delete')));
        await settle(t);
        expect(t.takeException(), isNull);
        final button = t.getRect(find.byKey(const ValueKey('computer-delete')));
        expect(button.right, lessThanOrEqualTo(360));
      });
    }
  }
}
