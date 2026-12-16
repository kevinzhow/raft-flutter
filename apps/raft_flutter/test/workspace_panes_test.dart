import 'package:flutter_test/flutter_test.dart';

import 'package:raft_flutter/workspace/workspace_panes.dart';

class FakeModule extends WorkspaceTabModule {
  @override
  String get kind => 'task';
  @override
  String? key(ObjectRef ref) => ref.fields['taskId'] as String?;
}

ObjectRef task(String id) => ObjectRef('task', {'taskId': id});
void main() {
  test('open deduplicates within anchor and increments sequence', () {
    final store = WorkspacePanes(ModuleRegistry([FakeModule()]));
    final a = store.open('channel:a', task('1'));
    expect(store.open('channel:a', task('1')), a);
    expect(store.tabs[a]!.openSeq, 2);
    expect(store.open('channel:b', task('1')), isNot(a));
  });
  test('route anchors ignore message locations and preserve page identity', () {
    expect(workspaceAnchorOf('/s/server/channel/a/message/123'), 'channel:a');
    expect(workspaceAnchorOf('/s/server/tasks'), 'tasks');
    expect(workspaceAnchorOf('/s/server/machine/pc'), 'computer:pc');
    expect(workspaceAnchorOf('/s/server'), 'home');
    expect(workspaceAnchorOf('/login'), null);
    expect(workspaceAnchorOf('/s/server/channel/%ZZ'), null);
  });
  WorkspacePanes make() => WorkspacePanes(ModuleRegistry([FakeModule()]));
  test('list slot replaces only list item; retained tab survives', () {
    final s = make();
    final kept = s.open('a', task('kept'));
    final old = s.open('a', task('old'), beside: true);
    final next = s.open('a', task('next'), beside: true);
    expect(s.tabs.keys, containsAll([kept, next]));
    expect(s.tabs.containsKey(old), false);
    expect(s.entry('a').closed, isEmpty);
  });
  test('background dedupe updates ref without changing front', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    s.open(
      'a',
      ObjectRef('task', {'taskId': 'a', 'commentId': 'x'}),
      background: true,
    );
    expect(s.paneOf(a)!.front, b);
    expect(s.tabs[a]!.ref.fields['commentId'], 'x');
  });
  test('split vertical, horizontal, reorder and remove empty pane', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    final original = s.paneOf(a)!;
    final down = s.move(b, PaneDrop.split('bottom', of: original.id));
    expect(s.entry('a').columns.length, 1);
    expect(s.entry('a').panes.length, 2);
    final right = s.move(b, PaneDrop.split('right', of: original.id));
    expect(right, isNot(down));
    expect(s.entry('a').columns.length, 2);
    s.move(b, PaneDrop.into(original.id, index: 0));
    expect(original.tabs, [b, a]);
    expect(s.entry('a').panes.length, 1);
  });
  test(
    'four columns refuse a fifth but allow relocating a singleton column',
    () {
      final s = make();
      final a = s.open('a', task('a'));
      final original = s.paneOf(a)!;
      for (var i = 0; i < 3; i++) {
        final id = s.open('a', task('$i'));
        s.move(id, PaneDrop.split('right', of: original.id));
      }
      final extra = s.open('a', task('extra'));
      expect(
        s.refusal('a', PaneDrop.split('right', of: original.id), tabId: extra),
        'columns',
      );
      final singleton = s.entry('a').panes.last.tabs.single;
      expect(
        s.refusal(
          'a',
          PaneDrop.split('right', of: original.id),
          tabId: singleton,
        ),
        null,
      );
    },
  );
  test('no-op, alone and maximized drop rules', () {
    final s = make();
    final a = s.open('a', task('a'));
    final p = s.paneOf(a)!;
    expect(s.changesNothing(a, PaneDrop.into(p.id, index: 0)), true);
    expect(s.changesNothing(a, const PaneDrop.split('conversation')), true);
    expect(
      s.refusal('a', PaneDrop.split('bottom', of: p.id), tabId: a),
      'alone',
    );
    s.maximize('a', p.id);
    expect(
      s.refusal('a', const PaneDrop.split('conversation'), tabId: a),
      'maximized',
    );
    expect(s.refusal('a', PaneDrop.into(p.id), tabId: a), null);
    s.maximize('a', null);
    expect(s.entry('a').maximized, null);
  });
  test('close chooses right then left, reopen restores id and position', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    final c = s.open('a', task('c'));
    s.front(b);
    s.close(b);
    expect(s.paneOf(a)!.front, c);
    expect(s.reopen('a'), b);
    expect(s.paneOf(a)!.tabs, [a, b, c]);
    s.close(c);
    expect(s.paneOf(a)!.front, b);
  });
  // Martin #977 R1: Web tabsStore.ts:547-548 — a tab whose pane is gone
  // reopens into the side pane; no second side pane or extra column.
  test('reopen into a pane that is gone uses the side pane', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    final left = s.paneOf(a)!;
    s.move(b, PaneDrop.split('right', of: left.id));
    expect(s.entry('a').columns.length, 2);
    s.close(b);
    expect(s.entry('a').columns.length, 1);
    final back = s.reopen('a');
    expect(back, isNotNull);
    expect(s.entry('a').columns.length, 1);
    expect(s.entry('a').panes.length, 1);
    expect(s.entry('a').panes.where((p) => p.side).length, 1);
    expect(s.paneOf(back!), left);
  });

  // Martin #977 R1: a maximized pane takes the whole width (Web
  // tabModule.ts:58-59,97), so it is laid out wide at 500px with 2 columns.
  test('a maximized pane is judged on the whole width', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    s.move(b, PaneDrop.split('right', of: s.paneOf(a)!.id));
    expect(
      displayPanes(s.entry('a'), width: 500, height: 800).layout,
      TabLayout.narrow,
    );
    s.maximize('a', s.paneOf(b)!.id);
    final shown = displayPanes(s.entry('a'), width: 500, height: 800);
    expect(shown.layout, TabLayout.wide);
    expect(shown.shown.keys, [s.paneOf(b)!.id]);
    // A stale maximized id is no maximized pane (paneLayout.ts:63-66).
    s.entry('a').maximized = 'gone';
    expect(
      () => displayPanes(s.entry('a'), width: 500, height: 800),
      returnsNormally,
    );
  });

  test('closed stack cap and LIFO; existing reopen preserves latest ref', () {
    final s = make();
    for (var i = 0; i < 22; i++) {
      s.close(s.open('a', task('$i')));
    }
    expect(s.entry('a').closed.length, 20);
    final current = s.open(
      'a',
      ObjectRef('task', {'taskId': '21', 'commentId': 'new'}),
    );
    expect(s.reopen('a'), current);
    expect(s.tabs[current]!.openSeq, 1);
    expect(s.tabs[current]!.ref.fields['commentId'], 'new');
    expect(s.tabs[s.reopen('a')]!.ref.fields['taskId'], '20');
  });
  test('fold minimum boundaries and age tie breaking', () {
    expect(foldedPanes(['a', 'b', 'c'], 602, [], 36), isEmpty);
    expect(foldedPanes(['a', 'b', 'c'], 601, [], 36), ['c']);
    expect(foldedPanes(['a', 'b', 'c'], 273, ['c'], 36), ['b', 'a']);
    expect(foldedPanes(['a', 'b'], 0, [], 36), isEmpty);
  });
  test('squeeze merges right into left, folds, phone and fully restores', () {
    final s = make();
    final a = s.open('a', task('a'));
    final b = s.open('a', task('b'));
    final p = s.paneOf(a)!;
    s.move(b, PaneDrop.split('right', of: p.id));
    final e = s.entry('a');
    s.resize('a', columns: {p.column: 450}, panes: {p.id: 300});
    final narrow = displayPanes(e, width: 200, height: 300, used: s.used);
    expect(narrow.hostOf[s.paneOf(b)!.id], p.id);
    expect(narrow.merged[p.id], [b]);
    expect(narrow.shown[p.id], b);
    final restored = displayPanes(e, width: 900, height: 900);
    expect(restored.hostOf, isEmpty);
    expect(restored.shown.length, 2);
    expect(e.columnSizes[p.column], 450);
    expect(e.paneSizes[p.id], 300);
    expect(
      displayPanes(e, width: 390, height: 844, phone: true).shown.length,
      1,
    );
    expect(
      displayPanes(e, width: 390, height: 844, phone: true).layout,
      TabLayout.phone,
    );
    s.maximize('a', p.id);
    expect(displayPanes(e, width: 200, height: 300).shown.keys, [p.id]);
  });
  const scope = (
    origin: 'https://example.invalid',
    principal: 'alice',
    server: 'one',
  );
  test(
    'persistence round trip strips transient state and retains layout',
    () async {
      final disk = MemoryStorage();
      final persistence = PanePersistence(disk, scope);
      final s = make();
      final a = s.open(
        'a',
        ObjectRef('task', {'taskId': 'a', 'commentId': 'x'}),
      );
      s.open('a', task('a'));
      final p = s.paneOf(a)!;
      s.resize('a', columns: {p.column: 420}, panes: {p.id: 250});
      s.maximize('a', p.id);
      await persistence.save(s, 'a', at: 1);
      final r = await persistence.restore(s.registry);
      expect(r.tabs[a]!.openSeq, 1);
      expect(r.tabs[a]!.ref.fields.containsKey('commentId'), false);
      expect(r.paneOf(a)!.front, a);
      expect(r.entry('a').maximized, null);
      expect(r.entry('a').columnSizes[p.column], 420);
      expect(r.entry('a').closed, isEmpty);
    },
  );
  test('account, server and origin isolation', () async {
    final disk = MemoryStorage();
    final s = make();
    s.open('a', task('1'));
    await PanePersistence(disk, scope).save(s, 'a', at: 1);
    for (final other in [
      (origin: scope.origin, principal: 'bob', server: scope.server),
      (origin: scope.origin, principal: scope.principal, server: 'two'),
      (
        origin: 'https://other.invalid',
        principal: scope.principal,
        server: scope.server,
      ),
    ]) {
      expect(
        (await PanePersistence(disk, other).restore(s.registry)).tabs,
        isEmpty,
      );
    }
  });
  test('corrupt and unknown module restore safely', () async {
    final disk = MemoryStorage();
    final s = make();
    disk.records[scope] = '{broken';
    expect(
      (await PanePersistence(disk, scope).restore(s.registry)).tabs,
      isEmpty,
    );
    s.open('a', task('1'));
    await PanePersistence(disk, scope).save(s, 'a', at: 1);
    expect(
      (await PanePersistence(disk, scope).restore(ModuleRegistry([]))).tabs,
      isEmpty,
    );
  });
  // Martin #977 R1: a save before restore keeps the anchors already stored.
  test('saving before restore keeps the stored anchors', () async {
    final disk = MemoryStorage();
    final s = make();
    s.open('old', task('1'));
    await PanePersistence(disk, scope).save(s, 'old', at: 1);
    final fresh = make()..open('new', task('2'));
    await PanePersistence(disk, scope).save(fresh, 'new', at: 2);
    final r = await PanePersistence(disk, scope).restore(s.registry);
    expect(r.anchors.keys, containsAll(['old', 'new']));
  });

  test('200 anchor cap evicts least recently written, not visited', () async {
    final disk = MemoryStorage();
    final s = make();
    final persistence = PanePersistence(disk, scope);
    for (var i = 0; i < 200; i++) {
      s.open('$i', task('1'));
      await persistence.save(s, '$i', at: i);
    }
    await persistence.save(s, '0', at: 200);
    s.open('200', task('1'));
    await persistence.save(s, '200', at: 201);
    final r = await persistence.restore(s.registry);
    expect(r.anchors.length, 200);
    expect(r.anchors.containsKey('1'), false);
    expect(r.anchors.containsKey('0'), true);
  });
}

class MemoryStorage implements PaneDeviceStorage {
  final records = <PaneScope, String>{};
  @override
  Future<String?> read(PaneScope scope) async => records[scope];
  @override
  Future<void> write(PaneScope scope, String value) async {
    records[scope] = value;
  }
}
