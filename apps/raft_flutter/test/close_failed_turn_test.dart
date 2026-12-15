import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

import 'failed_turn_copy_test.dart' show notice;
import 'failed_turn_line_test.dart' show row;
import 'support/close_registry_failed_turn.dart';
import 'support/close_runner.dart';
import 'support/close_support.dart';
import 'support/close_surface.dart';

/// The failed-turn line's list of several agents that couldn't reply (Web
/// AgentFailedTurnLine.tsx): a Popover under a pointer, a Drawer on touch.
void main() {
  Future<SurfaceProbe> open(WidgetTester t, Size size) async {
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: closePlatform(size)),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomLeft,
            child: FailedTurnLine(
              rows: [
                row(notice(FailedTurnClass.runtime, retry: true)),
                row(notice(FailedTurnClass.auth, manager: true, id: 'a2')),
              ],
              onAction: (_, _) {},
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text("2 agents couldn't reply"));
    await frames(t, 20);
    bool shown(String key) => find.byKey(ValueKey(key)).evaluate().isNotEmpty;
    return SurfaceProbe(
      isOpen: () => shown('failed-turn-drawer') || shown('failed-turn-popover'),
      scrim: const Offset(4, 4),
    );
  }

  registerCloseTests(failedTurnSurfaces, {'failed-turn-list': open});
}
