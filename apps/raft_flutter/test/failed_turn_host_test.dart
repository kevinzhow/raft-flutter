import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';
import 'package:raft_flutter/data/agent_typing_store.dart';
import 'package:raft_flutter/features/failed_turn_listener.dart';
import 'package:raft_flutter/features/agent_typing_line_host.dart';
import 'package:raft_flutter/features/failed_turn_line.dart';
import 'package:raft_ui/raft_ui.dart';

import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/failed_turn_flags.dart';
import 'package:raft_flutter/features/composer_directory.dart'
    show rememberChannelRoster;

class HostClient extends RaftClient {
  HostClient(this.enabled)
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice'});
    selectServer('s1');
  }
  final bool enabled;
  final routes = <String, dynamic Function(dynamic)>{};
  @override
  Future<dynamic> post(String path, {dynamic data}) async =>
      path == '/feature-flags/evaluate'
      ? {
          'evaluations': [
            {'key': 'failed_turn_notice', 'enabled': enabled},
            {'key': 'quota_reset_auto_resume_v0', 'enabled': false},
          ],
        }
      : null;
  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async =>
      routes['GET $path']?.call(query);
}

void main() {
  for (final enabled in [false, true]) {
    testWidgets(
      'host feature=$enabled controls reads and first-frame reserve',
      (t) async {
        final api = HostClient(enabled);
        final w = WorkspaceController(api)
          ..server = RaftRecord({'id': 's1', 'role': 'owner'})
          ..channel = RaftChannel({'id': 'c1', 'name': 'test', 'joined': true});
        addTearDown(w.dispose);
        addTearDown(api.dispose);
        FailedTurnFlags.of(w);
        await t.pump();
        api.routes['GET /agents'] = (_) => [
          {'id': 'a1', 'name': 'Niko', 'displayName': ''},
        ];
        api.routes['GET /servers/s1/members'] = (_) => [];
        await w.services.entityDirectory.refresh(
          WorkspaceEntityKind.agents,
          force: true,
        );
        var reads = 0;
        api.routes['GET /channels/c1/failed-turns'] = (_) {
          reads++;
          return {
            'failedTurns': [
              {
                'turnId': 't1',
                'agentId': 'a1',
                'serverId': 's1',
                'channelId': 'c1',
                'parentMessageId': null,
                'failureClass': 'InputTooLargeError',
                'partialOutput': false,
                'canRetry': false,
                'canManage': false,
                'createdAt': DateTime.now().toUtc().toIso8601String(),
              },
            ],
          };
        };
        t.view.physicalSize = const Size(390, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: raftTheme(),
            home: Scaffold(
              body: Stack(
                children: [
                  Align(
                    alignment: Alignment.topLeft,
                    child: SizedBox(
                      width: double.infinity,
                      child: AgentTypingListEnd(
                        controller: w,
                        thread: false,
                        aboveComposer: true,
                      ),
                    ),
                  ),
                  AgentTypingLineHost(controller: w, thread: false),
                  AgentTypingInset(
                    controller: w,
                    thread: false,
                    child: const Positioned(
                      bottom: 0,
                      child: Text('Bottom control'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pump();
        await t.pump();
        if (!enabled) {
          expect(reads, 0);
          expect(find.byType(FailedTurnLine), findsNothing);
        } else {
          expect(reads, 1);
          expect(find.byType(FailedTurnLine), findsNWidgets(3));
          final lines = t.getSize(find.byType(FailedTurnLine).first);
          for (final e in find.byType(FailedTurnLine).evaluate()) {
            expect(t.getSize(find.byWidget(e.widget)).height, lines.height);
          }
          expect(lines.height, greaterThan(24));
          AgentTypingStore.of(w.client).receive(
            RaftEvent('agent:typing', {
              'agentId': 'a1',
              'serverId': 's1',
              'channelId': 'c1',
              'parentMessageId': null,
              'callId': 'typing',
              'state': 'start',
              'expiresAt': 0,
            }),
          );
          await t.pump();
          expect(find.text('Niko is typing…'), findsNWidgets(3));
          AgentTypingStore.of(w.client).receive(
            RaftEvent('agent:typing', {
              'agentId': 'a1',
              'serverId': 's1',
              'channelId': 'c1',
              'parentMessageId': null,
              'callId': 'typing',
              'state': 'end',
              'expiresAt': 0,
            }),
          );
          await t.pump();
          for (final size in [
            const Size(856, 944),
            const Size(944, 856),
            const Size(390, 844),
          ]) {
            t.view.physicalSize = size;
            await t.pump();
            final sizes = [
              for (final e in find.byType(FailedTurnLine).evaluate())
                t.getSize(find.byWidget(e.widget)),
            ];
            expect(sizes.map((s) => s.height).toSet().length, 1);
            expect(t.takeException(), isNull);
          }
          t.view.physicalSize = const Size(390, 844);
          await t.pump();
          expect(
            t.getBottomLeft(find.byKey(agentTypingInsetKey)).dy,
            lessThanOrEqualTo(844 - lines.height),
          );
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        FailedTurnStore.of(w.client).dispose();
      },
    );
  }
  testWidgets(
    'watch follows channel and thread scope and releases old conversations',
    (t) async {
      final api = HostClient(true);
      final w = WorkspaceController(api)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'});
      addTearDown(w.dispose);
      addTearDown(api.dispose);
      FailedTurnFlags.of(w);
      await t.pump();
      final reads = <(String, String?)>[];
      for (final channel in ['c1', 'c2']) {
        api.routes['GET /channels/$channel/failed-turns'] = (query) {
          reads.add((channel, (query as Map?)?['parentMessageId'] as String?));
          return {'failedTurns': []};
        };
      }
      var scope = ('c1', null as String?);
      late StateSetter rebuild;
      await t.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              rebuild = setState;
              return FailedTurnListener(
                controller: w,
                scope: () => scope,
                builder: (_) => const SizedBox(),
              );
            },
          ),
        ),
      );
      await t.pump();
      expect(reads, [('c1', null)]);
      rebuild(() => scope = ('c1', 'root'));
      await t.pump();
      await t.pump();
      expect(reads, [('c1', null), ('c1', 'root')]);
      rebuild(() => scope = ('c2', null));
      await t.pump();
      await t.pump();
      expect(reads, [('c1', null), ('c1', 'root'), ('c2', null)]);
      await t.pumpWidget(const SizedBox());
      expect(t.takeException(), isNull);
      FailedTurnStore.of(w.client).dispose();
    },
  );
  testWidgets(
    'joint-channel notice uses the existing roster without a placeholder or extra read',
    (t) async {
      final api = HostClient(true);
      final w = WorkspaceController(api)
        ..server = RaftRecord({'id': 's1', 'role': 'owner'})
        ..channel = RaftChannel({'id': 'c1', 'name': 'test', 'joined': true});
      addTearDown(w.dispose);
      addTearDown(api.dispose);
      FailedTurnFlags.of(w);
      await t.pump();
      var reads = 0;
      api.routes['GET /channels/c1/failed-turns'] = (_) {
        reads++;
        return {
          'failedTurns': [
            {
              'turnId': 't',
              'agentId': 'remote',
              'serverId': 's2',
              'channelId': 'c1',
              'parentMessageId': null,
              'failureClass': 'manager_action_required',
              'partialOutput': false,
              'canRetry': false,
              'canManage': false,
              'createdAt': DateTime.now().toUtc().toIso8601String(),
            },
          ],
        };
      };
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: AgentTypingLineHost(controller: w, thread: false),
          ),
        ),
      );
      await t.pump();
      expect(find.textContaining("Agent couldn't reply."), findsOneWidget);
      rememberChannelRoster(
        w,
        w.channel!,
        humans: [],
        agents: [
          {'id': 'remote', 'name': 'Kirby', 'displayName': ''},
        ],
      );
      await t.pump();
      expect(
        find.textContaining("Kirby couldn't reply. Its manager can fix it."),
        findsOneWidget,
      );
      expect(reads, 1);
      await t.pumpWidget(const SizedBox());
      FailedTurnStore.of(w.client).dispose();
    },
  );
}
