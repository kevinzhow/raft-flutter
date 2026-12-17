import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';
import 'package:raft_flutter/workspace/object_modules.dart';

ObjectRef ref(String id) => ObjectRef('task', {'taskId': id});
String? drop(WorkspacePanes m, ObjectRef r, PaneDrop d) =>
    m.dropObject('a', r, d);

void main() {
  for (final side in ['left', 'right', 'top', 'bottom', 'conversation']) {
    test('B5 new object $side preserves unrelated front', () {
      final m = WorkspacePanes(workspaceObjectModules());
      final ids = [for (var i = 0; i < 3; i++) m.open('a', ref('$i'))];
      final source = m.paneOf(ids.first)!;
      m.front(ids.first);
      expect(
        drop(m, ref('new'), PaneDrop.split(side, of: source.id)),
        isNotNull,
      );
      expect(source.front, ids.first);
      expect(source.tabs, ids);
    });
  }
  for (final side in ['right', 'conversation']) {
    test('B6 existing solo object stays at $side preserving saved sizes', () {
      final m = WorkspacePanes(workspaceObjectModules());
      final id = m.open('a', ref('solo'));
      final p = m.paneOf(id)!;
      m.resize('a', columns: {p.column: 420}, panes: {p.id: 700});
      expect(drop(m, ref('solo'), PaneDrop.split(side, of: p.id)), p.id);
      expect(m.paneOf(id), same(p));
      expect(m.tabs[id]!.openSeq, 2);
      expect(m.entry('a').columnSizes, {p.column: 420});
      expect(m.entry('a').paneSizes, {p.id: 700});
    });
  }
  test('B7 object lands in maximized pane without restoring layout', () {
    final m = WorkspacePanes(workspaceObjectModules());
    final a = m.open('a', ref('a'));
    final b = m.open('a', ref('b'));
    final p1 = m.paneOf(a)!;
    m.move(b, PaneDrop.split('right', of: p1.id));
    final p2 = m.paneOf(b)!;
    m.maximize('a', p2.id);
    expect(drop(m, ref('a'), PaneDrop.into(p2.id)), p2.id);
    expect(m.entry('a').maximized, p2.id);
    expect(m.paneOf(a), same(p2));
    expect(m.tabs[a]!.openSeq, 2);
  });
}
