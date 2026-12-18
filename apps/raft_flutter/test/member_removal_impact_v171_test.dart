import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/members_page_remove.dart';
import 'package:raft_flutter/features/server_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';
import 'support/close_support.dart' show frames, mountWorkspace;

void main() {
  testWidgets(
    'RemoveMemberDialog lists blocking Computers, sends revokeComputers + computerIds, and reloads on 409 member_has_computer',
    (tester) async {
      final (workspace, api) = await mountWorkspace(
        tester,
        const Size(1280, 900),
      );
      api.routes['GET /servers/s1/members/bob/profile'] = (_) => {
        'userId': 'bob',
        'name': 'Bob',
        'role': 'member',
      };
      var impactReads = 0;
      api.routes['GET /servers/s1/members/bob/removal-impact'] = (_) {
        impactReads++;
        if (impactReads == 1) {
          return {
            'computers': 2,
            'agents': 3,
            'othersAgents': 1,
            'computerNames': ['Studio Mac', 'Build Box'],
            'blocking': true,
            'attachedComputers': [
              {
                'id': 'c-1',
                'machineId': 'm-1',
                'name': 'Studio Mac',
                'agentCount': 2,
                'othersAgentCount': 1,
              },
              {
                'id': 'c-2',
                'machineId': 'm-2',
                'name': 'Build Box',
                'agentCount': 1,
                'othersAgentCount': 0,
              },
            ],
          };
        }
        return {
          'computers': 1,
          'agents': 1,
          'othersAgents': 0,
          'computerNames': ['Fresh Mac'],
          'blocking': true,
          'attachedComputers': [
            {
              'id': 'c-3',
              'machineId': 'm-3',
              'name': 'Fresh Mac',
              'agentCount': 1,
              'othersAgentCount': 0,
            },
          ],
        };
      };

      final sentDeleteBodies = <Object?>[];
      api.routes['DELETE /servers/s1/members/bob'] = (request) {
        sentDeleteBodies.add(request.data);
        if (sentDeleteBodies.length == 1) {
          return (
            409,
            {
              'code': 'member_has_computer',
              'error': 'Computers changed since dialog opened',
            },
          );
        }
        api.routes['GET /servers/s1/members'] = (_) => [];
        return {'ok': true};
      };

      workspace.section = 'members';
      workspace.notifyListeners();
      await frames(tester);

      await tester.tap(
        find.byKey(const ValueKey('desktop-directory-human-bob')),
      );
      await frames(tester);

      final remove = find.byKey(const ValueKey('member-remove'));
      await tester.ensureVisible(remove);
      await tester.tap(remove);
      await frames(tester);

      expect(
        find.byKey(const ValueKey('member-removal-impact')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('member-removal-impact-computer-c-1')),
        findsOneWidget,
      );
      expect(find.text("2 agents, 1 of them someone else's"), findsOneWidget);
      expect(
        find.byKey(const ValueKey('member-removal-impact-no-reconnect')),
        findsNWidgets(2),
      );
      expect(
        find.byKey(const ValueKey('member-removal-impact-disconnects')),
        findsOneWidget,
      );
      final confirm = find.byKey(const ValueKey('human-remove-member-confirm'));
      expect(
        find.descendant(
          of: confirm,
          matching: find.text('Disconnect these computers and remove'),
        ),
        findsOneWidget,
      );

      // First confirm hits 409 member_has_computer -> shows error and reloads impact.
      await tester.tap(confirm);
      await frames(tester);
      expect(sentDeleteBodies.first, {
        'revokeComputers': true,
        'computerIds': ['c-1', 'c-2'],
      });
      expect(impactReads, 2);
      expect(confirm, findsOneWidget);
      expect(
        find.byKey(const ValueKey('member-removal-impact-computer-c-3')),
        findsOneWidget,
      );
      expect(find.text('Fresh Mac'), findsOneWidget);

      // Second confirm sends refreshed computerIds and closes.
      await tester.tap(confirm);
      await frames(tester);
      expect(sentDeleteBodies.last, {
        'revokeComputers': true,
        'computerIds': ['c-3'],
      });
      expect(confirm, findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'LeaveServerConfirmDialog blocks leave on attached Computers, navigates on Delete computer, shows handedOverComputers, and skips read for Guest',
    (tester) async {
      var leaveCalls = 0;
      var impactCalls = 0;
      var blockingImpact = true;
      final client = ScreenFixtureClient(
        (method, path, query) {
          if (method == 'GET' &&
              path == '/servers/s1/members/u-me/removal-impact') {
            impactCalls++;
            return {
              'computers': blockingImpact ? 1 : 0,
              'agents': blockingImpact ? 2 : 0,
              'othersAgents': 0,
              'computerNames': blockingImpact ? ['Mac mini'] : [],
              'blocking': blockingImpact,
              'attachedComputers': blockingImpact
                  ? [
                      {
                        'id': 'c-1',
                        'machineId': 'm-1',
                        'name': 'Mac mini',
                        'agentCount': 2,
                        'othersAgentCount': 0,
                      },
                    ]
                  : [],
              'handedOverComputers': [
                {'id': 'c-hand', 'machineId': 'm-hand', 'name': 'Lab Linux'},
              ],
            };
          }
          if (method == 'POST' && path == '/servers/s1/leave') {
            leaveCalls++;
            if (leaveCalls == 1) {
              blockingImpact = true;
              throw RaftApiException.response(
                'Delete your Computer first',
                status: 409,
                body: {
                  'code': 'member_has_computer',
                  'error': 'Delete your Computer first',
                },
              );
            }
            return {'ok': true};
          }
          return <String, dynamic>{};
        },
        user: {'id': 'u-me', 'name': 'me'},
        server: 's1',
      );
      final server = RaftRecord({
        'id': 's1',
        'name': 'Alpha',
        'slug': 'alpha',
        'role': 'member',
      });
      final workspace = WorkspaceController(client)
        ..servers = [server]
        ..server = server;
      addTearDown(workspace.dispose);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1000, 1400);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('zh')],
          home: Scaffold(body: ServerSettingsView(controller: workspace)),
        ),
      );
      await tester.pumpAndSettle();

      // Open Leave dialog while blocked by Mac mini + handed over Lab Linux.
      await tester.tap(find.byKey(const Key('server-danger-leave-button')));
      await tester.pumpAndSettle();

      expect(impactCalls, 1);
      expect(
        find.byKey(const ValueKey('member-removal-impact-computer-c-1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('member-removal-impact-handed-over')),
        findsOneWidget,
      );
      expect(find.textContaining('Lab Linux'), findsOneWidget);

      // Leave button is disabled while blocked.
      await tester.tap(
        find.byKey(const Key('server-leave-confirm-button')),
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();
      expect(leaveCalls, 0);

      // Tapping "Delete computer" closes dialog and navigates to RaftRoute.computer.
      await tester.tap(
        find.byKey(const ValueKey('member-removal-impact-delete-computer-c-1')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('server-leave-confirm-button')),
        findsNothing,
      );
      expect(workspace.location.route, RaftRoute.computer);
      expect(workspace.location.entityId, 'm-1');

      // Re-open with non-blocking impact, then server responds 409 member_has_computer -> reloads & blocks.
      blockingImpact = false;
      await tester.tap(find.byKey(const Key('server-danger-leave-button')));
      await tester.pumpAndSettle();
      expect(impactCalls, 2);
      await tester.tap(find.byKey(const Key('server-leave-confirm-button')));
      await tester.pumpAndSettle();
      expect(leaveCalls, 1);
      expect(impactCalls, 3);
      expect(
        find.byKey(const ValueKey('member-removal-impact-computer-c-1')),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // Guest skips removal-impact read and keeps Leave enabled immediately.
      workspace.server = RaftRecord({
        'id': 's1',
        'name': 'Alpha',
        'slug': 'alpha',
        'role': 'guest',
      });
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('zh')],
          home: Scaffold(
            body: LeaveServerConfirmDialog(
              workspace: workspace,
              serverId: 's1',
              serverName: 'Alpha',
              isGuest: true,
              onConfirm: () async {
                leaveCalls++;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(impactCalls, 3);
      await tester.tap(find.byKey(const Key('server-leave-confirm-button')));
      await tester.pumpAndSettle();
      expect(leaveCalls, 2);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'LeaveServerConfirmDialog stacks Delete computer cleanly at 390px and 2.0x text scale',
    (tester) async {
      final client = ScreenFixtureClient(
        (method, path, query) {
          if (method == 'GET' &&
              path == '/servers/s1/members/u-me/removal-impact') {
            return {
              'computers': 1,
              'agents': 2,
              'othersAgents': 1,
              'computerNames': ['Studio Mac mini'],
              'blocking': true,
              'attachedComputers': [
                {
                  'id': 'c-1',
                  'machineId': 'm-1',
                  'name': 'Studio Mac mini',
                  'agentCount': 2,
                  'othersAgentCount': 1,
                },
              ],
            };
          }
          return <String, dynamic>{};
        },
        user: {'id': 'u-me', 'name': 'me'},
        server: 's1',
      );
      final server = RaftRecord({
        'id': 's1',
        'name': 'Alpha',
        'slug': 'alpha',
        'role': 'member',
      });
      final workspace = WorkspaceController(client)
        ..servers = [server]
        ..server = server;
      addTearDown(workspace.dispose);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.reset);

      String? openedMachine;
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('en'), Locale('zh')],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: Scaffold(
            body: LeaveServerConfirmDialog(
              workspace: workspace,
              serverId: 's1',
              serverName: 'Alpha',
              isGuest: false,
              onConfirm: () async {},
              onOpenComputer: (id) => openedMachine = id,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final link = find.byKey(
        const ValueKey('member-removal-impact-delete-computer-c-1'),
      );
      expect(link, findsOneWidget);
      expect(
        tester.widget<RaftTextLink>(link).variant,
        RaftTextLinkVariant.muted,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(openedMachine, 'm-1');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
