import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/composer_slot.dart';
import 'package:raft_flutter/features/dictation_contact_hints.dart';
import 'package:raft_ui/raft_ui.dart';

class _FlagClient extends RaftClient {
  _FlagClient({this.waitForFlag})
    : super(
        origin: 'https://dictation.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'viewer'});
    selectServer('server');
  }

  final requests = <String>[];
  final Future<void>? waitForFlag;

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    requests.add(path);
    await waitForFlag;
    return {
      'evaluations': [
        {'key': 'voice_dictation_v1', 'enabled': true},
      ],
    };
  }
}

void main() {
  test(
    'dictation hints use visible conversation names in the active server',
    () {
      final client = _FlagClient();
      final workspace = WorkspaceController(client, ownsClient: false)
        ..server = RaftRecord({'id': 'server', 'role': 'owner'});
      addTearDown(() async {
        workspace.dispose();
        await client.dispose();
      });
      RaftChannel channel(String id, Map<String, dynamic> fields) =>
          RaftChannel({
            'id': id,
            'serverId': 'server',
            'joined': true,
            'name': '#$id',
            ...fields,
          });
      workspace.channels = [
        channel('older', {'lastMessageAt': '2026-01-01T01:00:00Z'}),
        channel('newer', {'lastMessageAt': '2026-01-01T02:00:00Z'}),
        channel('hidden', {'joined': false, 'type': 'private'}),
        channel('archived', {'archivedAt': '2026-01-01T03:00:00Z'}),
        channel('other', {'serverId': 'other'}),
      ];
      workspace.dms = [
        channel('peer', {
          'type': 'dm',
          'peerDisplayName': 'Peer Display',
          'peerName': 'peer',
        }),
      ];
      expect(dictationContactHints(workspace), [
        'Peer Display',
        'peer',
        'newer',
        'older',
      ]);
      expect(client.requests, isEmpty);
      client.selectServer('other');
      expect(dictationContactHints(workspace), isEmpty);
    },
  );

  testWidgets('the joined Android composer requests permission only on tap', (
    tester,
  ) async {
    const bridge = MethodChannel('app.raft/dictation-capture');
    final messenger = tester.binding.defaultBinaryMessenger;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(bridge, (call) async {
      calls.add(call.method);
      return call.method == 'available';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(bridge, null));
    final flag = Completer<void>();
    final client = _FlagClient(waitForFlag: flag.future);
    final workspace = WorkspaceController(client, ownsClient: false)
      ..server = RaftRecord({'id': 'server', 'role': 'member'})
      ..channel = RaftChannel({'id': 'channel', 'joined': true});
    addTearDown(() async {
      workspace.dispose();
      await client.dispose();
    });
    final handle = RaftComposerHandle();
    const mic = ValueKey('composer-dictation');

    await tester.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ComposerSlot(
            controller: workspace,
            thread: false,
            handoff: (handle: handle, active: () => true),
            builder: (context, voice) => RaftComposer(
              handle: handle,
              initialDraft: 'Keep this draft',
              dictation: voice,
              onSend: (draft) async => false,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(mic), findsNothing);
    expect(calls, ['available']);
    expect(client.requests, ['/feature-flags/evaluate']);

    final field = find.byType(EditableText);
    await tester.tap(field);
    await tester.pumpAndSettle();
    final first = tester.widget<EditableText>(field);
    const selection = TextSelection(baseOffset: 5, extentOffset: 9);
    first.controller.selection = selection;
    await tester.pump();
    expect(first.focusNode.hasFocus, isTrue);
    flag.complete();
    await tester.pumpAndSettle();
    final current = tester.widget<EditableText>(field);
    expect(current.controller, same(first.controller));
    expect(current.focusNode, same(first.focusNode));
    expect(current.focusNode.hasFocus, isTrue);
    expect(current.controller.selection, selection);
    expect(find.byKey(mic), findsOneWidget);

    await tester.tap(find.byKey(mic));
    await tester.pumpAndSettle();
    expect(calls, ['available', 'requestPermission']);
    expect(client.requests, ['/feature-flags/evaluate']);
    expect(find.text('Keep this draft'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.android));
}
