import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/channel_side_cards.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_flutter/workspace/workspace_content_host.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/features/server_rollout_flags.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';

import 'workspace_source_location_contract_test.dart'
    show pageFixture, mountPage;

void main() {
  for (final card in [ChannelSideCard.tasks, ChannelSideCard.files]) {
    testWidgets('router takes ownership of already open ${card.name}', (
      t,
    ) async {
      final (w, api) = await pageFixture(t, section: 'chat');
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': RaftFeatureFlags.workspaceTabs, 'enabled': true},
        ],
      };
      FeatureFlagMemory.write(serverRolloutMemoryScope(w), {
        RaftFeatureFlags.workspaceTabs: true,
      });
      addTearDown(() => w.channelFilesStore('c1').dispose());
      ChannelSideStore.of(w).setCardOpen(card, true, conversationId: 'c1');
      await mountPage(t, w, false);
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await t.pumpAndSettle();
      ChannelSideCards.press(w, card, shown: false);
      await t.pumpAndSettle();
      const gate = bool.fromEnvironment('RAFT_WORKSPACE_TABS');
      expect(ChannelSideCards.isOpen(w, card), !gate);
      expect(
        find.byType(WorkspaceContentHost),
        gate ? findsOneWidget : findsNothing,
      );
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
    });
  }

  for (final section in [
    'chat',
    'home',
    'activity',
    'tasks',
    'saved',
    'search',
    'apps',
    'members',
    'agents',
    'computers',
  ]) {
    testWidgets('workspace anchor $section mounts exactly one shell', (
      t,
    ) async {
      final (w, api) = await pageFixture(t, section: section);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': RaftFeatureFlags.workspaceTabs, 'enabled': true},
        ],
      };
      FeatureFlagMemory.write(serverRolloutMemoryScope(w), {
        RaftFeatureFlags.workspaceTabs: true,
      });
      await mountPage(t, w, false);
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await t.pumpAndSettle();
      const gate = bool.fromEnvironment('RAFT_WORKSPACE_TABS');
      expect(find.byType(WorkspaceShell), gate ? findsOneWidget : findsNothing);
      expect(WorkspaceObjectRouting.of(w).router.registered, gate);
      await t.pumpWidget(const SizedBox());
      await t.pumpAndSettle();
      expect(WorkspaceObjectRouting.of(w).router.registered, false);
    });
  }
}
