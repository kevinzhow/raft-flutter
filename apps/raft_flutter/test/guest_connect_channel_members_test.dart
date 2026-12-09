import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture;

void main() {
  for (final (size, platform, refusedAfterCreate) in [
    (const Size(856, 944), TargetPlatform.android, false),
    (const Size(944, 856), TargetPlatform.android, false),
    (const Size(390, 844), TargetPlatform.linux, false),
    (const Size(390, 844), TargetPlatform.linux, true),
  ]) {
    testWidgets(
      'guest creates and connects from the member entry ($size, $platform, partial: $refusedAfterCreate)',
      (tester) async {
        final (workspace, api) = (await tester.runAsync(
          () => fixture('guest'),
        ))!;
        addTearDown(workspace.dispose);
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final channel = RaftChannel({
          'id': 'c1',
          'name': 'project',
          'type': 'private',
          'serverId': 's1',
          'joined': true,
          'channelCapabilities': {
            'addChannelMembers': false,
            'viewChannel': true,
          },
        });
        workspace.server = RaftRecord({
          'id': 's1',
          'name': 'Host',
          'role': 'guest',
        });
        workspace.channels = [channel];
        api.routes['GET /channels/c1/members'] = (_) => {
          'humans': [],
          'agents': [],
        };
        api.routes['GET /channels/c1/connect-my-servers'] = (_) => {
          'servers': [],
        };
        api.routes['GET /servers'] = (_) => [
          {'id': 's1', 'name': 'Host', 'role': 'guest'},
          {
            'id': 'new',
            'name': 'Fixture Team',
            'slug': 'fixture-team',
            'role': 'owner',
          },
        ];
        const createPath = 'POST /channels/c1/connect-new-server';
        const refusal = 'The host no longer has room for another server.';
        if (refusedAfterCreate) api.statuses[createPath] = 409;
        api.routes[createPath] = (_) => {
          'serverId': 'new',
          if (refusedAfterCreate) ...{
            'error': refusal,
            'code': 'joint_party_limit',
          } else
            'servers': [
              {'serverId': 'new', 'state': 'connecting'},
            ],
        };

        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme().copyWith(platform: platform),
            home: Scaffold(
              body: RaftToastHost(
                child: ChannelMembers(
                  controller: workspace,
                  channel: channel,
                  page: true,
                ),
              ),
            ),
          ),
        );
        try {
          await tester.pumpAndSettle();
          final entry = find
              .byKey(const ValueKey('add-member-open'))
              .hitTestable();
          expect(entry, findsOneWidget);
          await tester.tap(entry);
          await tester.pumpAndSettle();
          expect(
            find.byKey(const ValueKey('member-connect-dialog')),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('add-member-confirm')),
            findsNothing,
          );
          expect(
            find.textContaining("You're a guest in this channel"),
            findsOneWidget,
          );
          await tester.tap(find.text('Create a server and connect'));
          await tester.pumpAndSettle();

          final form = find.byKey(const ValueKey('member-connect-new-server'));
          final inputs = find.descendant(
            of: form,
            matching: find.byType(EditableText),
          );
          await tester.enterText(inputs.first, 'Fixture Team');
          await tester.pumpAndSettle();
          final create = find.descendant(
            of: form,
            matching: find.widgetWithText(RaftButton, 'Create'),
          );
          await tester.tap(create);
          await tester.pumpAndSettle();
          final requests = api.calls.where(
            (request) => request.path.endsWith('/connect-new-server'),
          );
          expect(requests.single.method, 'POST');
          expect(requests.single.data, {
            'name': 'Fixture Team',
            'slug': 'fixture-team',
          });
          if (refusedAfterCreate) {
            expect(
              find.text('Your new server Fixture Team was created.'),
              findsOneWidget,
            );
            expect(find.text(refusal), findsOneWidget);
            expect(tester.widget<RaftButton>(create).onPressed, isNull);
            expect(form, findsOneWidget);
            await tester.tap(find.text('Back'));
            await tester.pumpAndSettle();
            expect(find.text('Fixture Team'), findsOneWidget);
          } else {
            expect(form, findsNothing);
            expect(
              find.byKey(const ValueKey('add-member-confirm')),
              findsNothing,
            );
          }
          expect(requests, hasLength(1));
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      },
    );
  }
}
