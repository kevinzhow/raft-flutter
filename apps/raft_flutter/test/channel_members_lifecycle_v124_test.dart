import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/joint_channel_fixture.dart' show fixture, host;

void main() {
  testWidgets(
    'removing the local side explains the remaining joint membership',
    (t) async {
      final (w, api) = (await t.runAsync(() => fixture()))!;
      addTearDown(w.dispose);
      addTearDown(w.client.dispose);
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final channel = RaftChannel({
        'id': 'c1',
        'name': 'partners',
        'type': 'joint',
        'serverId': 's1',
        'channelCapabilities': {'removeChannelMembers': true},
      });
      w.channels = [channel];
      var removedLocally = false;
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': [
          {
            'userId': 'bob',
            'name': 'bob',
            'displayName': 'Bob',
            'serverId': removedLocally ? 's2' : 's1',
          },
        ],
        'agents': [],
      };
      api.routes['DELETE /channels/c1/members/user/bob'] = (_) {
        removedLocally = true;
        return {
          'stillInChannel': {
            'through': [
              {'id': 's2', 'name': 'North'},
              {'id': 's3', 'name': 'West'},
            ],
            'text': 'Server fallback',
          },
        };
      };
      final toast = RaftToastController();
      addTearDown(toast.dispose);
      await t.pumpWidget(
        host(
          RaftToastHost(
            controller: toast,
            child: ChannelMembers(controller: w, channel: channel, page: true),
          ),
        ),
      );
      await t.pumpAndSettle();
      const removeKey = ValueKey('member-page-row-human-bob-remove');
      await t.tap(find.byKey(removeKey));
      await t.pumpAndSettle();
      final dialog = find.byKey(const ValueKey('channel-member-remove-dialog'));
      await t.tap(
        find.descendant(of: dialog, matching: find.text('Remove member')).last,
      );
      await t.pumpAndSettle();
      expect(removedLocally, isTrue);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.byKey(removeKey), findsNothing);
      await t.pump(const Duration(seconds: 6));
      final title = toast.title;
      final tone = toast.tone;
      await t.pump(const Duration(seconds: 2));
      final expired = toast.title == null;
      await t.pumpWidget(const SizedBox.shrink());
      expect(
        title,
        'Bob is still in the channel through North and West. Only your server’s side of their membership was removed.',
      );
      expect(tone, RaftToastRecipeTone.info);
      expect(expired, isTrue);
    },
  );

  testWidgets(
    'a rejected add marks the choices and a corrected retry clears it',
    (t) async {
      final (w, api) = (await t.runAsync(() => fixture()))!;
      addTearDown(w.dispose);
      addTearDown(w.client.dispose);
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final channel = RaftChannel({
        'id': 'c1',
        'name': 'work',
        'type': 'channel',
        'channelCapabilities': {'addChannelMembers': true},
      });
      w.channels = [channel];
      const path = 'POST /channels/c1/members/batch';
      var joined = false;
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': const [],
        'agents': [
          if (joined) {'id': 'a1', 'name': 'Cindy'},
        ],
      };
      api.routes[path] = (request) {
        if (api.statuses[path] == 409) return {'error': 'Refused'};
        expect(request.data, {
          'userIds': [],
          'agentIds': ['a1'],
        });
        joined = true;
        return <String, dynamic>{};
      };
      api.statuses[path] = 409;
      await t.pumpWidget(
        host(
          ChannelMembers(
            controller: w,
            channel: channel,
            page: true,
            startInAdd: true,
          ),
        ),
      );
      await t.pumpAndSettle();
      Finder key(String value) => find.byKey(ValueKey(value));
      final confirm = key('add-member-confirm');
      await t.tap(key('add-candidate-agent:a1'));
      await t.tap(key('add-candidate-human:bob'));
      await t.pumpAndSettle();
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(
        find.text('None of the selected members could be added.'),
        findsOneWidget,
      );
      expect(find.text('Failed to add'), findsNWidgets(2));
      await t.tap(find.bySemanticsLabel('Deselect Bob'));
      await t.pumpAndSettle();
      expect(
        find.text('None of the selected members could be added.'),
        findsNothing,
      );
      expect(find.text('Failed to add'), findsOneWidget);
      api.statuses.remove(path);
      await t.tap(confirm);
      await t.pumpAndSettle();
      expect(joined, isTrue);
      expect(find.text('Failed to add'), findsNothing);
      expect(key('member-page-row-agent-a1'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('mounted member roster follows a changed channel', (t) async {
    final (w, api) = (await t.runAsync(() => fixture()))!;
    addTearDown(w.dispose);
    addTearDown(w.client.dispose);
    final channels = [
      for (final id in ['c1', 'c2'])
        RaftChannel({'id': id, 'name': id, 'type': 'channel'}),
    ];
    w.channels = channels;
    for (var i = 0; i < channels.length; i++) {
      final channel = channels[i];
      api.routes['GET /channels/${channel.id}/members'] = (_) => {
        'humans': [
          for (var n = 0; n <= i; n++)
            {'id': '${channel.id}-$n', 'name': '${channel.id} person $n'},
        ],
        'agents': <dynamic>[],
      };
    }
    Widget view(RaftChannel channel) =>
        host(ChannelMembers(controller: w, channel: channel));
    await t.pumpWidget(view(channels[0]));
    await t.pumpAndSettle();
    expect(find.text('c1 person 0'), findsOneWidget);
    await t.pumpWidget(view(channels[1]));
    await t.pumpAndSettle();
    expect(find.text('c2 person 0'), findsOneWidget);
    expect(find.text('c1 person 0'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('member picker filters the signed-in user by channel roster', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture()))!;
    addTearDown(w.dispose);
    addTearDown(w.client.dispose);
    final channels = [
      for (final id in ['c1', 'c2'])
        RaftChannel({
          'id': id,
          'name': id,
          'type': 'channel',
          'channelCapabilities': {'addChannelMembers': true},
        }),
    ];
    w.channels = channels;
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': const [],
      'agents': const [],
    };
    api.routes['GET /channels/c2/members'] = (_) => {
      'humans': [
        {'userId': 'alice', 'name': 'Self'},
      ],
      'agents': const [],
    };
    Widget view(RaftChannel channel) =>
        host(ChannelMembers(controller: w, channel: channel, startInAdd: true));
    await t.pumpWidget(view(channels.first));
    await t.pumpAndSettle();
    expect(find.text('Self'), findsOneWidget);
    await t.pumpWidget(view(channels.last));
    await t.pumpAndSettle();
    expect(find.text('Self'), findsNothing);
    expect(find.text('Bob'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'the existing-channel picker only offers guests bound to that private channel',
    (t) async {
      final (w, api) = (await t.runAsync(() => fixture()))!;
      addTearDown(w.dispose);
      addTearDown(w.client.dispose);
      RaftChannel channel(String type) => RaftChannel({
        'id': 'c1',
        'name': 'work',
        'type': type,
        'channelCapabilities': {'addChannelMembers': true},
      });
      api.routes['GET /servers/s1/members'] = (_) => [
        {'userId': 'bob', 'name': 'Bob', 'role': 'member'},
        {
          'userId': 'same',
          'name': 'Same room guest',
          'role': 'guest',
          'guestChannel': {'id': 'c1'},
        },
        {
          'userId': 'other',
          'name': 'Other room guest',
          'role': 'guest',
          'guestChannel': {'id': 'c2'},
        },
        {'userId': 'unknown', 'name': 'Unbound guest', 'role': 'guest'},
      ];
      api.routes['GET /channels/c1/members'] = (_) => {
        'humans': <Object>[],
        'agents': <Object>[],
      };
      Future<void> show(String type) async {
        final current = channel(type);
        w.channels = [current];
        await t.pumpWidget(
          host(
            ChannelMembers(controller: w, channel: current, startInAdd: true),
          ),
        );
        await t.pumpAndSettle();
      }

      try {
        await show('private');
        expect(find.text('Bob'), findsOneWidget);
        expect(find.text('Same room guest'), findsOneWidget);
        expect(find.text('Other room guest'), findsNothing);
        expect(find.text('Unbound guest'), findsNothing);
        await t.tap(find.text('Same room guest'));
        await t.pumpAndSettle();
        expect(find.text('Add Selected (1)'), findsOneWidget);
        await show('joint');
        expect(find.text('human:same'), findsNothing);
        expect(find.text('Add Selected (1)'), findsNothing);
        expect(find.text('Bob'), findsOneWidget);
        expect(find.text('Same room guest'), findsNothing);
        expect(find.text('Other room guest'), findsNothing);
        expect(find.text('Unbound guest'), findsNothing);
      } finally {
        await t.pumpWidget(const SizedBox.shrink());
      }
    },
  );

  testWidgets('new agent names preserve an internal @ exactly as typed', (
    t,
  ) async {
    final (w, api) = (await t.runAsync(() => fixture()))!;
    addTearDown(w.dispose);
    addTearDown(w.client.dispose);
    final channel = RaftChannel({
      'id': 'c1',
      'name': 'work',
      'type': 'channel',
      'channelCapabilities': {'addChannelMembers': true},
    });
    w.channels = [channel];
    api.routes['GET /channels/c1/members'] = (_) => {
      'humans': [],
      'agents': [],
    };
    String? received;
    t.view.physicalSize = const Size(1280, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      host(
        ChannelMembers(
          controller: w,
          channel: channel,
          startInAdd: true,
          createAgentForm: (context, w, {initialName}) async {
            received = initialName;
            return null;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'deploy@bot');
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('add-member-create-agent-entry')));
    await t.pumpAndSettle();
    expect(received, 'deploy@bot');
    await t.pumpWidget(const SizedBox.shrink());
  });
}
