import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_flutter/features/external_invite_channel_dialog.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture;

void main() {
  for (final (size, platform, allowed, scenario) in [
    (const Size(856, 944), TargetPlatform.android, true, 'normal'),
    (const Size(944, 856), TargetPlatform.android, true, 'normal'),
    (const Size(390, 844), TargetPlatform.linux, true, 'partial'),
    (const Size(390, 844), TargetPlatform.linux, true, 'archive'),
    (const Size(390, 844), TargetPlatform.linux, true, 'unjoined'),
    (const Size(390, 844), TargetPlatform.linux, false, 'permission'),
  ]) {
    testWidgets(
      'public invite connection preserves draft and checks privacy permission ($size, $platform, $scenario)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final (workspace, api) = (await tester.runAsync(
          () => fixture(allowed ? 'owner' : 'member'),
        ))!;
        addTearDown(workspace.dispose);
        final channel = RaftChannel({
          'id': 'c1',
          'serverId': 's1',
          'name': 'project',
          'type': 'channel',
          'joined': scenario != 'unjoined',
          'channelCapabilities': {'federateChannels': allowed},
        });
        const otherData = {
          'id': 's2',
          'name': 'Beta',
          'slug': 'beta',
          'role': 'owner',
        };
        const retryData = {
          'id': 's3',
          'name': 'Gamma',
          'slug': 'gamma',
          'role': 'owner',
        };
        const hiddenData = {
          'id': 's4',
          'name': 'Approval required',
          'slug': 'approval',
          'role': 'owner',
        };
        final partial = scenario == 'partial';
        workspace.channels = [channel];
        workspace.server = RaftRecord({
          'id': 's1',
          'name': 'Host',
          'role': allowed ? 'owner' : 'member',
          'plan': 'pro',
        });
        workspace.servers = [
          workspace.server!,
          RaftRecord(otherData),
          if (partial) RaftRecord(retryData),
          if (partial) RaftRecord(hiddenData),
        ];
        api.routes['GET /channels/c1/members'] = (_) => {
          'humans': [],
          'agents': [],
        };
        api.routes['GET /channels/c1/external-invites'] = (_) => {
          'invites': [],
        };
        api.routes['GET /channels/external-connect-servers'] = (_) => {
          'servers': [
            {...otherData, 'canConnectDirectly': true},
            if (partial) {...retryData, 'canConnectDirectly': true},
            {...hiddenData, 'canConnectDirectly': false, 'needsApproval': true},
          ],
        };
        const connectPath = '/channels/c1/external-connect-servers';
        final requests = <Object?>[];
        api.routes['POST $connectPath'] = (request) {
          requests.add(request.data);
          if (scenario == 'archive') {
            return {
              'code': 'channel_archived',
              'error': 'This channel is archived.',
            };
          }
          return {
            'servers': [
              if (!partial || requests.length == 1)
                {'serverId': 's2', 'state': 'connected'},
              if (partial)
                requests.length == 1
                    ? {
                        'serverId': 's3',
                        'state': 'refused',
                        'error': 'Try again later.',
                      }
                    : {'serverId': 's3', 'state': 'connected'},
            ],
          };
        };
        if (scenario == 'archive') api.statuses['POST $connectPath'] = 409;
        api.routes['GET /channels/c1'] = (_) => {
          ...channel.json,
          if (partial && requests.isNotEmpty) ...{
            'type': 'joint',
            'jointRole': 'host',
          },
          if (scenario == 'archive' && requests.isNotEmpty)
            'archivedAt': '2026-12-09T12:00:00Z',
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: platform),
            home: Scaffold(
              body: allowed
                  ? ChannelMembers(
                      controller: workspace,
                      channel: channel,
                      page: true,
                    )
                  : Builder(
                      builder: (context) => RaftButton(
                        label: 'Open fixture',
                        onPressed: () => showExternalInviteDialog(
                          context,
                          workspace,
                          channel,
                        ),
                      ),
                    ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(allowed ? 'Invite people outside Host' : 'Open fixture'),
          );
          await tester.pumpAndSettle();
          final emailField = find.byKey(
            const ValueKey('external-invite-emails'),
          );
          await tester.enterText(emailField, 'draft@example.invalid');
          await tester.pump();
          final link = find.byKey(
            const ValueKey('external-invite-connect-servers'),
          );
          await tester.tap(link);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('member-connect-dialog')),
            findsOneWidget,
          );
          expect(find.text('Approval required'), findsNothing);
          expect(find.text('Beta'), findsOneWidget);
          final connect = find.widgetWithText(RaftButton, 'Connect');
          if (scenario == 'unjoined') {
            expect(
              find.textContaining('Join this channel first.'),
              findsOneWidget,
            );
            expect(tester.widget<RaftButton>(connect).onPressed, isNull);
          } else if (allowed) {
            expect(
              find.text('#project will become private once connected.'),
              findsOneWidget,
            );
            expect(tester.widget<RaftButton>(connect).onPressed, isNull);
          } else {
            expect(
              find.text(
                '#project is public. Ask an owner or admin to make it private first.',
              ),
              findsOneWidget,
            );
            expect(connect, findsNothing);
          }
          final back = find.widgetWithText(RaftButton, 'Back');
          if (scenario == 'normal') {
            expect(
              tester.widget<RaftButton>(back).tone,
              RaftButtonRecipeVariant.ghost,
            );
          }
          await tester.tap(back);
          await tester.pumpAndSettle();
          expect(find.text('draft@example.invalid'), findsOneWidget);
          expect(
            api.calls.where(
              (call) => call.path == connectPath && call.method == 'POST',
            ),
            isEmpty,
          );
          if (!allowed || scenario == 'unjoined') return;
          await tester.tap(link);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Beta'));
          await tester.pumpAndSettle();
          if (partial) {
            await tester.tap(find.text('Gamma'));
            await tester.pumpAndSettle();
            await tester.tap(
              find.widgetWithText(RaftButton, 'Connect 2 servers'),
            );
            await tester.pumpAndSettle();
            expect(workspace.channels.single.type, 'joint');
            expect(
              find.textContaining('Ask an owner or admin to make it private'),
              findsNothing,
            );
            expect(find.text('Approval required'), findsNothing);
            expect(find.text('Connected just now'), findsOneWidget);
            expect(find.widgetWithText(RaftButton, 'Close'), findsOneWidget);
            expect(tester.widget<RaftButton>(connect).onPressed, isNotNull);
            await tester.tap(connect);
            await tester.pumpAndSettle();
            expect(requests, [
              {
                'serverIds': ['s2', 's3'],
                'makePrivate': true,
              },
              {
                'serverIds': ['s3'],
                'makePrivate': true,
              },
            ]);
            expect(emailField, findsNothing);
            return;
          }
          await tester.tap(connect);
          await tester.pumpAndSettle();
          if (scenario == 'archive') {
            expect(workspace.channels.single.archived, isTrue);
            expect(
              find.textContaining('Ask an owner or admin to make it private'),
              findsNothing,
            );
            expect(tester.widget<RaftButton>(connect).onPressed, isNull);
            expect(requests, hasLength(1));
            return;
          }
          final request = api.calls.singleWhere(
            (call) => call.path == connectPath && call.method == 'POST',
          );
          expect(request.data, {
            'serverIds': ['s2'],
            'makePrivate': true,
          });
          expect(emailField, findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
