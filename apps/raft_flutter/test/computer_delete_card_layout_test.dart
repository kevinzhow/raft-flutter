import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mobile_computer_navigation_test.dart' show loadComputerPageFonts;
import 'support/runtime_auth_fixture.dart';

/// The Delete computer card with the bundled faces (the square test font
/// makes every word far wider than on a phone): at the default text size its
/// button sits beside the copy, as on Web; at a large text size it goes under
/// the copy. Its own file: loaded faces stay loaded for the rest of a file.
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client) {
    server = RaftRecord({'id': 's', 'role': 'member', 'slug': 'acme'});
  }
}

void main() {
  for (final width in [360.0, 380.0, 390.0]) {
    for (final scale in [1.0, 3.1]) {
      testWidgets('on a ${width.toInt()} px phone at text scale $scale the '
          'button sits ${scale == 1.0 ? 'beside' : 'under'} the copy', (
        t,
      ) async {
        await loadComputerPageFonts(t);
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
            builder: (context, child) => RaftTextScaling(child: child!),
            home: Scaffold(
              body: ComputerDetailPanel(
                controller: w,
                machine: const {
                  'id': 'c',
                  'name': 'build-box',
                  'isComputer': true,
                  'status': 'online',
                  'os': 'linux',
                  'computerVersion': '1.4.0',
                  'runtimes': ['claude'],
                  'computerAttachedByCurrentUser': true,
                },
              ),
            ),
          ),
        );
        await settle(t, 8);
        final delete = find.byKey(const ValueKey('computer-delete'));
        await t.ensureVisible(delete);
        await settle(t);
        expect(t.takeException(), isNull);
        final card = t.getRect(
          find.byKey(const ValueKey('computer-section-delete')),
        );
        final button = t.getRect(delete);
        final copy = t.getRect(
          find.text(
            'Permanently remove this computer. All agents must be deleted '
            'first.',
          ),
        );
        expect(button.right, lessThanOrEqualTo(card.right));
        if (scale == 1.0) {
          // Beside: the button shares the copy's lines, at the card's end.
          expect(button.top, lessThan(copy.bottom));
          expect(button.left, greaterThanOrEqualTo(copy.right));
        } else {
          expect(button.top, greaterThan(copy.bottom));
        }
      });
    }
  }
}
