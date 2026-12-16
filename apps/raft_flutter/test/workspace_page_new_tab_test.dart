import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/workspace/page_object.dart';
import 'package:raft_flutter/workspace/raft_own_page.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';

void main() {
  test(
    'New tab dispatches own addresses and browser fallback without framing',
    () {
      final r = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()))
        ..anchor = 'channel:c1'
        ..enabled = true
        ..registered = true;
      r.ownPage = (ref) => raftOwnPageOf(ref, ['raft.example']);
      final calls = <String>[];
      r.openOwnPage = (url) {
        calls.add('own:$url');
        return true;
      };
      r.openBrowser = (url) {
        calls.add('browser:$url');
        return true;
      };
      final id = r.panes.open(
        r.anchor!,
        ObjectRef('newTab', {'id': 'dispatch'}),
      );
      final options = OpenOptions(source: OpenSource.newTab, openerTab: id);
      expect(
        r.openInShell(
          ObjectRef('page', {'url': 'https://raft.example/s/test/channels/c1'}),
          options,
        ),
        true,
      );
      expect(
        r.openInShell(
          ObjectRef('page', {'url': 'https://example.org/'}),
          options,
        ),
        true,
      );
      expect(calls, [
        'own:https://raft.example/s/test/channels/c1',
        'browser:https://example.org/',
      ]);
      expect(r.panes.tabs.length, 1);
      r.registered = false;
      expect(
        r.openInShell(
          ObjectRef('page', {'url': 'https://raft.example/s/test'}),
          options,
        ),
        false,
      );
      expect(calls.length, 2);
    },
  );
  test('domain identity ignores forged app hints', () {
    expect(
      workspaceObjectModules().key(
        ObjectRef('page', {'url': 'https://example.org/'}),
        restoring: true,
      ),
      isNull,
    );
    final pages = PageObjects(desktop: true);
    pages.apps['https://app.example'] = (
      clientId: 'ABC',
      startUrl: 'https://app.example/',
    );
    expect(
      pages.key(ObjectRef('page', {'url': 'https://app.example/a'})),
      'app:abc',
    );
    expect(
      pages.key(
        ObjectRef('page', {
          'url': 'https://other.example/a#x',
          'app': {'clientId': 'ABC'},
        }),
      ),
      'url:https://other.example/a',
    );
    expect(
      pages.key(ObjectRef('page', {'url': 'https://u:p@app.example/'})),
      isNull,
    );
    expect(
      pages.key(
        ObjectRef('page', {
          'app': {'clientId': 'ABC'},
        }),
      ),
      'app:abc',
    );
  });
  test('New tab ordered background, dedupe, replacement and focus', () {
    final model = WorkspacePanes(workspaceObjectModules());
    final router = OpenObjectRouter(model)
      ..enabled = true
      ..registered = true;
    final start = model.open('tasks', ObjectRef('newTab', {'id': 'n'}));
    final pane = model.paneOf(start)!;
    model.open('tasks', ObjectRef('task', {'taskId': 'tail'}));
    model.front(start);
    for (final id in ['a', 'b', 'a']) {
      expect(
        router.openInShell(
          ObjectRef('task', {'taskId': id}),
          OpenOptions(
            source: OpenSource.newTab,
            openerTab: start,
            modified: true,
            backgroundModifier: true,
          ),
        ),
        true,
      );
    }
    expect(pane.tabs.map((id) => model.tabs[id]!.key), [
      'newTab:n',
      'task:a',
      'task:b',
      'task:tail',
    ]);
    expect(pane.front, start);
    router.openInShell(
      ObjectRef('thread', {'parentMessageId': 'm'}),
      OpenOptions(source: OpenSource.newTab, openerTab: start),
    );
    expect(pane.tabs.map((id) => model.tabs[id]!.key), [
      'thread:m',
      'task:a',
      'task:b',
      'task:tail',
    ]);
    expect(model.entry('tasks').closed, isEmpty);
    final next = model.open('tasks', ObjectRef('newTab', {'id': 'next'}));
    router.openInShell(
      ObjectRef('task', {'taskId': 'a'}),
      OpenOptions(source: OpenSource.newTab, openerTab: next),
    );
    expect(model.tabs.containsKey(next), false);
    expect(model.entry('tasks').focused, pane.id);
  });
  test('all kinds x sources x modifiers x flags across layout contracts', () {
    for (final layout in TabLayout.values) {
      for (final kind in [
        'task',
        'artifact',
        'thread',
        'file',
        'panel',
        'page',
        'newTab',
        'unknown',
      ]) {
        for (final source in OpenSource.values) {
          for (final enabled in [false, true]) {
            for (final trigger in [
              'plain',
              'modified',
              'background',
              'middle',
              'other',
              'window',
            ]) {
              final pages = PageObjects(desktop: true);
              final model = WorkspacePanes(
                workspaceObjectModules(pages: pages),
              );
              final router = OpenObjectRouter(model, pages: pages)
                ..anchor = 'tasks'
                ..registered = true
                ..enabled = enabled
                ..fileCanTab = (_, _) => true;
              final ref = ObjectRef(kind, {
                'taskId': 't',
                'artifactId': 'a',
                'parentMessageId': 'm',
                'fileId': 'f',
                'panel': 'tasks',
                'channelId': 'c',
                'url': 'https://example.org/',
                'id': 'n',
              });
              var legacy = 0;
              router.openObject(
                ref,
                OpenOptions(
                  source: source,
                  asTab: true,
                  modified: trigger == 'modified',
                  middle: trigger == 'middle',
                  background: trigger == 'background',
                  otherButton: trigger == 'other',
                  objectWindow: trigger == 'window',
                ),
                legacy: (_, _) {
                  legacy++;
                  return true;
                },
              );
              final routed =
                  enabled &&
                  kind != 'unknown' &&
                  source != OpenSource.list &&
                  source != OpenSource.url &&
                  !['modified', 'other', 'window'].contains(trigger);
              expect(
                legacy,
                routed ? 0 : 1,
                reason: '$layout $kind $source $enabled $trigger',
              );
              expect(model.tabs.length, routed ? 1 : 0);
            }
          }
        }
      }
    }
  });
  test('list beside slot replaces without removing retained tabs', () {
    final model = WorkspacePanes(workspaceObjectModules());
    model.open('tasks', ObjectRef('task', {'taskId': 'kept'}));
    for (final id in ['one', 'two']) {
      model.open('tasks', ObjectRef('task', {'taskId': id}), beside: true);
    }
    expect(model.tabs.values.map((t) => t.key), ['task:kept', 'task:two']);
  });
}
