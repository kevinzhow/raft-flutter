import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/feature_flag_client_facts.dart';
import 'package:raft_flutter/features/server_rollout_flags.dart';
import 'package:raft_flutter/workspace/workspace_shell.dart';
import 'package:raft_flutter/workspace/workspace_shell_mount.dart';
import 'package:raft_flutter/workspace/workspace_object_routing.dart';
import 'package:raft_ui/raft_ui.dart';

import 'workspace_source_location_contract_test.dart' show pageFixture;

void main() {
  for (final enabled in [false, true]) {
    testWidgets('production mount rollout=$enabled', (t) async {
      final (w, api) = await pageFixture(t);
      api.routes['POST /feature-flags/evaluate'] = (_) => {
        'evaluations': [
          {'key': RaftFeatureFlags.workspaceTabs, 'enabled': enabled},
        ],
      };
      FeatureFlagMemory.write(serverRolloutMemoryScope(w), {
        RaftFeatureFlags.workspaceTabs: enabled,
      });
      await t.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: WorkspaceShellMount(
            workspace: w,
            child: const Text('conversation'),
          ),
        ),
      );
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 30));
      });
      await t.pumpAndSettle();
      const gate = bool.fromEnvironment('RAFT_WORKSPACE_TABS');
      expect(
        find.byType(WorkspaceShell),
        enabled && gate ? findsOneWidget : findsNothing,
      );
      expect(find.text('conversation'), findsOneWidget);
      final router = WorkspaceObjectRouting.of(w).router;
      expect(router.registered, enabled && gate);
      await t.pumpWidget(const SizedBox());
      expect(router.registered, false);
      await t.pumpAndSettle();
    });
  }
}
