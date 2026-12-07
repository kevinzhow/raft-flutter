import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/create_channel_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

import 'close_dialogs_test.dart' show anyX, openFromButton;
import 'mounted_message_navigation_test.dart' show mountPage, pageFixture;
import 'support/close_registry_sidebar_v124.dart';
import 'support/close_runner.dart';
import 'support/close_surface.dart';
import 'support/joint_channel_fixture.dart' show fixture;

void main() {
  registerCloseTests(
    [workspaceHistorySurface],
    {
      workspaceHistorySurface.id: (tester, size) async {
        await tester.pumpWidget(const SizedBox.shrink());
        final (workspace, _) = await pageFixture(tester);
        await mountPage(
          tester,
          workspace,
          false,
          width: size.width,
          height: size.height,
        );
        await tester.tap(find.byKey(const Key('topbar-history')));
        await tester.pumpAndSettle();
        final menu = find.byKey(const Key('topbar-history-menu'));
        return SurfaceProbe(
          isOpen: () => menu.evaluate().isNotEmpty,
          scrim: Offset(size.width - 16, size.height - 16),
        );
      },
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );
  registerCloseTests(sidebarV124Dialogs, {
    for (final surface in sidebarV124Dialogs)
      surface.id: (tester, size) async {
        if (surface.id == 'sidebar-channel-leave-confirmation') {
          final (workspace, _) = await pageFixture(tester);
          workspace
            ..mobileNavigation = size.width < 600
            ..channel = null
            ..section = 'home'
            ..channels = [
              RaftChannel({
                'id': 'planning',
                'name': 'Planning',
                'joined': true,
              }),
            ];
          await mountPage(
            tester,
            workspace,
            false,
            width: size.width,
            height: size.height,
          );
          final row = find.byKey(const ValueKey('sidebar-channel-planning'));
          await tester.tapAt(
            tester.getCenter(row),
            kind: PointerDeviceKind.mouse,
            buttons: kSecondaryMouseButton,
          );
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const ValueKey('sidebar-menu-leave')));
          await tester.pumpAndSettle();
          final dialog = find.byKey(ValueKey(surface.id));
          return SurfaceProbe(
            isOpen: () => dialog.evaluate().isNotEmpty,
            x: anyX,
            scrim: const Offset(6, 6),
          );
        }
        final add = surface.id == 'sidebar-section-add-conversations';
        final (workspace, api) = (await tester.runAsync(fixture))!;
        addTearDown(workspace.dispose);
        api.routes['GET /channels/external-availability'] = (_) => {};
        api.routes['GET /channels/external-connect-servers'] = (_) => {
          'servers': [],
        };
        await openFromButton(tester, size, (context) {
          if (add) {
            unawaited(
              showRaftSidebarAddConversations(
                context,
                name: 'Delivery',
                candidates: const {'planning': 'Planning'},
                initial: const {},
              ),
            );
          } else {
            unawaited(
              CreateChannelDialog.show(
                context,
                controller: workspace,
                prefilledVisibility: 'external',
                onCreated: (_) async =>
                    throw StateError('Dismissal must not create a channel'),
              ),
            );
          }
        });
        final discard = find.text('Discard Changes');
        if (!add) {
          await tester.enterText(
            find.byKey(const ValueKey('create-channel-name')),
            'partner-review',
          );
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
        }
        final dialog = find.byKey(ValueKey(surface.id));
        return SurfaceProbe(
          isOpen: () {
            if (!add) expect(discard, findsNothing);
            return dialog.evaluate().isNotEmpty;
          },
          confirmClose: add
              ? null
              : (tester) async {
                  expect(discard, findsOneWidget);
                  await tester.tap(discard);
                  await tester.pumpAndSettle();
                },
          x: anyX,
          scrim: const Offset(6, 6),
          dragHandle: find.byKey(const ValueKey('raft-sheet-handle')),
        );
      },
  });
}
