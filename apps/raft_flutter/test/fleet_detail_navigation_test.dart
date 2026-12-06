import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/fleet_views.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/agent_panel_fixture.dart';

const _channelId = '11111111-1111-4111-8111-111111111111';
const _messageId = '22222222-2222-4222-8222-222222222222';

class _Workspace extends AgentPanelWorkspace {
  _Workspace(super.client, {super.routes});
  final jumps = <(String, String?)>[];
  @override
  Future<void> jumpToMessage(
    String channelId,
    String? messageId, {
    bool navigate = true,
    bool replaceEntry = false,
  }) async => jumps.add((channelId, messageId));
}

/// FleetDetail's navigation handlers (the agent profile's Info rows, Chat
/// rows and reminder chips), against a recording controller.
void main() {
  late _Workspace w;
  late AgentPanelClient client;
  var closed = 0;

  Future<void> open(
    WidgetTester tester, {
    required Map<String, Object? Function()> routes,
    AgentDetailTab tab = AgentDetailTab.profile,
    String role = 'owner',
    Set<String> flags = const {},
  }) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    closed = 0;
    client = AgentPanelClient()
      ..selectServer('s')
      ..flags.addAll(flags);
    w = _Workspace(client, routes: routes)
      ..server = RaftRecord({
        'id': 's',
        'name': 'Fixture',
        'slug': 'dev',
        'role': role,
      });
    addTearDown(() async {
      w.dispose();
      await client.stream.close();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme().copyWith(platform: TargetPlatform.linux),
        home: Scaffold(
          body: FleetDetail(
            controller: w,
            computers: false,
            initial: const {'id': 'a'},
            initialTab: tab,
            onClose: () => closed++,
            onLeaveForMessage: () => closed++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Map<String, Object?> agent() => {
    ...agentPanelAgent,
    'creator': {
      'id': 'bob',
      'type': 'human',
      'name': 'bob',
      'displayName': 'Bob',
      'avatarUrl': null,
    },
  };

  Map<String, Object? Function()> routes([Map<String, Object?>? extra]) => {
    '/agents': () => [agent()],
    '/agents/a': agent,
    '/servers/s/machines': () => {'machines': agentPanelMachines},
    '/agents/a/skills': () => {'global': [], 'workspace': []},
    '/agents/a/channels': () => {
      'channels': [
        {'id': 'c1', 'name': 'general', 'type': 'channel'},
      ],
    },
    '/agents/a/agent-dms': () => {'dms': []},
    '/reminders': () => {
      'reminders': [
        {
          'reminderId': 'r1',
          'title': 'Check',
          'fireAt': DateTime.now()
              .add(const Duration(hours: 2))
              .toUtc()
              .toIso8601String(),
          'status': 'scheduled',
          'ownerAgentId': 'a',
          'msgRef': '#general:2222',
          'msgPermalink':
              'https://app.raft.build/s/dev/channel/$_channelId?msg=$_messageId',
        },
      ],
    },
  };

  testWidgets('the creator opens their profile in place', (tester) async {
    await open(tester, routes: routes());
    final link = find.byKey(const ValueKey('agent-creator-link'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();
    expect(w.location.query('profile'), contains('bob'));
  });

  testWidgets('the Computer opens in the workspace', (tester) async {
    await open(tester, routes: routes());
    final link = find.byKey(const ValueKey('agent-computer-link'));
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();
    expect(w.location.route, RaftRoute.computer);
    expect(w.location.entityId, 'm1');
  });

  testWidgets('a channel row leaves the profile for that channel', (
    tester,
  ) async {
    await open(tester, routes: routes(), tab: AgentDetailTab.chat);
    await tester.tap(find.text('general'));
    await tester.pump();
    expect(w.jumps, [('c1', null)]);
    expect(closed, 1);
  });

  testWidgets('a reminder chip leaves the profile for the message', (
    tester,
  ) async {
    await open(tester, routes: routes(), tab: AgentDetailTab.reminders);
    await tester.tap(find.byKey(const ValueKey('reminder-msg-ref')));
    await tester.pump();
    expect(w.jumps, [(_channelId, _messageId)]);
    expect(closed, 1);
  });

  testWidgets("a Worker timeline's View message leaves the profile for it", (
    tester,
  ) async {
    String ago(int minutes) => DateTime.now()
        .toUtc()
        .subtract(Duration(minutes: minutes))
        .toIso8601String();
    await open(
      tester,
      routes: {
        ...routes(),
        '/agents/a/activity-log': () => <Object?>[],
        '/agents/a/workers': () => {
          'status': 'known',
          'ageMs': 0,
          'stale': false,
          'digest': 'd1',
          'workers': <Object?>[],
        },
        '/agents/a/workers/recent': () => {
          'workers': [
            {
              'launchId': 'worker-w1-abc',
              'worker': 'w1',
              'startedAt': ago(30),
              'endedAt': ago(5),
              'reason': 'done',
            },
          ],
        },
        '/agents/a/workers/worker-w1-abc/timeline': () => {
          'launchId': 'worker-w1-abc',
          'events': [
            {
              'seq': 1,
              'kind': 'delivered',
              'data': {'messageId': 'm1', 'sender': 'human', 'via': 'queued'},
              'occurredAt': ago(20),
            },
            {
              'seq': 2,
              'kind': 'delivered',
              'data': {'messageId': 'm2', 'sender': 'human', 'via': 'queued'},
              'occurredAt': ago(10),
            },
          ],
        },
        '/messages/context/m1': () => {
          'targetMessageId': 'm1',
          'messages': [
            {'id': 'm1', 'channelId': 'c1'},
          ],
        },
        '/channels/c1': () => {'id': 'c1', 'type': 'channel'},
        // A thread reply opens through its parent channel.
        '/messages/context/m2': () => {
          'targetMessageId': 'm2',
          'messages': [
            {'id': 'm2', 'channelId': 'th1'},
          ],
        },
        '/channels/th1': () => {
          'id': 'th1',
          'type': 'thread',
          'parentChannelId': 'c1',
          'parentMessageId': 'p1',
        },
      },
      tab: AgentDetailTab.activity,
      flags: const {'worker_v1'},
    );
    await tester.tap(find.byKey(const ValueKey('activity-view-subagents')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('w1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('worker-timeline-message-m1')));
    await tester.pumpAndSettle();
    expect(w.jumps, [('c1', 'm1')]);
    expect(closed, 1);
    await tester.tap(find.byKey(const ValueKey('worker-timeline-message-m2')));
    await tester.pumpAndSettle();
    expect(w.jumps.last, ('c1', 'm2'));
    expect(closed, 2);
  });
}
