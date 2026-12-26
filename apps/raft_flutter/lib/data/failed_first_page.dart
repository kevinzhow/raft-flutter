import 'workspace_messages.dart';

/// The visit of a channel whose first page could not be read. It is read again
/// when the connection or the app comes back: the gap sync has no row to start
/// from there.
abstract final class FailedFirstPage {
  static final _visit = Expando<(String, int)>('failed first page');

  static void note(WorkspaceMessages m) {
    final id = m.presentation.channel?.id;
    if (id != null && !m.pageRead) _visit[m] = (id, m.channelGeneration);
  }

  static bool _current(WorkspaceMessages m, (String, int)? visit) =>
      visit != null &&
      !m.context.disposed &&
      !m.state.channelLoading &&
      visit == (m.presentation.channel?.id, m.channelGeneration);

  /// Nothing of the open channel can be shown, and nothing is being read.
  static bool shown(WorkspaceMessages m) =>
      !m.pageRead && _current(m, _visit[m]);

  static Future<void> retry(WorkspaceMessages m) async {
    final visit = _visit[m];
    if (!_current(m, visit)) return;
    final id = visit!.$1;
    _visit[m] = null;
    m.context.changed();
    await m.revalidateTail(id);
    if (!_current(m, visit)) return;
    if (m.pageRead) return m.entries.markRead(id);
    _visit[m] = visit;
    m.context.changed();
  }
}
