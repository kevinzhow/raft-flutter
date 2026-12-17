import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';
import 'workspace_content_host.dart';
import 'workspace_object_routing.dart';
import 'workspace_shell.dart';
import 'workspace_pane_session.dart';

/// Production ownership boundary; disabled rollouts retain the legacy subtree.
class WorkspaceShellMount extends StatelessWidget {
  const WorkspaceShellMount({
    super.key,
    required this.workspace,
    required this.child,
  });
  final WorkspaceController workspace;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Gate off: today's tree, and no router (it would start rollout and rail
    // place requests for a shell that can never be shown).
    if (!WorkspaceObjectRouting.developerGate) return child;
    final routing = WorkspaceObjectRouting.of(workspace);
    // The anchor follows the workspace; the rollout follows the routing.
    return ListenableBuilder(
      listenable: workspace,
      builder: (context, _) => ListenableBuilder(
        listenable: routing,
        builder: (context, _) {
          // Rollout off: no router (it loads rail places and starts requests).
          if (!routing.tabsRolloutOn) return child;
          final router = routing.router;
          if (!router.enabled || router.anchor == null) return child;
          return WorkspaceShell(
            key: ValueKey(WorkspacePaneSession.scopeOf(workspace)),
            router: router,
            enabled: true,
            keepConversation: true,
            register: routing.registerVisible,
            persistence: WorkspacePaneSession.of(workspace).persistence,
            label: (tab) =>
                '${tab.ref.fields['title'] ?? tab.ref.fields['panel'] ?? tab.ref.kind}',
            content: (context, state) => WorkspaceContentHost(
              key: ValueKey(state.tab.id),
              workspace: workspace,
              state: state,
              router: router,
              onClose: () {
                router.panes.close(state.tab.id);
                router.onChanged?.call(true);
              },
            ),
            child: child,
          );
        },
      ),
    );
  }
}
