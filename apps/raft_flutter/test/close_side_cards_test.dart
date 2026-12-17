import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/agent_context_view_store.dart';
import 'package:raft_flutter/features/channel_details_host.dart';
import 'package:raft_flutter/features/channel_side_area.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_flags.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/features/workspace_channel_header.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'flutter_test_config.dart' show leakDebt;
import 'message_presentation_test.dart' show fixture;
import 'support/close_registry_side_cards.dart';
import 'support/close_runner.dart';
import 'support/close_support.dart';
import 'support/close_surface.dart';

/// A Tasks card beside the chat: its X on a wide layout; covering the chat on a
/// phone, the channel header's Back and the system Back close it. Escape does
/// not (Web passes no closeOnEscape).
void main() {
  leakDebt(const []);
  registerCloseTests(sideCardSurfaces, <String, OpenSurface>{
    'channel-side-card': (t, size) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      DevicePreferences.reset();
      SharedPreferences.setMockInitialValues({});
      await t.runAsync(() async {
        DevicePreferences.adopt(await SharedPreferences.getInstance());
      });
      addTearDown(DevicePreferences.reset);
      final (w, _) = (await t.runAsync(() => fixture('owner')))!;
      addTearDown(w.dispose);
      w.navigation.bind(
        'close-side-cards',
        RaftLocation.at(
          serverSlug: 's1',
          route: RaftRoute.channel,
          entityId: 'c1',
        ),
      );
      await t.runAsync(() async {
        ChannelSideFlags.of(w);
        // With the debug tabs gate on, the shell mount's rollout asks too.
        if (WorkspaceObjectRouting.developerGate) WorkspaceObjectRouting.of(w);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      final phone = size.width < 768;
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(
            body: Column(
              children: [
                WorkspaceChannelHeader(
                  headerKey: const Key('header'),
                  controller: w,
                  channel: w.channel!,
                  backLabel: 'Back',
                  backKey: const Key('side-back'),
                  onBack: phone ? () {} : null,
                  onSearch: () {},
                  onSettings: () {},
                ),
                Expanded(
                  child: ChannelSideArea(
                    controller: w,
                    bodyOf: (context, section) => const SizedBox.expand(),
                    child: const SizedBox.expand(),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      ChannelSideStore.of(w).setCardOpen(ChannelSideCard.tasks, true);
      await t.pump();
      await t.pump();
      return SurfaceProbe(
        isOpen: () => find
            .byKey(const Key('channel-side-card-tasks'))
            .evaluate()
            .isNotEmpty,
        x: find.byKey(const Key('channel-side-card-tasks-close')),
        // On a phone the channel header's Back closes the covering card; off
        // it, the card draws its own.
        back: find.byKey(
          Key(phone ? 'side-back' : 'channel-side-card-tasks-back'),
        ),
      );
    },
    'channel-profile-column-move': (t, size) async {
      await t.pumpWidget(const SizedBox.shrink());
      final (w, _) = await mountWorkspace(
        t,
        size,
        platform: closePlatform(size),
      );
      ChannelSideCards.toggle(w, ChannelSideCard.tasks);
      w.openProfile(RaftProfileKind.human, 'bob');
      await frames(t, 25);
      await tapAndSettle(t, find.byKey(const Key('channel-profile-move')));
      final move = find.text('Move left');
      return SurfaceProbe(
        isOpen: () => move.evaluate().isNotEmpty,
        scrim: Offset(size.width * .4, size.height * .8),
      );
    },
    'channel-thread-column-move': (t, size) async {
      await t.pumpWidget(const SizedBox.shrink());
      final (w, _) = await mountWorkspace(
        t,
        size,
        platform: closePlatform(size),
      );
      final sidebarSeam = find.byKey(const Key('sidebar-resize-handle'));
      await t.drag(sidebarSeam, const Offset(-85, 0));
      await frames(t);
      ChannelDetailsStore.of(w).open(w.channel!);
      await t.runAsync(
        () => w.openThreadIdentity(
          parentChannelId: 'c1',
          parentMessageId: 'mt',
          initialThreadChannelId: 't1',
        ),
      );
      await frames(t, 25);
      await tapAndSettle(t, find.byKey(const Key('channel-thread-move')));
      final move = find.text('Move right');
      return SurfaceProbe(
        isOpen: () => move.evaluate().isNotEmpty,
        scrim: Offset(size.width * .4, size.height * .8),
      );
    },
    'agent-context-view': (t, size) async {
      await t.pumpWidget(const SizedBox.shrink());
      final (w, api) = await mountWorkspace(
        t,
        size,
        platform: closePlatform(size),
      );
      api.routes['GET /agents/a1/context-view/status'] = (_) => {
        'state': 'available',
        'runtime': 'claude',
        'computer': {'id': 'comp-1', 'name': 'K8-Plus'},
        'computerOwner': {'id': 'u2', 'name': 'Dana'},
        'retainedSince': '2026-11-01T00:00:00Z',
        'retentionDays': 30,
      };
      api.routes['GET /agents/a1/messages/ma/context'] = (_) => {
        'ok': true,
        'context': {
          'runtime': 'claude',
          'model': 'claude-sonnet-4-6',
          'sessionId': 'sess-1',
          'requestAt': '2026-12-09T07:00:00Z',
          'messageId': 'ma',
          'tokens': {'input': 100, 'total': 100},
          'system': [
            {'text': 'You are Cindy.'},
          ],
          'tools': [],
          'messages': [
            {
              'role': 'user',
              'parts': [
                {'kind': 'text', 'text': 'Hello'},
              ],
            },
          ],
          'compaction': {'happened': false},
          'redactions': <String, dynamic>{},
          'source': {
            'kind': 'native',
            'format': 'claude_jsonl',
            'version': '1',
          },
          'verification': 'verified',
        },
      };
      api.routes['GET /agents/a1/context-views'] = (_) => {'views': []};
      unawaited(
        AgentContextViewStore.of(w).openFor(
          const OpenAgentContextView(
            agentId: 'a1',
            messageId: 'ma',
            agentName: 'Cindy',
            agentAvatarUrl: null,
            content: 'Hello from Cindy',
            createdAt: '2026-12-09T07:00:00Z',
            conversationId: 'c1',
            hostChannelId: 'c1',
            channelLabel: 'general',
          ),
        ),
      );
      await frames(t, 25);
      final phone = size.width < 768;
      final root = find.byKey(
        ValueKey(
          phone ? 'agent-context-view-page' : 'agent-context-view-section',
        ),
      );
      return SurfaceProbe(
        isOpen: () => root.evaluate().isNotEmpty,
        x: find.byKey(const ValueKey('agent-context-view-close')),
        back: find.byKey(const ValueKey('agent-context-view-back')),
      );
    },
  });
}
