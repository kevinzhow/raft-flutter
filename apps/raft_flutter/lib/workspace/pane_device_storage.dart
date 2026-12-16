import '../data/workspace_cache.dart';
import 'workspace_panes.dart';

/// A device-cache adapter using the existing account/server purge boundary.
/// The session must drain its PanePersistence writes before clearing account
/// data, exactly as WorkspaceDeviceStore.retire does for its accepted writes.
class WorkspacePaneDeviceStorage implements PaneDeviceStorage {
  WorkspacePaneDeviceStorage(this.cache);
  final WorkspaceCache cache;
  @override
  Future<String?> read(PaneScope scope) async {
    final value = await cache.read(
      scope.origin,
      scope.principal,
      scope.server,
      'workspace-tabs',
      'v0',
    );
    return value is String ? value : null;
  }

  @override
  Future<void> write(PaneScope scope, String value) => cache.write(
    scope.origin,
    scope.principal,
    scope.server,
    'workspace-tabs',
    'v0',
    value,
  );
}
