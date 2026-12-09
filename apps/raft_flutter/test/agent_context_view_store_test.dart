import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/agent_context_view_api.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/agent_context_view_store.dart';
import 'package:raft_flutter/features/channel_side_store.dart';
import 'package:raft_ui/raft_ui.dart';

Map<String, dynamic> _availableStatusJson({
  String runtime = 'claude-code',
  int retentionDays = 30,
}) => {
  'state': 'available',
  'runtime': runtime,
  'computer': {'id': 'comp-1', 'name': 'K8-Plus'},
  'computerOwner': {'id': 'user-owner', 'name': 'Kevin'},
  'retainedSince': '2026-11-01T00:00:00Z',
  'retentionDays': retentionDays,
};

Map<String, dynamic> _unavailableStatusJson({
  String reason = 'offline',
  String runtime = 'claude-code',
}) => {
  'state': 'unavailable',
  'reason': reason,
  'runtime': runtime,
  'computer': {'id': 'comp-1', 'name': 'K8-Plus'},
  'computerOwner': {'id': 'user-owner', 'name': 'Kevin'},
  'retainedSince': '2026-11-01T00:00:00Z',
  'retentionDays': 30,
};

Map<String, dynamic> _validContextPayload({
  String messageId = 'msg-1',
  String? verification = 'verified',
  Map<String, dynamic> extraFields = const {},
}) => {
  'runtime': 'claude-code',
  'model': 'claude-sonnet-4-6',
  'sessionId': 'sess-1',
  'requestAt': '2026-12-09T07:00:00Z',
  'messageId': messageId,
  'tokens': {'input': 1200, 'cacheRead': 400, 'total': 1600},
  'system': [
    {'text': 'You are a helpful agent.'},
  ],
  'tools': [
    {
      'name': 'raft_send',
      'description': 'Send a message',
      'inputSchema': {'type': 'object'},
    },
  ],
  'messages': [
    {
      'role': 'user',
      'parts': [
        {'kind': 'text', 'text': 'Hello'},
      ],
    },
    {
      'role': 'assistant',
      'parts': [
        {
          'kind': 'tool_use',
          'toolName': 'raft_send',
          'toolUseId': 'tu-1',
          'input': {'text': 'Hi!'},
        },
      ],
    },
  ],
  'compaction': {'happened': false},
  'trigger': {'messageIndex': 1, 'partIndex': 0, 'toolUseId': 'tu-1'},
  'redactions': {'raft_key': 1},
  'source': {'kind': 'native', 'format': 'claude_jsonl', 'version': '1'},
  'verification': ?verification,
  ...extraFields,
};

Map<String, dynamic> _okAnswerJson({
  String messageId = 'msg-1',
  String? verification = 'verified',
  Map<String, dynamic> extraFields = const {},
}) => {
  'ok': true,
  'context': _validContextPayload(
    messageId: messageId,
    verification: verification,
    extraFields: extraFields,
  ),
};

OpenAgentContextView _view({
  String agentId = 'agent-1',
  String messageId = 'msg-1',
  String hostChannelId = 'ch-1',
  String conversationId = 'ch-1',
}) => OpenAgentContextView(
  agentId: agentId,
  messageId: messageId,
  agentName: 'Cindy',
  agentAvatarUrl: null,
  content: 'Hello from Cindy',
  createdAt: '2026-12-09T07:00:00Z',
  conversationId: conversationId,
  hostChannelId: hostChannelId,
);

class _FakeWorkspaceClient extends RaftClient {
  _FakeWorkspaceClient()
    : super(
        origin: 'https://context-view.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'user-me'});
    selectServer('srv-1');
  }

  final ingress = StreamController<RaftEvent>.broadcast(sync: true);
  final streamRequests = <String>[];
  UploadCancellation? lastCancellation;
  Future<ResponseBody> Function(String path, UploadCancellation? cancellation)?
  onGetStream;

  @override
  Stream<RaftEvent> get events => ingress.stream;

  @override
  Future<ResponseBody> getStream(
    String path, {
    Map<String, String>? headers,
    UploadCancellation? cancellation,
    Duration receiveTimeout = const Duration(seconds: 45),
  }) {
    streamRequests.add(path);
    lastCancellation = cancellation;
    final handler = onGetStream;
    if (handler != null) {
      return handler(path, cancellation);
    }
    throw StateError('Unhandled getStream: $path');
  }

