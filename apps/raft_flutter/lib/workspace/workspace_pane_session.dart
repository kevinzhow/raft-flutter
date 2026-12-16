import '../data/workspace_controller.dart';
import 'workspace_panes.dart';

/// Uses the session's retiring queue, so logout drains writes before purging.
class WorkspacePaneSession implements PaneDeviceStorage {
  WorkspacePaneSession._(this.w);
  final WorkspaceController w;
  static final _owners = Expando<WorkspacePaneSession>();
  static WorkspacePaneSession of(WorkspaceController w) =>
      _owners[w] ??= WorkspacePaneSession._(w);
  static PaneScope? scopeOf(WorkspaceController w) {
    final principal = w.client.user?.id, server = w.server?.id;
    return principal == null || server == null
        ? null
        : (origin: w.client.origin, principal: principal, server: server);
  }

  PanePersistence? _persistence;
  PanePersistence? get persistence {
    final scope = scopeOf(w);
    if (scope == null) return _persistence = null;
    if (_persistence?.scope != scope) {
      _persistence = PanePersistence(this, scope);
    }
    return _persistence;
  }

  @override
  Future<String?> read(PaneScope scope) async {
    if (scopeOf(w) != scope) return null;
    final value = await w.deviceStore.read(
      'workspace-tabs',
      'v0',
      server: scope.server,
    );
    return value is String ? value : null;
  }

  @override
  Future<void> write(PaneScope scope, String value) async {
    if (scopeOf(w) != scope) return;
    await w.deviceStore.write(
      'workspace-tabs',
      'v0',
      value,
      server: scope.server,
    );
  }
}
