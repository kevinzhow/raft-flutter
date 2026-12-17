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
}