  @override
  Future<void> dispose() async {
    await ingress.close();
    await super.dispose();
  }
}

class _FakeWorkspace extends WorkspaceController {
  _FakeWorkspace(super.client);

  RaftChannel? _channelOverride;
  RaftRecord? _serverOverride = RaftRecord({'id': 'srv-1', 'role': 'owner'});
  Future<dynamic> Function(String path, Map<String, dynamic>? query)? onQuery;

  @override
  RaftChannel? get channel => _channelOverride;

  set channelOverride(RaftChannel? next) {
    _channelOverride = next;
    notifyListeners();
  }

  @override
  RaftRecord? get server => _serverOverride;

  set serverOverride(RaftRecord? next) {
    _serverOverride = next;
    notifyListeners();
  }

  @override
  Future<dynamic> query(String path, {Map<String, dynamic>? query}) {
    final handler = onQuery;
    if (handler != null) return handler(path, query);
    throw StateError('Unhandled query: $path');
  }

  void notifyChange() => notifyListeners();
}

ResponseBody _utf8ResponseBody(String text, {int statusCode = 200}) {
  final bytes = Uint8List.fromList(utf8.encode(text));
  return ResponseBody(Stream<Uint8List>.fromIterable([bytes]), statusCode);
}

void main() {
  group('AgentContextViewApi', () {
    test('encodes path segments and omits /api prefix', () {
      expect(
        AgentContextViewApi.statusPath('agent/1?x'),
        '/agents/agent%2F1%3Fx/context-view/status',
      );
      expect(
        AgentContextViewApi.contextPath('a/1', 'm/2'),
        '/agents/a%2F1/messages/m%2F2/context',
      );
      expect(
        AgentContextViewApi.viewedByPath('a/1'),
        '/agents/a%2F1/context-views',
      );
    });

    test(
      'fetchStatus maps 200, 404, non-404 errors, and malformed JSON',
      () async {
        final responses = <Object>[
          _availableStatusJson(),
          _unavailableStatusJson(reason: 'old_daemon'),
          RaftApiException.response('Agent not found', status: 404),
          RaftApiException.response('Internal error', status: 500),
          const RaftApiException('Network down'),
          {'state': 'available'}, // missing required runtime
          StateError('boom'),
        ];
        var index = 0;
        final recordedPaths = <String>[];

        final api = AgentContextViewApi(
          query: (path, {query}) async {
            recordedPaths.add(path);
            final next = responses[index++];
            if (next is Exception || next is Error) {
              throw next;
            }
            return next;
          },
        );

        final r0 = await api.fetchStatus('agent-1');
        expect(r0, isA<AgentContextViewStatusLoaded>());
        expect(
          (r0 as AgentContextViewStatusLoaded).status,
          isA<AgentContextViewStatusAvailable>(),
        );
        expect(recordedPaths.first, '/agents/agent-1/context-view/status');

        final r1 = await api.fetchStatus('agent-1');
        expect(r1, isA<AgentContextViewStatusLoaded>());
        final unavailable =
            (r1 as AgentContextViewStatusLoaded).status
                as AgentContextViewStatusUnavailable;
        expect(unavailable.reason, AgentContextViewStatusReason.oldDaemon);

        expect(
          await api.fetchStatus('agent-1'),
          const AgentContextViewStatusGone(),
        );
        expect(
          await api.fetchStatus('agent-1'),
          const AgentContextViewStatusFailed(),
        );
        expect(
          await api.fetchStatus('agent-1'),
          const AgentContextViewStatusFailed(),
        );
        expect(
          await api.fetchStatus('agent-1'),
          const AgentContextViewStatusFailed(),
        );
        expect(
          await api.fetchStatus('agent-1'),
          const AgentContextViewStatusFailed(),
        );
      },
    );

    test(
      'fetchContext parses raw JSON string preserving unknown fields, decoded map fallback, 404, and malformed payloads',
      () async {
        UploadCancellation? seenCancel;
        final rawText = jsonEncode(
          _okAnswerJson(extraFields: {'futureField': 'keep-me'}),
        );
        final api = AgentContextViewApi(
          query: (path, {query}) async => throw UnimplementedError(),
          rawGet: (path, {cancellation}) async {
            seenCancel = cancellation;
            expect(path, '/agents/agent-1/messages/msg-1/context');
            return rawText;
          },
        );

        final cancel = UploadCancellation();
        final ok = await api.fetchContext(
          'agent-1',
          'msg-1',
          cancellation: cancel,
        );
        expect(seenCancel, same(cancel));
        expect(ok, isA<AgentContextViewAnswerOk>());
        final answerOk = ok as AgentContextViewAnswerOk;
        expect(answerOk.context.messageId, 'msg-1');
        expect(answerOk.raw, contains('"futureField": "keep-me"'));

        // Decoded map fallback when rawGet is omitted.
        final mapFallbackApi = AgentContextViewApi(
          query: (path, {query}) async => _okAnswerJson(messageId: 'msg-2'),
        );
        final mapOk = await mapFallbackApi.fetchContext('agent-1', 'msg-2');
        expect(mapOk, isA<AgentContextViewAnswerOk>());
        expect((mapOk as AgentContextViewAnswerOk).context.messageId, 'msg-2');

        // Structured failure with tooLargeCause + computer metadata.
        final tooLargeApi = AgentContextViewApi(
          query: (path, {query}) async => throw UnimplementedError(),
          rawGet: (path, {cancellation}) async => jsonEncode({
            'ok': false,
            'reason': 'too_large',
            'tooLargeCause': 'request',
            'computer': {'id': 'c1', 'name': 'Mini'},
            'computerOwner': {'id': 'u1', 'name': 'Alice'},
          }),
        );
        final failed = await tooLargeApi.fetchContext('agent-1', 'msg-1');
        expect(
          failed,
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.tooLarge,
            tooLargeCause: AgentContextViewTooLargeCause.request,
            computer: AgentContextViewNamed(id: 'c1', name: 'Mini'),
            computerOwner: AgentContextViewNamed(id: 'u1', name: 'Alice'),
          ),
        );

        // Truncated/malformed raw JSON -> readFailed.
        final brokenApi = AgentContextViewApi(
          query: (path, {query}) async => throw UnimplementedError(),
          rawGet: (path, {cancellation}) async => '{"ok":true,"context":{',
        );
        expect(
          await brokenApi.fetchContext('agent-1', 'msg-1'),
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.readFailed,
          ),
        );

        // HTTP 404 -> Gone; HTTP 500 -> readFailed.
        final goneApi = AgentContextViewApi(
          query: (path, {query}) async => throw UnimplementedError(),
          rawGet: (path, {cancellation}) async =>
              throw RaftApiException.response('Agent not found', status: 404),
        );
        expect(
          await goneApi.fetchContext('agent-1', 'msg-1'),
          const AgentContextViewAnswerGone(),
        );

        final errorApi = AgentContextViewApi(
          query: (path, {query}) async => throw UnimplementedError(),
          rawGet: (path, {cancellation}) async =>
              throw RaftApiException.response('Server error', status: 500),
        );
        expect(
          await errorApi.fetchContext('agent-1', 'msg-1'),
          const AgentContextViewAnswerFailed(
            reason: AgentContextViewFailureReason.readFailed,
          ),
        );
      },
    );

    test(
      'fetchViewedBy passes messageId query and returns null on errors',
      () async {
        String? seenPath;
        Map<String, dynamic>? seenQuery;
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            seenPath = path;
            seenQuery = query;
            return {
              'views': [
                {
                  'viewer': {'id': 'user-1', 'name': 'Alice'},
                  'at': '2026-12-09T07:05:00Z',
                  'outcome': 'ok',
                },
                {
                  'viewer': {'id': 'agent-2', 'name': 'Bob'},
                  'viewerKind': 'agent',
                  'at': '2026-12-09T07:04:00Z',
                  'outcome': 'ok',
                },
              ],
            };
          },
        );

        final records = await api.fetchViewedBy('agent-1', messageId: 'msg-1');
        expect(seenPath, '/agents/agent-1/context-views');
        expect(seenQuery, {'messageId': 'msg-1'});
        expect(records, hasLength(2));
        expect(records![0].isAgentViewer, isFalse);
        expect(records[1].isAgentViewer, isTrue);

        final failingApi = AgentContextViewApi(
          query: (path, {query}) async =>
              throw RaftApiException.response('Agent not found', status: 404),
        );
        expect(
          await failingApi.fetchViewedBy('agent-1', messageId: 'msg-1'),
          isNull,
        );
      },
    );

    test(
      'fromWorkspace reads context via client.getStream with cancellation and 404 detection',
      () async {
        final client = _FakeWorkspaceClient();
        final workspace = _FakeWorkspace(client);
        addTearDown(() async {
          workspace.dispose();
          await client.dispose();
        });

        client.onGetStream = (path, cancellation) async {
          if (path.endsWith('/msg-404/context')) {
            throw RaftApiException.response('Agent not found', status: 404);
          }
          return _utf8ResponseBody(
            jsonEncode(_okAnswerJson(messageId: 'msg-1')),
          );
        };
        workspace.onQuery = (path, query) async {
          if (path == '/agents/agent-1/context-view/status') {
            return _availableStatusJson();
          }
          if (path == '/agents/agent-1/context-views') {
            return {'views': []};
          }
          throw StateError('Unexpected path: $path');
        };

        final api = AgentContextViewApi.fromWorkspace(workspace);
        expect(
          await api.fetchStatus('agent-1'),
          isA<AgentContextViewStatusLoaded>(),
        );

        final cancel = UploadCancellation();
        final ok = await api.fetchContext(
          'agent-1',
          'msg-1',
          cancellation: cancel,
        );
        expect(ok, isA<AgentContextViewAnswerOk>());
        expect(client.streamRequests, [
          '/agents/agent-1/messages/msg-1/context',
        ]);
        expect(client.lastCancellation, same(cancel));

        final gone = await api.fetchContext('agent-1', 'msg-404');
        expect(gone, const AgentContextViewAnswerGone());

        expect(await api.fetchViewedBy('agent-1', messageId: 'msg-1'), isEmpty);
      },
    );
  });

  group('AgentContextViewStore status cache', () {
    test(
      'deduplicates concurrent loadStatus calls and respects 30s TTL and force',
      () async {
        var now = DateTime.utc(2026, 12, 9, 12, 0, 0);
        var statusCalls = 0;
        Completer<dynamic>? pending;

        final api = AgentContextViewApi(
          query: (path, {query}) {
            statusCalls++;
            if (pending != null) return pending.future;
            return Future<dynamic>.value(_availableStatusJson());
          },
        );
        final store = AgentContextViewStore.forTest(api: api, now: () => now);
        addTearDown(store.dispose);

        pending = Completer<dynamic>();
        final f1 = store.loadStatus('agent-1');
        final f2 = store.loadStatus('agent-1');
        expect(identical(f1, f2), isTrue);
        expect(statusCalls, 1);
        expect(store.isStatusPending('agent-1'), isTrue);
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoading>(),
        );

        pending.complete(_availableStatusJson());
        pending = null;
        await Future.wait([f1, f2]);

        expect(store.isStatusPending('agent-1'), isFalse);
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoaded>(),
        );

        // Within 30s TTL: cache hit, no extra network request.
        now = now.add(const Duration(seconds: 29));
        await store.loadStatus('agent-1');
        expect(statusCalls, 1);

        // force: true bypasses fresh cache.
        await store.loadStatus('agent-1', force: true);
        expect(statusCalls, 2);

        // At +30s from last fetch: expired, refetches automatically.
        now = now.add(const Duration(seconds: 30));
        await store.loadStatus('agent-1');
        expect(statusCalls, 3);
      },
    );

    test(
      '404 caches Gone for TTL and closes panel if open for that agent',
      () async {
        var now = DateTime.utc(2026, 12, 9, 12, 0, 0);
        var statusCalls = 0;
        var return404 = false;

        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              statusCalls++;
              if (return404) {
                throw RaftApiException.response('Agent not found', status: 404);
              }
              return _availableStatusJson();
            }
            return {'views': []};
          },
          rawGet: (path, {cancellation}) async =>
              jsonEncode(_okAnswerJson(messageId: 'msg-1')),
        );
        final store = AgentContextViewStore.forTest(api: api, now: () => now);
        addTearDown(store.dispose);

        await store.openFor(_view(agentId: 'agent-1', messageId: 'msg-1'));
        expect(store.open, isNotNull);
        expect(store.answer, isA<AgentContextViewAnswerOk>());
        expect(statusCalls, 1);

        // Reloading status with 404 caches Gone and closes the open view.
        return404 = true;
        await store.loadStatus('agent-1', force: true);
        expect(statusCalls, 2);
        expect(
          store.statusFetchFor('agent-1'),
          const AgentContextViewStatusGone(),
        );
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryGone>(),
        );
        expect(store.open, isNull);
        expect(store.answer, isNull);

        // Gone is cached for 30s (no re-query within TTL).
        now = now.add(const Duration(seconds: 20));
        await store.loadStatus('agent-1');
        expect(statusCalls, 2);

        // After 30s TTL expires, it asks again.
        now = now.add(const Duration(seconds: 15));
        await store.loadStatus('agent-1');
        expect(statusCalls, 3);
      },
    );

    test(
      'non-404 status errors drop cached status and are never cached as fresh',
      () async {
        var statusCalls = 0;
        Completer<dynamic>? retryCompleter;

        final api = AgentContextViewApi(
          query: (path, {query}) async {
            statusCalls++;
            if (statusCalls == 1) return _availableStatusJson();
            if (statusCalls == 2) {
              throw RaftApiException.response(
                'Service unavailable',
                status: 503,
              );
            }
            return retryCompleter!.future;
          },
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        await store.loadStatus('agent-1');
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoaded>(),
        );

        // Forced reload fails -> drops kept status, records Failed.
        await store.loadStatus('agent-1', force: true);
        expect(
          store.statusFetchFor('agent-1'),
          const AgentContextViewStatusFailed(),
        );
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryFailed>(),
        );

        // Calling loadStatus without force retries because Failed is not fresh;
        // while pending, statusEntryFor reports Loading so UI shows spinner.
        retryCompleter = Completer<dynamic>();
        final retryFuture = store.loadStatus('agent-1');
        expect(statusCalls, 3);
        expect(store.isStatusPending('agent-1'), isTrue);
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoading>(),
        );

        retryCompleter.complete(_availableStatusJson());
        await retryFuture;
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoaded>(),
        );
      },
    );

    test('markGone caches Gone and notifies listeners', () {
      var notifications = 0;
      final store = AgentContextViewStore.forTest(
        api: AgentContextViewApi(query: (path, {query}) async => null),
      );
      addTearDown(store.dispose);
      store.addListener(() => notifications++);

      store.markGone('agent-9');
      expect(notifications, 1);
      expect(
        store.statusFetchFor('agent-9'),
        const AgentContextViewStatusGone(),
      );
      expect(
        store.statusEntryFor('agent-9'),
        isA<AgentContextViewStatusEntryGone>(),
      );
    });
  });

  group('AgentContextViewStore openFor, generation guard, abort, retry', () {
    test(
      'openFor focuses context, loads status + context + viewedBy, and avoids duplicate attempt on same message',
      () async {
        var focusCount = 0;
        var contextCalls = 0;
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            if (path.endsWith('/context-views')) {
              return {
                'views': [
                  {
                    'viewer': {'id': 'user-me', 'name': 'Me'},
                    'at': '2026-12-09T07:05:00Z',
                    'outcome': 'ok',
                  },
                ],
              };
            }
            throw StateError('Unexpected path: $path');
          },
          rawGet: (path, {cancellation}) async {
            contextCalls++;
            return jsonEncode(_okAnswerJson(messageId: 'msg-1'));
          },
        );
        final store = AgentContextViewStore.forTest(
          api: api,
          currentUserId: () => 'user-me',
          onFocusContext: () => focusCount++,
        );
        addTearDown(store.dispose);

        final view = _view();
        await store.openFor(view);

        expect(focusCount, 1);
        expect(store.open, view);
        expect(contextCalls, 1);
        expect(store.answer, isA<AgentContextViewAnswerOk>());
        expect(store.bodyState, isA<AgentContextViewBodyContent>());
        expect(store.verifiedSource, AgentContextViewSourceKind.native);
        expect(store.viewedBy, hasLength(1));

        // Re-opening the same message does NOT issue a second audited context request.
        await store.openFor(view);
        expect(focusCount, 2);
        expect(contextCalls, 1);
      },
    );

    test(
      'switching open message cancels previous HTTP request and discards stale response',
      () async {
        final contextCompleters = <String, Completer<Object?>>{};
        final cancellations = <String, UploadCancellation>{};

        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {'views': []};
          },
          rawGet: (path, {cancellation}) {
            final completer = Completer<Object?>();
            contextCompleters[path] = completer;
            if (cancellation != null) {
              cancellations[path] = cancellation;
            }
            return completer.future;
          },
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        final viewA = _view(messageId: 'msg-a');
        final viewB = _view(messageId: 'msg-b');
        const pathA = '/agents/agent-1/messages/msg-a/context';
        const pathB = '/agents/agent-1/messages/msg-b/context';

        final futureA = store.openFor(viewA);
        await Future<void>.delayed(Duration.zero);
        expect(contextCompleters.containsKey(pathA), isTrue);
        expect(store.answer, const AgentContextViewAnswerLoading());
        expect(cancellations[pathA]!.cancelled, isFalse);

        // Switch to viewB before viewA finishes.
        final futureB = store.openFor(viewB);
        await Future<void>.delayed(Duration.zero);
        expect(cancellations[pathA]!.cancelled, isTrue);
        expect(store.open, viewB);
        expect(store.answer, const AgentContextViewAnswerLoading());
        expect(contextCompleters.containsKey(pathB), isTrue);

        // Stale response for viewA arrives late: must be ignored.
        contextCompleters[pathA]!.complete(
          jsonEncode(_okAnswerJson(messageId: 'msg-a')),
        );
        await futureA;
        expect(store.open, viewB);
        expect(store.answer, const AgentContextViewAnswerLoading());

        // Response for viewB arrives: applied cleanly.
        contextCompleters[pathB]!.complete(
          jsonEncode(_okAnswerJson(messageId: 'msg-b')),
        );
        await futureB;
        expect(store.answer, isA<AgentContextViewAnswerOk>());
        expect(
          (store.answer! as AgentContextViewAnswerOk).context.messageId,
          'msg-b',
        );
      },
    );

    test(
      'close() aborts in-flight context fetch and discards late response',
      () async {
        final contextCompleter = Completer<Object?>();
        UploadCancellation? seenCancel;

        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {'views': []};
          },
          rawGet: (path, {cancellation}) {
            seenCancel = cancellation;
            return contextCompleter.future;
          },
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        final openFuture = store.openFor(_view());
        await Future<void>.delayed(Duration.zero);
        expect(seenCancel, isNotNull);
        expect(seenCancel!.cancelled, isFalse);

        store.close();
        expect(seenCancel!.cancelled, isTrue);
        expect(store.open, isNull);
        expect(store.answer, isNull);
        expect(store.viewedBy, isNull);

        contextCompleter.complete(jsonEncode(_okAnswerJson()));
        await openFuture;
        expect(store.open, isNull);
        expect(store.answer, isNull);
      },
    );

    test(
      'close() while status is loading prevents context fetch from starting',
      () async {
        final statusCompleter = Completer<dynamic>();
        var contextCalls = 0;

        final api = AgentContextViewApi(
          query: (path, {query}) => statusCompleter.future,
          rawGet: (path, {cancellation}) async {
            contextCalls++;
            return jsonEncode(_okAnswerJson());
          },
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        final openFuture = store.openFor(_view());
        store.close();
        statusCompleter.complete(_availableStatusJson());
        await openFuture;

        expect(contextCalls, 0);
        expect(store.open, isNull);
      },
    );

    test(
      '404 on context fetch caches Gone and closes open panel without calling viewedBy',
      () async {
        var viewedByCalls = 0;
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            viewedByCalls++;
            return {'views': []};
          },
          rawGet: (path, {cancellation}) async =>
              throw RaftApiException.response('Agent not found', status: 404),
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        await store.openFor(_view());
        expect(store.open, isNull);
        expect(store.answer, isNull);
        expect(
          store.statusFetchFor('agent-1'),
          const AgentContextViewStatusGone(),
        );
        expect(viewedByCalls, 0);
      },
    );

    test(
      'unavailable status skips context fetch and loads viewedBy only',
      () async {
        var contextCalls = 0;
        var viewedByCalls = 0;
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _unavailableStatusJson(reason: 'offline');
            }
            if (path.endsWith('/context-views')) {
              viewedByCalls++;
              return {
                'views': [
                  {
                    'viewer': {'id': 'user-me', 'name': 'Me'},
                    'at': '2026-12-09T07:05:00Z',
                    'outcome': 'cancelled',
                  },
                ],
              };
            }
            throw StateError('Unexpected path: $path');
          },
          rawGet: (path, {cancellation}) async {
            contextCalls++;
            return jsonEncode(_okAnswerJson());
          },
        );
        final store = AgentContextViewStore.forTest(
          api: api,
          currentUserId: () => 'user-me',
        );
        addTearDown(store.dispose);

        await store.openFor(_view());
        expect(contextCalls, 0);
        expect(viewedByCalls, 1);
        expect(store.answer, isNull);
        expect(
          store.bodyState,
          const AgentContextViewBodyBanner(
            reason: AgentContextViewBannerReason.offline,
            retry: true,
          ),
        );
        // No self-outcome patch on unavailable (no attempt was made).
        expect(store.viewedBy, hasLength(1));
        expect(
          store.viewedBy!.first.outcome,
          AgentContextViewOutcome.cancelled,
        );
      },
    );

    test(
      'retry() forces status reload and starts a new context attempt',
      () async {
        var statusCalls = 0;
        var contextCalls = 0;
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              statusCalls++;
              return _availableStatusJson();
            }
            return {'views': []};
          },
          rawGet: (path, {cancellation}) async {
            contextCalls++;
            if (contextCalls == 1) {
              return jsonEncode({'ok': false, 'reason': 'offline'});
            }
            return jsonEncode(_okAnswerJson());
          },
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        // Retry when nothing is open is a no-op.
        await store.retry();
        expect(statusCalls, 0);

        await store.openFor(_view());
        expect(statusCalls, 1);
        expect(contextCalls, 1);
        expect(store.answer, isA<AgentContextViewAnswerFailed>());

        await store.retry();
        expect(statusCalls, 2);
        expect(contextCalls, 2);
        expect(store.answer, isA<AgentContextViewAnswerOk>());
      },
    );
  });

  group('AgentContextViewStore viewedBy self-outcome patch', () {
    test(
      'patches newest human record for currentUserId when server still recorded cancelled',
      () async {
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {
              'views': [
                // Agent viewer with matching id must be skipped.
                {
                  'viewer': {'id': 'user-me', 'name': 'Agent Twin'},
                  'viewerKind': 'agent',
                  'at': '2026-12-09T07:06:00Z',
                  'outcome': 'cancelled',
                },
                // Another human viewer untouched.
                {
                  'viewer': {'id': 'user-other', 'name': 'Bob'},
                  'at': '2026-12-09T07:05:30Z',
                  'outcome': 'cancelled',
                },
                // Newest human row for currentUserId: patched cancelled -> ok.
                {
                  'viewer': {'id': 'user-me', 'name': 'Me'},
                  'at': '2026-12-09T07:05:00Z',
                  'outcome': 'cancelled',
                },
                // Older cancelled row for currentUserId stays cancelled.
                {
                  'viewer': {'id': 'user-me', 'name': 'Me'},
                  'at': '2026-12-09T06:00:00Z',
                  'outcome': 'cancelled',
                },
              ],
            };
          },
          rawGet: (path, {cancellation}) async => jsonEncode(_okAnswerJson()),
        );
        final store = AgentContextViewStore.forTest(
          api: api,
          currentUserId: () => 'user-me',
        );
        addTearDown(store.dispose);

        await store.openFor(_view());
        final views = store.viewedBy!;
        expect(views, hasLength(4));
        expect(views[0].isAgentViewer, isTrue);
        expect(views[0].outcome, AgentContextViewOutcome.cancelled);
        expect(views[1].viewer?.id, 'user-other');
        expect(views[1].outcome, AgentContextViewOutcome.cancelled);
        expect(views[2].viewer?.id, 'user-me');
        expect(views[2].outcome, AgentContextViewOutcome.ok);
        expect(views[3].viewer?.id, 'user-me');
        expect(views[3].outcome, AgentContextViewOutcome.cancelled);
      },
    );

    test(
      'patches cancelled self row with failure outcome when context fails',
      () async {
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {
              'views': [
                {
                  'viewer': {'id': 'user-me', 'name': 'Me'},
                  'at': '2026-12-09T07:05:00Z',
                  'outcome': 'cancelled',
                },
              ],
            };
          },
          rawGet: (path, {cancellation}) async =>
              jsonEncode({'ok': false, 'reason': 'expired'}),
        );
        final store = AgentContextViewStore.forTest(
          api: api,
          currentUserId: () => 'user-me',
        );
        addTearDown(store.dispose);

        await store.openFor(_view());
        expect(store.viewedBy!.single.outcome, AgentContextViewOutcome.expired);
      },
    );

    test(
      'does not overwrite already-settled newest self record or older cancelled record behind it',
      () async {
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {
              'views': [
                {
                  'viewer': {'id': 'user-me', 'name': 'Me'},
                  'at': '2026-12-09T07:05:00Z',
                  'outcome': 'not_found',
                },
                {
                  'viewer': {'id': 'user-me', 'name': 'Me'},
                  'at': '2026-12-09T06:00:00Z',
                  'outcome': 'cancelled',
                },
              ],
            };
          },
          rawGet: (path, {cancellation}) async => jsonEncode(_okAnswerJson()),
        );
        final store = AgentContextViewStore.forTest(
          api: api,
          currentUserId: () => 'user-me',
        );
        addTearDown(store.dispose);

        await store.openFor(_view());
        expect(store.viewedBy![0].outcome, AgentContextViewOutcome.notFound);
        expect(store.viewedBy![1].outcome, AgentContextViewOutcome.cancelled);
      },
    );

    test('viewedBy failure leaves answer intact and viewedBy null', () async {
      final api = AgentContextViewApi(
        query: (path, {query}) async {
          if (path.endsWith('/context-view/status')) {
            return _availableStatusJson();
          }
          throw RaftApiException.response('Error', status: 500);
        },
        rawGet: (path, {cancellation}) async => jsonEncode(_okAnswerJson()),
      );
      final store = AgentContextViewStore.forTest(
        api: api,
        currentUserId: () => 'user-me',
      );
      addTearDown(store.dispose);

      await store.openFor(_view());
      expect(store.answer, isA<AgentContextViewAnswerOk>());
      expect(store.viewedBy, isNull);
    });
  });

  group('AgentContextViewStore channel & workspace lifecycle', () {
    test(
      'keepForChannel closes only when channelId diverges from hostChannelId',
      () async {
        final api = AgentContextViewApi(
          query: (path, {query}) async {
            if (path.endsWith('/context-view/status')) {
              return _availableStatusJson();
            }
            return {'views': []};
          },
          rawGet: (path, {cancellation}) async => jsonEncode(_okAnswerJson()),
        );
        final store = AgentContextViewStore.forTest(api: api);
        addTearDown(store.dispose);

        await store.openFor(
          _view(hostChannelId: 'ch-1', conversationId: 'thread-1'),
        );
        expect(store.open, isNotNull);

        store.keepForChannel('ch-1');
        expect(store.open, isNotNull);

        store.keepForChannel('ch-2');
        expect(store.open, isNull);

        await store.openFor(_view(hostChannelId: 'ch-2'));
        expect(store.open, isNotNull);
        store.keepForChannel(null);
        expect(store.open, isNull);
      },
    );

    test(
      'Expando of(w) focuses ChannelSideStore, closes on channel switch / server switch / sign-out, and disposes with session',
      () async {
        final client = _FakeWorkspaceClient();
        final workspace = _FakeWorkspace(client);
        workspace.channelOverride = RaftChannel({
          'id': 'ch-1',
          'name': 'general',
        });
        addTearDown(() async {
          workspace.dispose();
          await client.dispose();
        });

        workspace.onQuery = (path, query) async {
          if (path.endsWith('/context-view/status')) {
            return _availableStatusJson();
          }
          return {'views': []};
        };
        client.onGetStream = (path, cancellation) async =>
            _utf8ResponseBody(jsonEncode(_okAnswerJson()));

        final store = AgentContextViewStore.of(workspace);
        expect(identical(store, AgentContextViewStore.of(workspace)), isTrue);

        await store.openFor(_view(hostChannelId: 'ch-1'));
        expect(store.open, isNotNull);
        expect(
          ChannelSideStore.of(workspace).focusAt['context'],
          greaterThan(0),
        );
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoaded>(),
        );

        // Unrelated workspace notification in same channel keeps view open.
        workspace.notifyChange();
        expect(store.open, isNotNull);

        // Switching channel closes open view, keeping status cache warm.
        workspace.channelOverride = RaftChannel({
          'id': 'ch-2',
          'name': 'random',
        });
        expect(store.open, isNull);
        expect(
          store.statusEntryFor('agent-1'),
          isA<AgentContextViewStatusEntryLoaded>(),
        );

        // Switching server closes open view AND clears status cache.
        await store.openFor(_view(hostChannelId: 'ch-2'));
        expect(store.open, isNotNull);
        workspace.serverOverride = RaftRecord({
          'id': 'srv-2',
          'role': 'member',
        });
        expect(store.open, isNull);
        expect(store.statusEntryFor('agent-1'), isNull);

        // Sign-out closes open view AND clears status cache.
        await store.openFor(_view(hostChannelId: 'ch-2'));
        expect(store.open, isNotNull);
        client.user = null;
        workspace.notifyChange();
        expect(store.open, isNull);
        expect(store.statusEntryFor('agent-1'), isNull);
      },
    );
  });
}
