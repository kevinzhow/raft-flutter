// Web v1.45 useTaskPartyIdentity (TaskHandoffCard.tsx:63): in a joint
// conversation a party of a hand-off from the other server is on neither of
// this server's lists, so its avatar and the name people read come from the
// actors table (`POST /actors/resolve`). Elsewhere nothing is asked.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_ui/raft_ui.dart';

const _agent = '0b9c2f4e-1d3a-4c5b-8e7f-a1b2c3d4e5f6';
const _human = '7c6d5e4f-3a2b-4c1d-9e8f-0a1b2c3d4e5f';
const _agentUrl = 'https://cdn.example.invalid/otter.png';
const _humanUrl = '/api/avatars/users/abc123.webp';

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final routes = <String, (int, Object) Function(RequestOptions)>{};
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? s,
    Future<void>? c,
  ) async {
    calls.add(o);
    final route = routes['${o.method} ${o.path}'];
    final (status, body) = route == null
        ? (404, {'error': 'Unexpected endpoint'})
        : route(o);
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(WorkspaceController, _Adapter)> _fixture(String type) async {
  final a = _Adapter();
  a.routes['POST /auth/login'] = (_) => (
    200,
    {
      'accessToken': 'fixture-only',
      'refreshToken': 'fixture-only',
      'user': {'id': 'alice'},
    },
  );
  a.routes['POST /actors/resolve'] = (_) => (
    200,
    {
      'actors': [
        {
          'kind': 'agent',
          'id': _agent,
          'homeServerId': 's2',
          'name': 'otter',
          'displayName': 'Otter Prime',
          'avatarUrl': _agentUrl,
        },
        {
          'kind': 'human',
          'id': _human,
          'homeServerId': 's2',
          'name': 'dana',
          'displayName': 'Dana Park',
          'avatarUrl': _humanUrl,
        },
      ],
    },
  );
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: MemorySessionStore(),
    transport: Dio()..httpClientAdapter = a,
  );
  await client.login('fixture', 'fixture');
  client.selectServer('s1');
  final w = WorkspaceController(client);
  w.server = RaftRecord({'id': 's1', 'role': 'owner'});
  w.channel = RaftChannel({
    'id': 'c1',
    'name': 'shared',
    'type': type,
    'joined': true,
  });
  w.channels = [w.channel!];
  return (w, a);
}

Future<void> _mount(
  WidgetTester t,
  WorkspaceController w, {
  String channelId = 'c1',
  bool thread = false,
}) async {
  t.view
    ..devicePixelRatio = 1
    ..physicalSize = const Size(1280, 900);
  addTearDown(t.view.reset);
  w.messageDomain.ledger.switchServer('s1');
  w.messageDomain.ledger.ingest([
    {
      'id': 'h1',
      'channelId': channelId,
      'seq': '1',
      'messageType': 'system',
      'senderType': 'system',
      'senderId': 'system',
      'content': 'otter handed #7 to dana',
      'createdAt': '2026-11-15T10:42:00Z',
      'actionMetadata': {
        'kind': 'task-assignment',
        'taskNumber': 7,
        'actor': {'type': 'agent', 'id': _agent, 'name': 'otter'},
        'assignee': {'type': 'user', 'id': _human, 'name': 'dana'},
        'reason': 'Review the copy',
      },
    },
  ], expectedGeneration: w.messageDomain.ledger.generation);
  w.messageDomain.visibleIds[channelId] = {'h1'};
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      home: Scaffold(
        body: RaftChatView(controller: w, thread: thread),
      ),
    ),
  );
  for (var i = 0; i < 8; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 100));
  }
}

List<RaftAvatar> _avatars(WidgetTester t) => [
  for (final e
      in find
          .descendant(
            of: find.byType(RaftTaskHandoffCard),
            matching: find.byType(RaftAvatar),
          )
          .evaluate())
    e.widget as RaftAvatar,
];

void main() {
  testWidgets('a joint conversation\'s hand-off card shows the other '
      'server\'s people by their faces and names', (t) async {
    final (w, a) = (await t.runAsync(() => _fixture('joint')))!;
    addTearDown(w.dispose);
    await _mount(t, w);
    final resolve = a.calls.where((c) => c.path == '/actors/resolve');
    expect(resolve, hasLength(1));
    expect(resolve.single.headers['X-Server-Id'], 's1');
    expect(((resolve.single.data as Map)['actors'] as List).toSet(), {
      {'kind': 'agent', 'id': _agent},
      {'kind': 'human', 'id': _human},
    });
    final avatars = _avatars(t);
    expect([for (final v in avatars) v.name], ['Otter Prime', 'Dana Park']);
    String? url(RaftAvatar v) => (v.content as RaftAvatarContent?)?.uploadedUrl;
    expect(url(avatars.first), _agentUrl);
    expect(url(avatars.last), 'https://example.invalid$_humanUrl');
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('outside a joint conversation nothing is looked up', (t) async {
    final (w, a) = (await t.runAsync(() => _fixture('channel')))!;
    addTearDown(w.dispose);
    await _mount(t, w);
    expect(a.calls.where((c) => c.path == '/actors/resolve'), isEmpty);
    expect([for (final v in _avatars(t)) v.name], ['otter', 'dana']);
    await t.pumpWidget(const SizedBox());
  });

  // Web MessageItem.tsx:2154-2157 decides from the thread's source channel
  // (`parentChannelId || message.channelId`), not from the channel the main
  // pane shows: a joint thread opened from Activity, Search or Saved sits
  // beside an ordinary channel.
  testWidgets('a joint thread beside an ordinary channel still asks for the '
      'other server\'s people', (t) async {
    final (w, a) = (await t.runAsync(() => _fixture('channel')))!;
    addTearDown(w.dispose);
    w.channels = [
      w.channel!,
      RaftChannel({
        'id': 'j1',
        'name': 'shared',
        'type': 'joint',
        'joined': true,
      }),
    ];
    w.messageDomain.state.threadParent = RaftMessage({
      'id': 'p1',
      'channelId': 'j1',
      'seq': '1',
      'senderType': 'user',
      'senderId': 'alice',
      'content': 'parent',
      'createdAt': '2026-11-15T10:40:00Z',
    });
    w.threadChannelId = 'thread-j1';
    await _mount(t, w, channelId: 'thread-j1', thread: true);
    expect(a.calls.where((c) => c.path == '/actors/resolve'), hasLength(1));
    expect([for (final v in _avatars(t)) v.name], ['Otter Prime', 'Dana Park']);
    await t.pumpWidget(const SizedBox());
  });

  // An empty display name is no name (as `actorName` reads the actors
  // table): the party is called by its handle.
  testWidgets('a party whose display name is empty is called by its name', (
    t,
  ) async {
    final (w, a) = (await t.runAsync(() => _fixture('channel')))!;
    addTearDown(w.dispose);
    a.routes['GET /agents'] = (_) => (
      200,
      [
        {'id': _agent, 'name': 'otter-bot', 'displayName': ''},
      ],
    );
    a.routes['GET /servers/s1/members'] = (_) => (200, const <Object>[]);
    await _mount(t, w);
    expect(_avatars(t).first.name, 'otter-bot');
    await t.pumpWidget(const SizedBox());
  });
}
