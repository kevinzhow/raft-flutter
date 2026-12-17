import 'package:flutter/widgets.dart';

import '../data/workspace_controller.dart';
import 'workspace_content_host.dart';
import 'workspace_object_routing.dart';
import 'workspace_shell.dart';
import 'workspace_pane_session.dart';

/// Production ownership boundary; disabled rollouts retain the legacy subtree.
///
/// Listens itself (no builder widgets in between) so keyboard and layout
/// frames that rebuild the channel area add one element here, not three.
class WorkspaceShellMount extends StatefulWidget {
  const WorkspaceShellMount({
    super.key,
    required this.workspace,
    required this.child,
  });
  final WorkspaceController workspace;
  final Widget child;

  @override
  State<WorkspaceShellMount> createState() => _WorkspaceShellMountState();
}

class _WorkspaceShellMountState extends State<WorkspaceShellMount> {
  WorkspaceObjectRouting? _routing;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(WorkspaceShellMount old) {
    super.didUpdateWidget(old);
    if (old.workspace != widget.workspace) {
      _unlisten(old.workspace);
      _listen();
    }
  }

  // Gate off: today's tree, and no router (it would start rollout and rail
  // place requests for a shell that can never be shown).
  void _listen() {
    if (!WorkspaceObjectRouting.developerGate) return;
    // The anchor follows the workspace; the rollout follows the routing.
    final routing = _routing = WorkspaceObjectRouting.of(widget.workspace);
    widget.workspace.addListener(_changed);
    routing.addListener(_changed);
  }

  void _unlisten(WorkspaceController workspace) {
    workspace.removeListener(_changed);
    _routing?.removeListener(_changed);
    _routing = null;
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _unlisten(widget.workspace);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routing = _routing,
        workspace = widget.workspace,
        child = widget.child;
    // Rollout off: no router (it loads rail places and starts requests).
    if (routing == null || !routing.tabsRolloutOn) return child;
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
  }
}
