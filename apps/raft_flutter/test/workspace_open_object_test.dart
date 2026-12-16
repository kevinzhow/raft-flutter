import 'package:flutter_test/flutter_test.dart';

import 'package:raft_flutter/workspace/open_object.dart';
import 'package:raft_flutter/workspace/object_modules.dart';
import 'package:raft_flutter/workspace/workspace_panes.dart';

void main() {
  test('module identities and placement preserve the legacy boundaries', () {
    final registry = workspaceObjectModules();
    final refs = [
      ObjectRef('task', {'taskId': 't', 'channelId': 'c'}),
      ObjectRef('thread', {'parentMessageId': 'm', 'channelId': 'c'}),
      ObjectRef('file', {
        'fileId': 'f',
        'file': {'mimeType': 'application/pdf'},
      }),
      ObjectRef('artifact', {'artifactId': ' a ', 'version': 2}),
      ObjectRef('panel', {'panel': 'tasks', 'channelId': 'c'}),
      ObjectRef('newTab', {'id': 'n'}),
      ObjectRef('page', {'url': 'https://example.org'}),
    ];
    expect(refs.map(registry.key), [
      'task:t',
      'thread:m',
      'file:f',
      'artifact:a',
      'panel:c:tasks',
      'newTab:n',
      'page:url:https://example.org/',
    ]);
    for (final ref in refs) {
      for (final source in OpenSource.values) {
        final router = OpenObjectRouter(WorkspacePanes(registry))
          ..anchor = 'channel:c'
          ..registered = true;
        var legacy = 0;
        expect(
          router.openObject(
            ref,
            OpenOptions(source: source),
            legacy: (_, _) {
              legacy++;
              return true;
            },
          ),
          true,
        );
        expect(legacy, 1);
        router.enabled = true;
        expect(
          router.openInShell(
            ref,
            OpenOptions(source: source, objectWindow: true),
          ),
          false,
        );
        expect(
          router.openInShell(ref, OpenOptions(source: source, modified: true)),
          false,
        );
      }
    }
  });
  test('authority change drops tabs and closed history', () {
    final router = OpenObjectRouter(WorkspacePanes(workspaceObjectModules()));
    router.setAuthority('alice:server1');
    router.panes.open('tasks', ObjectRef('task', {'taskId': 't'}));
    router.setAuthority('alice:server1');
    expect(router.panes.tabs.length, 1);
    router.setAuthority('bob:server1');
    expect(router.panes.tabs, isEmpty);
    expect(router.panes.anchors, isEmpty);
    router.panes.open('tasks', ObjectRef('task', {'taskId': 't'}));
    router.setAuthority('bob:server2');
    expect(router.panes.tabs, isEmpty);
  });

  test('route matrix follows pinned Web independently of layout', () {
    for (final layout in TabLayout.values) {
      for (final source in OpenSource.values) {
        for (final enabled in [false, true]) {
          for (final modified in [false, true]) {
            for (final background in [false, true]) {
              final model = WorkspacePanes(workspaceObjectModules());
              final router = OpenObjectRouter(model)
                ..anchor = 'channel:c'
                ..enabled = enabled
                ..registered = true;
              var legacy = 0;
              router.openObject(
                ObjectRef('task', {'taskId': 't'}),
                OpenOptions(
                  source: source,
                  modified: modified,
                  background: background,
                ),
                legacy: (_, _) {
                  legacy++;
                  return true;
                },
              );
              final routed =
                  enabled &&
                  !modified &&
                  source != OpenSource.list &&
                  source != OpenSource.url;
              expect(
                legacy,
                routed ? 0 : 1,
                reason: '$layout $source $enabled $modified $background',
              );
              expect(model.tabs.length, routed ? 1 : 0);
            }
          }
        }
      }
    }
  });
  test('dedupe, background, visible toggle and unknown fallback', () {
    final model = WorkspacePanes(workspaceObjectModules());
    final router = OpenObjectRouter(model)
      ..anchor = 'tasks'
      ..enabled = true
      ..registered = true;
    final ref = ObjectRef('task', {'taskId': 't'});
    const options = OpenOptions(source: OpenSource.conversation);
    expect(router.openInShell(ref, options), true);
    final id = model.tabs.keys.single;
    router.openInShell(ObjectRef('task', {'taskId': 'u'}), options);
    final front = model.paneOf(id)!.front;
    router.openInShell(
      ref,
      const OpenOptions(source: OpenSource.conversation, background: true),
    );
    expect(model.paneOf(id)!.front, front);
    expect(model.tabs[id]!.openSeq, 2);
    router.visible = (_) => true;
    router.openInShell(ref, options);
    router.openInShell(
      ref,
      const OpenOptions(source: OpenSource.conversation, toggle: true),
    );
    expect(model.tabs.containsKey(id), false);
    expect(router.openInShell(ObjectRef('unknown', {}), options), false);
    router.registered = false;
    expect(router.openInShell(ref, options), false);
  });
}
