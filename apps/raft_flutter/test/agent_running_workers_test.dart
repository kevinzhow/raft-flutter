// Web 1.45 store/agentRunningWorkers.ts, events/activityTypedCarriers.ts and
// socketBridge.ts: an agent whose Workers are running reads "Working through
// a Worker" with the busy light; a Guest or another server's agent gets
// presence only, never the count.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/agent_token_usage.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/agent_avatar_projection.dart';
import 'package:raft_flutter/features/agent_metadata_projection.dart';
import 'package:raft_flutter/features/agent_status_state.dart';
import 'package:raft_flutter/features/channel_members.dart';
import 'package:raft_flutter/features/computer_detail_view.dart'
    show computerAgentDotActivity;
import 'package:raft_flutter/features/desktop_directory_view.dart';
import 'package:raft_flutter/features/desktop_navigation_policy.dart';
import 'package:raft_flutter/features/members_usage_table.dart';
import 'package:raft_flutter/features/message_agent_presentation.dart';
import 'package:raft_flutter/features/message_reference_directory.dart';
import 'package:raft_ui/raft_ui.dart';

import 'message_agent_presentation_test.dart' show accepted;
import 'message_presentation_test.dart' show fixture;

String text(Map<String, dynamic> row, {Map? live, String? viewer}) =>
    agentDisplayText(
      agentRowAmbientDisplay(row, live: live, viewerServerId: viewer),
    );

RaftPresence light(Map<String, dynamic> row) =>
    agentAvatarPresence(agentRowAmbientDisplay(row))!.light;

const online = <String, dynamic>{
  'id': 'a',
  'name': 'niko',
  'serverId': 's',
  'status': 'active',
  'activity': 'online',
  'activityDetailKind': 'idle',
};

class _DirectoryClient extends RaftClient {
  _DirectoryClient()
    : super(
        origin: 'https://fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'self'});
    selectServer('s');
  }
  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      path == '/agents'
      ? [
          {...online, 'runningWorkers': 2},
        ]
      : [];
}

