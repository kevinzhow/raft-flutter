import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// The Computer page on a 360 to 390 px wide phone at large text: nothing runs past the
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
  // Under the app's text scaling (the Apple curve) and under the platform's
  // raw factor; for a Computer every phone width and scale from 1.0 up to
  // 3.1. A legacy machine's page has the same Delete computer card, so it
  // keeps the two ends on the narrowest phone.
  for (final appScaling in [true, false]) {
    for (final computer in [true, false]) {
      for (final width in computer ? [360.0, 380.0, 390.0] : [360.0]) {
        for (final scale
            in computer ? [1.0, 1.3, 1.5, 1.85, 2.0, 3.1] : [1.0, 3.1]) {
          testWidgets('a ${computer ? 'Computer' : 'legacy machine'} page fits '
              '${width.toInt()}x800 at text scale $scale'
              '${appScaling ? ' (RaftTextScaling)' : ''}', (t) async {
            final client = FixtureClient();
            final w = _Workspace(client);
            addTearDown(() async {
              w.dispose();
              await client.stream.close();
              await client.dispose();
            });
            await w.entityDirectory.preload();
            t.view.physicalSize = Size(width, 800);
            t.view.devicePixelRatio = 1;
            t.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(t.view.reset);
            addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
            await t.pumpWidget(
              MaterialApp(
                theme: raftTheme().copyWith(platform: TargetPlatform.android),
                builder: appScaling
                    ? (context, child) => RaftTextScaling(child: child!)
                    : null,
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
            final delete = find.byKey(const ValueKey('computer-delete'));
            await t.ensureVisible(delete);
            await settle(t);
            expect(t.takeException(), isNull);
            final card = t.getRect(
              find.byKey(const ValueKey('computer-section-delete')),
            );
            final button = t.getRect(delete);
            expect(button.right, lessThanOrEqualTo(card.right));
            expect(button.left, greaterThanOrEqualTo(card.left));
            final copy = t.getRect(
              find.text(
                'Permanently remove this computer. All agents must be '
                'deleted first.',
              ),
            );
            expect(copy.right, lessThanOrEqualTo(card.right));
          });
        }
      }
    }
  }
}
