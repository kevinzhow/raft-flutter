import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/message_action_card.dart';
import 'package:raft_ui/raft_ui.dart';

import 'action_card_spec_test.dart' show copy, metadata, message, node;
import 'support/joint_channel_fixture.dart' show fixture;

void main() {
  for (final (role, addresses, decline, size, platform) in [
    ('owner', 1, false, const Size(856, 944), TargetPlatform.android),
    ('owner', 0, false, const Size(944, 856), TargetPlatform.android),
    ('owner', 1, true, const Size(390, 844), TargetPlatform.linux),
    ('member', 1, false, const Size(390, 844), TargetPlatform.linux),
  ]) {
    testWidgets(
      'external invite card uses a private read and a real receipt ($role, $addresses, $decline)',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final (workspace, api) = (await tester.runAsync(() => fixture(role)))!;
        addTearDown(workspace.dispose);
        final channel = RaftChannel({
          'id': 'c1',
          'name': 'project',
          'type': 'joint',
          'serverId': 's1',
          'joined': true,
          'jointRole': 'host',
          'jointServers': [
            {'serverId': 's1', 'role': 'host', 'status': 'active'},
          ],
        });
        workspace.channels = [channel];
        workspace.server = RaftRecord({
          'id': 's1',
          'role': role,
          'name': 'Host',
        });
        workspace.servers = [
          workspace.server!,
          RaftRecord({'id': 's2', 'role': 'owner', 'name': 'Beta'}),
        ];
        const email = 'invited@example.invalid';
        final card = {
          'catalog': 'action-card.v1',
          'title': copy('Invite to project'),
          'spec': {
            'root': 'root',
            'elements': {
              'root': node('Text', {'text': 'Invitation proposal'}),
            },
          },
        };
        final action = {
          'type': 'channel:invite_external',
          'channel': 'c1',
          'addresses': addresses,
        };
        final initial = metadata(card, extra: {'action': action});
        const readPath = '/actions/m1/external-invite-addresses';
        const markPath = '/actions/m1/mark-executed';
        const closePath = '/actions/m1/close';
        api.routes['GET $readPath'] = (_) => {
          'emails': [if (addresses != 0) email],
        };
        api.routes['POST $markPath'] = (_) => {
          'messageId': 'm1',
          'metadata': {
            ...initial,
            'state': 'executed',
            'executedByUserName': 'Rory',
            'result': {
              'kind': 'external-invites',
              'channelId': 'c1',
              'addresses': addresses,
            },
          },
        };
        api.routes['POST $closePath'] = (_) => {
          'messageId': 'm1',
          'metadata': {
            ...initial,
            'state': 'expired',
            'closedAt': '2026-12-09T00:00:00Z',
            'closedBy': {'userId': 'alice', 'handle': 'Rory'},
          },
        };
        api.routes['GET /channels/external-connect-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /channels/c1/connect-my-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /channels/c1'] = (_) => channel.json;
        api.routes['POST /channels/c1/connect-my-servers'] = (_) => {
          'servers': [
            {'serverId': 's2', 'state': 'connected'},
          ],
        };
        api.routes['POST /channels/c1/external-invites/preview'] = (_) => {
          'valid': [email],
          'slotsLeft': 4,
        };
        api.routes['POST /channels/c1/external-invites'] = (_) => {
          'sent': [
            {'id': 'invite', 'email': email},
          ],
        };

        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: platform),
            home: Scaffold(
              body: MessageActionCard(
                controller: workspace,
                message: message(initial),
              ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          expect(find.text('Invite to project'), findsOneWidget);
          expect(find.text(email), findsNothing);
          expect(api.calls.where((call) => call.path == readPath), isEmpty);
          final open = find.text(
            addresses == 0 ? 'Connect servers' : 'Invite people',
          );
          final declineButton = find.text('Decline');
          if (role == 'member') {
            expect(open, findsNothing);
            expect(declineButton, findsNothing);
            return;
          }
          if (decline) {
            await tester.tap(declineButton);
            await tester.pumpAndSettle();
            expect(
              api.calls.where((call) => call.path == closePath),
              hasLength(1),
            );
            expect(
              api.calls.where(
                (call) => call.path == readPath || call.path == markPath,
              ),
              isEmpty,
            );
            expect(
              find.textContaining('Declined by', findRichText: true),
              findsOneWidget,
            );
            return;
          }
          await tester.tap(open);
          await tester.pumpAndSettle();
          expect(
            api.calls.where((call) => call.path == readPath),
            hasLength(1),
          );
          expect(api.calls.where((call) => call.path == markPath), isEmpty);
          if (addresses == 0) {
            expect(
              find.byKey(const ValueKey('external-invite-emails')),
              findsNothing,
            );
            await tester.tap(find.text('Beta'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Connect'));
          } else {
            expect(find.text(email), findsOneWidget);
            await tester.tap(find.text('Next'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Invite'));
          }
          await tester.pumpAndSettle();
          expect(api.calls.singleWhere((call) => call.path == markPath).data, {
            'result': {
              'kind': 'external-invites',
              'channelId': 'c1',
              'addresses': addresses,
            },
            'expectedConfirmationVersion': 7,
          });
          expect(find.text(email), findsNothing);
          expect(
            find.textContaining('Handled by', findRichText: true),
            findsOneWidget,
          );
        } finally {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        }
      },
    );
  }
}