void main() {
  group('display state', () {
    test('online with Workers reads the count and the busy light', () {
      expect(
        text({...online, 'runningWorkers': 1}),
        'Working through a Worker',
      );
      expect(
        text({...online, 'runningWorkers': 3}),
        'Working through 3 Workers',
      );
      expect(light({...online, 'runningWorkers': 2}), RaftPresence.busy);
      expect(text(online), 'Online');
      expect(light(online), RaftPresence.online);
      // The members page counts it as working (Web membersWorkingCount).
      expect(
        agentIsBusy(agentRowAmbientDisplay({...online, 'runningWorkers': 1})),
        isTrue,
      );
      expect(agentIsBusy(agentRowAmbientDisplay(online)), isFalse);
    });

    test('its own state, an error, offline or a hold comes first', () {
      expect(
        text({...online, 'activity': 'thinking', 'runningWorkers': 2}),
        'Thinking…',
      );
      expect(
        text({...online, 'activity': 'offline', 'runningWorkers': 2}),
        'Offline',
      );
      expect(
        light({...online, 'activity': 'offline', 'runningWorkers': 2}),
        RaftPresence.offline,
      );
      expect(
        text({...online, 'activity': 'error', 'runningWorkers': 2}),
        'Error',
      );
      expect(
        text({
          ...online,
          'runningWorkers': 2,
          'credentialHold': {'reason': 'billing'},
        }),
        'Online',
      );
      expect(
        text({
          ...online,
          'runningWorkers': 2,
          'deliveryHold': {'reason': 'credential_invalid'},
        }),
        'Online',
      );
      expect(
        text({
          ...online,
          'runningWorkers': 2,
          'raftCredentialHold': {'reason': 'raft_credential_refused'},
        }),
        'Online',
      );
      expect(
        text({
          ...online,
          'runningWorkers': 2,
          'blockedReason': 'computer_access_revoked',
        }),
        startsWith('Computer access revoked'),
      );
    });

    test('a non-count or zero is none', () {
      for (final bad in [0, -1, 1.5, '2', null]) {
        expect(
          text({...online, 'runningWorkers': bad}),
          'Online',
          reason: '$bad',
        );
      }
    });

    test('a newer live frame states its own Workers; without them, none', () {
      final row = {...online, 'runningWorkers': 2};
      expect(text(row, live: {'activity': 'online'}), 'Online');
      expect(
        text(row, live: {'activity': 'online', 'runningWorkers': 4}),
        'Working through 4 Workers',
      );
    });

    test('a Guest and another server\'s agent get presence only', () {
      // A Guest reads every agent as the channel_summary projection.
      expect(
        text({
          ...online,
          'runningWorkers': 1,
          'profileProjection': 'channel_summary',
        }),
        'Working through Workers',
      );
      expect(
        text({
          ...online,
          'serverId': 'other',
          'runningWorkers': 5,
        }, viewer: 's'),
        'Working through Workers',
      );
      expect(
        text({...online, 'runningWorkers': 5}, viewer: 's'),
        'Working through 5 Workers',
      );
      final roster = channelMemberAgentDisplay({
        ...online,
        'serverId': 'other',
        'runningWorkers': 1,
      }, viewerServerId: 's');
      expect(agentDisplayText(roster), 'Working through Workers');
      expect(channelMemberDisplayPresence(roster).light, RaftPresence.busy);
    });

    test('zh reads Web zh-cn', () {
      expect(raftChinese['Working through a Worker'], '正通过 Worker 工作');
      expect(
        raftChinese['Working through {count} Workers'],
        '正通过 {count} 个 Worker 工作',
      );
      expect(raftChinese['Working through Workers'], '正通过 Worker 工作');
    });
  });

  group('profile chip (AgentStatusBadge workersBusy)', () {
    AgentStatusChip chip({
      String activity = 'online',
      bool hasState = true,
      Map<String, dynamic> row = const {},
      int? workers = 2,
      bool presenceOnly = false,
    }) => resolveAgentStatusChip(
      AgentStatusInput(
        row: {'status': 'active', ...row},
        activity: activity,
        detailKind: 'idle',
        detail: '',
        hasActivityState: hasState,
        machineOffline: false,
        showDetail: true,
        canRestart: true,
        canOpenModelSettings: true,
        runtimeName: 'Codex CLI',
        modelLabel: (m) => m,
        runningWorkers: workers,
        workersPresenceOnly: presenceOnly,
      ),
    );

    test('online with Workers: busy wash and light, the Workers words', () {
      final c = chip();
      expect(c.text.source, 'Working through {count} Workers');
      expect(c.text.values['count'], 2);
      expect(c.tone, AgentChipTone.busy);
      expect(c.light, AgentChipLight.busy);
      expect(chip(workers: 1).text.source, 'Working through a Worker');
      expect(chip(presenceOnly: true).text.source, 'Working through Workers');
    });

    test(
      'likely online, blocked, a credential hold and its own work come first',
      () {
        expect(chip(hasState: false).text.source, 'Likely online');
        expect(
          chip(row: {'blockedReason': 'computer_access_revoked'}).blocked,
          AgentBlockedState.computerAccessRevoked,
        );
        expect(
          chip(
            row: {
              'credentialHold': {'reason': 'billing'},
            },
          ).light,
          AgentChipLight.error,
        );
        expect(chip(activity: 'thinking').text.source, 'Thinking…');
        expect(chip(workers: null).text.source, 'Online');
      },
    );
  });

  group('directory (socketBridge agentActivity / agentActivityState)', () {
    late WorkspaceEntityDirectory directory;
    late Map<String, List<Completer<dynamic>>> requests;
    late StreamController<RaftEvent> events;
    setUp(() async {
      requests = {};
      events = StreamController.broadcast(sync: true);
      directory = WorkspaceEntityDirectory(
        scope: () => WorkspaceEntityScope(
          origin: 'https://fixture.test',
          principal: 'alice',
          serverId: 's',
          generation: 1,
          role: 'owner',
          capabilities: {...WorkspaceEntityKind.values},
        ),
        query: (path) {
          final pending = Completer<dynamic>();
          requests.putIfAbsent(path, () => []).add(pending);
          return pending.future;
        },
        events: events.stream,
      );
      final pending = directory.preload();
      requests['/agents']!.last.complete([
        {...online, 'runningWorkers': 2},
      ]);
      requests['/servers/s/machines']!.last.complete({'machines': []});
      requests['/servers/s/members']!.last.complete([]);
      await pending;
    });
    tearDown(() async {
      directory.dispose();
      await events.close();
    });
    String shown() =>
        agentDisplayText(agentRowAmbientDisplay(directory.agent('a')!));

    test('the list read, then each push restates the count', () {
      expect(shown(), 'Working through 2 Workers');
      events.add(
        const RaftEvent('agent:activity', {
          'agentId': 'a',
          'activity': 'online',
          'detailKind': 'idle',
          'serverSeq': 10,
          'runningWorkers': 3,
        }),
      );
      expect(shown(), 'Working through 3 Workers');
      // A push without it means none.
      events.add(
        const RaftEvent('agent:activity', {
          'agentId': 'a',
          'activity': 'online',
          'detailKind': 'idle',
          'serverSeq': 11,
        }),
      );
      expect(shown(), 'Online');
    });

    test('the coarse state carries it too', () {
      events.add(
        const RaftEvent('agent:activity_state', {
          'agentId': 'a',
          'activity': 'online',
          'serverSeq': 12,
          'runningWorkers': 4,
        }),
      );
      expect(shown(), 'Working through 4 Workers');
      events.add(
        const RaftEvent('agent:activity_state', {
          'agentId': 'a',
          'activity': 'online',
          'serverSeq': 13,
        }),
      );
      expect(shown(), 'Online');
    });
  });
  // Web MessageItem AgentStatusDot `runningWorkers={displayState.runningWorkers}`:
  // a message avatar and an @mention candidate (both read the message agent
  // presentation) light busy while only its Workers work, and a push that
  // changes only the count repaints them.
  group('message avatars (MessageAgentPresentation)', () {
    test(
      'the count reaches the avatar, and a count-only push pings it',
      () async {
        final (w, transport) = await fixture('owner');
        addTearDown(w.dispose);
        transport.routes['GET /agents'] = (_) => [
          {...online, 'id': 'agent', 'serverId': 's1', 'runningWorkers': 2},
        ];
        transport.routes['GET /servers/s1/members'] = (_) => [];
        final directory = MessageReferenceDirectory(w);
        final presentation = MessageAgentPresentation(w, directory);
        addTearDown(() {
          presentation.dispose();
          directory.dispose();
        });
        await accepted(directory);
        RaftPresence? shown() =>
            agentAvatarPresence(presentation.display('agent'))?.light;
        expect(presentation.display('agent')?.runningWorkers, 2);
        expect(shown(), RaftPresence.busy);
        var pings = 0;
        presentation.presenceOf('agent').addListener(() => pings++);
        void push(int seq, [int? workers]) => presentation.event(
          RaftEvent('agent:activity', {
            'agentId': 'agent',
            'serverId': 's1',
            'serverSeq': seq,
            'activity': 'online',
            'detailKind': 'idle',
            'runningWorkers': ?workers,
          }),
        );
        push(10);
        expect(presentation.display('agent')?.runningWorkers, isNull);
        expect(shown(), RaftPresence.online);
        expect(pings, 1);
        push(11, 3);
        expect(presentation.display('agent')?.runningWorkers, 3);
        expect(shown(), RaftPresence.busy);
        expect(pings, 2);
        // A delivery hold comes first (it can't respond, busy or not).
        presentation.event(
          const RaftEvent('agent:activity_state', {
            'agentId': 'agent',
            'activity': 'online',
            'serverSeq': 12,
            'runningWorkers': 3,
            'deliveryHold': {'reason': 'billing'},
          }),
        );
        expect(shown(), RaftPresence.online);
      },
    );
  });
  // Web MembersAgentList (Status column and Usage table) and MachineAgentRow:
  // working only through its Workers reads "Working…" with the busy light,
  // the whole sentence its title; a Computer's agent row lights busy beside
  // "Working through 2 Workers".
  group('members and Computer rows', () {
    Iterable<RaftActivityTone?> dots(WidgetTester t, Finder row) => t
        .widgetList<RaftStatusDot>(
          find.descendant(of: row, matching: find.byType(RaftStatusDot)),
        )
        .map((dot) => dot.activity);

    test('a Computer\'s agent row lights busy', () {
      expect(
        computerAgentDotActivity({...online, 'runningWorkers': 2}),
        'working',
      );
      expect(computerAgentDotActivity(online), 'online');
      expect(
        computerAgentDotActivity({
          ...online,
          'activity': 'thinking',
          'runningWorkers': 2,
        }),
        'thinking',
      );
    });

    testWidgets('the Members page Status column', (t) async {
      final client = _DirectoryClient();
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 's', 'role': 'owner'});
      addTearDown(() async {
        w.dispose();
        await client.stream.close();
        await client.dispose();
      });
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: DesktopDirectoryView(controller: w, onSelected: (_) {}),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('members-tab-agent')));
      await t.pumpAndSettle();
      final row = find.byKey(const ValueKey('desktop-directory-agent-a'));
      expect(
        find.descendant(of: row, matching: find.text('Working…')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('Online')),
        findsNothing,
      );
      expect(dots(t, row).first, RaftActivityTone.working);
      expect(find.byTooltip('Working through 2 Workers'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the Members Usage table', (t) async {
      final entry = (
        target: const DesktopContentTarget(DesktopContentKind.agent, 'a'),
        record: <String, dynamic>{...online, 'runningWorkers': 2},
        name: 'niko',
        handle: 'niko',
        matches: (String _) => true,
      );
      t.view.physicalSize = const Size(1400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                MembersUsageTable(
                  groups: [
                    ('', [entry]),
                  ],
                  report: AgentUsageReport.parse({
                    'from': '2026-12-01',
                    'to': '2026-12-07',
                    'as_of': '2026-12-07T00:00:00Z',
                    'rows': [],
                    'agents': [
                      {'agent_id': 'a'},
                    ],
                  }),
                  period: AgentUsagePeriod.week,
                  selectedDay: null,
                  withCacheReads: false,
                  total: null,
                  visibleCount: 1,
                  origin: 'https://fixture.invalid',
                  onOpen: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Working…'), findsOneWidget);
      expect(find.text('Online'), findsNothing);
      final table = find.byType(MembersUsageTable);
      expect(dots(t, table), everyElement(RaftActivityTone.working));
      expect(dots(t, table), isNotEmpty);
      expect(find.byTooltip('Working through 2 Workers'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });
}
