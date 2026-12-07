import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/features/edit_navigation_bar_dialog.dart';
import 'package:raft_flutter/features/workspace_rail_places.dart';
import 'package:raft_ui/raft_ui.dart';

import 'close_dialogs_test.dart' show inWorkspace;
import 'close_popups_test.dart' show guarded, hostAlive, mountHost;
import 'support/close_registry_rail_places.dart';
import 'support/close_runner.dart';
import 'support/close_support.dart';
import 'support/close_surface.dart';
import 'workspace_source_location_contract_test.dart' show pageFixture;

/// Edit navigation bar (Web: X, Cancel and Esc; an outside press keeps it)
/// and a rail place's menu (Web ContextMenu: Esc and an outside press).
void main() {
  registerCloseTests(railPlacesSurfaces, {
    'edit-navigation-bar': (t, size) => inWorkspace(
      t,
      size,
      EditNavigationBarDialog,
      (context, w) => unawaited(
        showEditNavigationBarDialog(
          context,
          w,
          builtIns: {
            RailBuiltIn.chat: (
              label: 'Chat',
              icon: const RaftIcon(RaftGlyph.message, size: 16),
            ),
          },
        ),
      ),
    ),
    'rail-place-menu': (t, size) async {
      final (w, _) = await pageFixture(t);
      late BuildContext host;
      await mountHost(t, size, (context) {
        host = context;
        return const Text('Rail');
      });
      unawaited(
        showRailPlaceMenu(
          host,
          w,
          at: const Offset(40, 100),
          place: RailPlaceKey.builtIn(RailBuiltIn.tasks),
          onList: true,
          onEdit: () => fail('Dismissing the menu opened Edit navigation bar'),
        ),
      );
      await frames(t, 5);
      return SurfaceProbe(
        isOpen: guarded(
          () => find
              .byKey(const ValueKey('rail-place-menu'))
              .evaluate()
              .isNotEmpty,
          hostAlive,
        ),
        scrim: Offset(size.width - 10, size.height - 10),
      );
    },
  });
}
