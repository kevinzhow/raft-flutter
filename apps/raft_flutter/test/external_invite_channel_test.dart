import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_flutter/features/channel_joint_section.dart';
import 'package:raft_ui/raft_ui.dart' show RaftToastHost;

import 'support/joint_channel_fixture.dart' show fixture, host;

void main() {
  testWidgets(
    'member page previews and sends an external invite without a rollout flag',
    (tester) async {
      final (workspace, api) = (await tester.runAsync(fixture))!;
      addTearDown(workspace.dispose);
      final channel = RaftChannel({
        'id': 'c1',
        'serverId': 's1',
        'name': 'project',
        'type': 'private',
        'joined': true,
      });
      workspace.channels = [channel];
      workspace.server = RaftRecord({
        'id': 's1',
        'name': 'Alpha',
        'slug': 'alpha',
        'role': 'owner',
        'plan': 'free',
      });
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [],
        'agents': [],
      };
      api.routes['GET /channels/external-availability'] = (_) => {
        'freeLimitReached': false,
      };
      api.routes['GET /channels/c1/external-invites'] = (_) => {
        'invites': [],
        'slotsLeft': 1,
      };
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [],
      };
      api.routes['POST /channels/c1/external-invites/preview'] = (_) => {
        'valid': ['guest@example.invalid'],
        'invalid': ['bad-address'],
        'slotsLeft': 1,
      };
      api.routes['POST /channels/c1/external-invites'] = (_) => {
        'sent': [
          {'id': 'invite', 'email': 'guest@example.invalid'},
        ],
      };
      await tester.pumpWidget(
        host(
          ChannelMembers(channel: channel, controller: workspace, page: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite people outside Alpha'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('external-invite-emails')),
        'guest@example.invalid; bad-address',
      );
      await tester.pump();
      expect(
        find.text('This channel has 1 slot left. Remove 1 to continue.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(
        api.calls.map((call) => '${call.method} ${call.path}'),
        contains('POST /channels/c1/external-invites/preview'),
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((text) => text.data)
            .whereType<String>()
            .join(' | '),
      );
      expect(find.text('Not an email address'), findsOneWidget);
      expect(
        api.calls.where(
          (call) =>
              call.path == '/channels/c1/external-invites' &&
              call.method == 'POST',
        ),
        isEmpty,
      );
      await tester.tap(find.text('Invite'));
      await tester.pumpAndSettle();

      final send = api.calls.singleWhere(
        (call) =>
            call.path == '/channels/c1/external-invites' &&
            call.method == 'POST',
      );
      expect(send.data, {
        'emails': ['guest@example.invalid'],
      });
      expect(
        find.byKey(const ValueKey('add-external-member-dialog')),
        findsNothing,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'invite review hides account status and sends only reviewed recipients',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final (workspace, api) = (await tester.runAsync(
        () => fixture('owner', 'SELF@EXAMPLE.INVALID'),
      ))!;
      addTearDown(workspace.dispose);
      final channel = RaftChannel({
        'id': 'c1',
        'serverId': 's1',
        'name': 'project',
        'type': 'joint',
        'jointRole': 'host',
        'joined': true,
      });
      workspace.channels = [channel];
      workspace.server = RaftRecord({
        'id': 's1',
        'name': 'Alpha',
        'role': 'owner',
      });
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [],
        'agents': [],
      };
      api.routes['GET /channels/c1/external-invites'] = (_) => {
        'invites': [],
        'slotsLeft': 0,
      };
      api.routes['GET /channels/external-connect-servers'] = (_) => {
        'servers': [],
      };
      api.routes['POST /channels/c1/external-invites/preview'] = (_) => {
        'valid': ['outside@example.invalid', 'self@example.invalid'],
        'self': ['alias@example.invalid'],
        'duplicates': ['outside@example.invalid'],
        'alreadyMembers': ['member@example.invalid'],
        'alreadyInChannel': ['in-channel@example.invalid'],
        'alreadyInChannelMembers': ['in-channel@example.invalid'],
        'guestsElsewhere': [
          {
            'email': 'another-guest@example.invalid',
            'channelName': 'other-room',
          },
        ],
        'slotsLeft': 2,
      };
      api.routes['POST /channels/c1/external-invites'] = (_) => {
        'sent': [
          {'id': 'sent', 'email': 'outside@example.invalid'},
        ],
      };
      await tester.pumpWidget(
        host(
          ChannelMembers(channel: channel, controller: workspace, page: true),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite people outside Alpha'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('external-invite-emails')),
        'outside@example.invalid SELF@EXAMPLE.INVALID alias@example.invalid '
        'outside@example.invalid member@example.invalid in-channel@example.invalid '
        'another-guest@example.invalid',
      );
      await tester.pump();
      expect(
        find.text(
          'This channel is full. Withdraw an open invite, remove a guest or disconnect a server to make room.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      expect(find.text('Invited by email'), findsOneWidget);
      expect(find.text('Not sent'), findsOneWidget);
      expect(find.text('outside@example.invalid'), findsOneWidget);
      expect(find.textContaining('other-room'), findsNothing);
      expect(find.text("That's you"), findsNWidgets(2));
      expect(find.text('This fills the channel.'), findsOneWidget);
      await tester.tap(find.text('Invite'));
      await tester.pumpAndSettle();
      final send = api.calls.singleWhere(
        (call) =>
            call.method == 'POST' &&
            call.path == '/channels/c1/external-invites',
      );
      expect(send.data, {
        'emails': [
          'outside@example.invalid',
          'another-guest@example.invalid',
          'member@example.invalid',
          'in-channel@example.invalid',
        ],
        'connectInviteMemberEmails': [
          'member@example.invalid',
          'in-channel@example.invalid',
        ],
      });
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('refused invite mutations show each server sentence', (
    tester,
  ) async {
    final (workspace, api) = (await tester.runAsync(fixture))!;
    addTearDown(workspace.dispose);
    final channel = RaftChannel({
      'id': 'c1',
      'serverId': 's1',
      'name': 'project',
      'type': 'private',
      'joined': true,
    });
    workspace.channels = [channel];
    workspace.server = RaftRecord({
      'id': 's1',
      'name': 'Alpha',
      'role': 'owner',
    });
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': [],
      'agents': [],
    };
    api.routes['GET /channels/c1/external-invites'] = (_) => {
      'invites': [
        {'id': 'pending', 'email': 'pending@example.invalid'},
      ],
    };
    api.routes['GET /channels/external-connect-servers'] = (_) => {
      'servers': [],
    };
    api.routes['POST /channels/c1/external-invites/preview'] = (_) => {
      'valid': ['guest@example.invalid'],
    };
    void refuse(String request, String sentence) {
      api.statuses[request] = 409;
      api.routes[request] = (_) => {
        'error': sentence,
        'code': 'new_invite_refusal',
      };
    }

    const send = 'Only the new invite policy owner can send this invite.';
    const resend = 'The original recipient requested no further emails.';
    const withdraw = 'An approver is already reviewing this invite.';
    refuse('POST /channels/c1/external-invites', send);
    refuse('POST /channels/c1/external-invites/pending/resend', resend);
    refuse('DELETE /channels/c1/external-invites/pending', withdraw);

    await tester.pumpWidget(
      host(
        RaftToastHost(
          child: ChannelMembers(
            channel: channel,
            controller: workspace,
            page: true,
          ),
        ),
      ),
    );
    try {
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite people outside Alpha'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('external-invite-emails')),
        'guest@example.invalid',
      );
      await tester.pump();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Invite'));
      await tester.pumpAndSettle();
      expect(find.text(send), findsOneWidget);
      await tester.tap(find.text('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(
        tester.getCenter(find.byKey(const ValueKey('external-invite-pending'))),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Resend invite'));
      await tester.pumpAndSettle();
      expect(find.text(resend), findsOneWidget);
      await tester.tap(find.byTooltip('Withdraw invite'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Withdraw'));
      await tester.pumpAndSettle();
      expect(find.text(withdraw), findsOneWidget);
      expect(find.text('Withdraw invite?'), findsOneWidget);
    } finally {
      await tester.pumpWidget(const SizedBox());
    }
  });
  for (final legacy in [false, true]) {
    testWidgets(
      legacy
          ? 'legacy peer rows cannot be disconnected'
          : 'known active peer can be disconnected without a rollout flag',
      (tester) async {
        final (workspace, api) = (await tester.runAsync(fixture))!;
        addTearDown(workspace.dispose);
        final channel = RaftChannel({
          'id': 'c1',
          'serverId': 's1',
          'name': 'project',
          'type': 'joint',
          'jointRole': 'host',
          'joined': true,
          'channelCapabilities': {'federateChannels': true},
          if (legacy)
            'jointPeerServerSlug': 'beta'
          else
            'jointServers': [
              {
                'serverId': 's1',
                'serverSlug': 'alpha',
                'role': 'host',
                'isCurrentServer': true,
                'status': 'active',
                'serverName': 'Alpha',
              },
              {
                'serverId': 's2',
                'serverSlug': 'beta',
                'role': 'participant',
                'status': 'active',
                'serverName': 'Beta',
              },
            ],
        });
        workspace.channels = [channel];
        api.routes['POST /channels/c1/joint-servers/s2/disconnect'] = (_) => {
          'ok': true,
        };
        api.routes['GET /channels/c1'] = (_) => channel.json;
        await tester.pumpWidget(
          host(ChannelJointSection(controller: workspace, channelId: 'c1')),
        );
        await tester.pumpAndSettle();
        final disconnect = find.byKey(
          ValueKey(legacy ? 'joint-disconnect-beta' : 'joint-disconnect-s2'),
        );
        if (!legacy) {
          expect(disconnect, findsOneWidget);
          await tester.tap(disconnect);
          await tester.pumpAndSettle();
          expect(find.text('Disconnect Beta?'), findsOneWidget);
          expect(
            api.calls.where((call) => call.path.endsWith('/disconnect')),
            isEmpty,
          );
          await tester.tap(find.text('Disconnect Beta'));
          await tester.pumpAndSettle();
          expect(
            api.calls.where(
              (call) =>
                  call.method == 'POST' &&
                  call.path == '/channels/c1/joint-servers/s2/disconnect',
            ),
            hasLength(1),
          );
        } else {
          expect(disconnect, findsNothing);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
