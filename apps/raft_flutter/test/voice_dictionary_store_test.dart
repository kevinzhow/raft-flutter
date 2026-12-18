import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'package:raft_flutter/data/voice_dictionary_store.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/voice_dictionary_settings.dart'
    show VoiceDictationSettingsGate;

class _DeferredAdapter implements HttpClientAdapter {
  _DeferredAdapter(this.respond);
  final Future<Map<String, dynamic>> Function(RequestOptions) respond;
  final calls = <RequestOptions>[];
  final entered = Completer<void>();
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    if (!entered.isCompleted) entered.complete();
    return ResponseBody.fromString(
      jsonEncode(await respond(options)),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _snapshot = {
  'settings': {'enabled': true, 'autoLearnEnabled': true},
  'entries': [],
  'limits': {
    'maxEntries': 7,
    'maxTermCodePoints': 12,
    'hotwordMaxCodePoints': 8,
    'maxInjectedHot': 3,
    'maxInjectedTerms': 5,
  },
};

class _GateClient extends RaftClient {
  _GateClient()
    : super(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
      );
  bool enabled = false;
  @override
  Future<dynamic> post(String path, {dynamic data}) async => {
    'evaluations': [
      {'key': 'voice_dictation_v1', 'enabled': enabled},
    ],
  };
}

void main() {
  test(
    'settings voice gate follows main dictation flag and non-guest role',
    () async {
      final client = _GateClient()..serverId = 'gate-test';
      client.user = RaftRecord({'id': 'gate-user'});
      final w = WorkspaceController(client)
        ..server = RaftRecord({'id': 'gate-test', 'role': 'member'});
      final gate = VoiceDictationSettingsGate(w);
      addTearDown(() async {
        gate.dispose();
        w.dispose();
        await client.dispose();
      });
      await Future<void>.delayed(Duration.zero);
      expect(gate.allowed, false);
      client.enabled = true;
      gate.reevaluate();
      await Future<void>.delayed(Duration.zero);
      expect(gate.allowed, true);
      w.server = RaftRecord({'id': 'gate-test', 'role': 'guest'});
      gate.changed();
      await Future<void>.delayed(Duration.zero);
      expect(gate.allowed, false);
      w.server = null;
      gate.changed();
      expect(gate.allowed, false);
    },
  );
  test('upsert deduplicates NFC collapsed whitespace lowercase keys', () async {
    final adapter = _DeferredAdapter(
      (_) async => {
        'entry': {
          'id': 'new',
          'term': 'Café Project',
          'source': 'manual',
          'createdAt': 'now',
          'updatedAt': 'now',
        },
        'created': true,
      },
    );
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = adapter,
    );
    final store = VoiceDictionaryStore(client);
    addTearDown(client.dispose);
    addTearDown(store.dispose);
    store.entries = [
      VoiceDictionaryEntry.fromJson({
        'id': 'old',
        'term': '  CAFE\u0301   PROJECT ',
        'source': 'manual',
        'createdAt': 'now',
        'updatedAt': 'now',
      }),
    ];
    await store.add('Café Project');
    expect(store.entries.map((e) => e.id), ['new']);
  });
  test('session end retires shared store before stream closure', () async {
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
    );
    addTearDown(client.dispose);
    final store = VoiceDictionaryStore.of(client);
    expect(VoiceDictionaryStore.of(client), same(store));
    await client.logout();
    await store.load();
    await store.add("retired");
    await store.remove("retired");
    await store.clear();
    await store.update(enabled: true);
    final next = VoiceDictionaryStore.of(client);
    addTearDown(next.dispose);
    expect(next, isNot(same(store)));
    expect(() => store.addListener(() {}), throwsFlutterError);
    expect(next.entries, isEmpty);
    expect(next.ready, false);
  });
  test('load is coalesced and old server response cannot land', () async {
    final response = Completer<Map<String, dynamic>>();
    final adapter = _DeferredAdapter((_) => response.future);
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = adapter,
    );
    final store = VoiceDictionaryStore(client);
    addTearDown(client.dispose);
    addTearDown(store.dispose);
    final one = store.load(), two = store.load();
    await adapter.entered.future;
    expect(adapter.calls.length, 1);
    client.serverId = 'next';
    response.complete(_snapshot);
    await Future.wait([one, two]);
    expect(store.ready, false);
    expect(store.limits, isNull);
    expect(store.error, isNull);
  });
  test('writes are serialized through clear', () async {
    final response = Completer<Map<String, dynamic>>();
    final adapter = _DeferredAdapter((r) async {
      if (r.method == 'POST') return response.future;
      return {'deletedCount': 1};
    });
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = adapter,
    );
    final store = VoiceDictionaryStore(client);
    addTearDown(client.dispose);
    addTearDown(store.dispose);
    final add = store.add('Raft'), clear = store.clear();
    await adapter.entered.future;
    expect(adapter.calls.length, 1);
    response.complete({
      'entry': {
        'id': 'e',
        'term': 'Raft',
        'source': 'manual',
        'createdAt': 'now',
        'updatedAt': 'now',
      },
      'created': true,
    });
    await Future.wait([add, clear]);
    expect(adapter.calls.map((r) => r.method), ['POST', 'DELETE']);
    expect(store.entries, isEmpty);
  });
  test('workspace end drops dictionary state immediately', () async {
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
    );
    final store = VoiceDictionaryStore(client);
    addTearDown(client.dispose);
    addTearDown(store.dispose);
    store.error = const VoiceDictionaryRefusal(VoiceDictionaryRefusalKind.full);
    final before = store.resetCount;
    client.serverId = 'another';
    expect(store.resetCount, before + 1);
    expect(store.error, isNull);
    expect(store.loadError, isNull);
    expect(store.entries, isEmpty);
    expect(store.limits, isNull);
  });
  test('containsTerm normalizes NFC, whitespace, and case; loadError & return values stay isolated', () async {
    var failGet = true;
    var failPost = true;
    final adapter = _DeferredAdapter((r) async {
      if (r.method == 'GET') {
        if (failGet) {
          throw DioException(
            requestOptions: r,
            response: Response(requestOptions: r, statusCode: 500, data: {}),
            type: DioExceptionType.badResponse,
          );
        }
        return {
          ..._snapshot,
          'entries': [
            {
              'id': 'e1',
              'term': 'Café   Project',
              'source': 'manual',
              'createdAt': 'now',
              'updatedAt': 'now',
            },
          ],
        };
      }
      if (r.method == 'POST' && failPost) {
        throw DioException(
          requestOptions: r,
          response: Response(
            requestOptions: r,
            statusCode: 429,
            data: {'code': 'dictionary_rate_limited'},
          ),
          type: DioExceptionType.badResponse,
        );
      }
      return {
        'entry': {
          'id': 'e2',
          'term': 'New',
          'source': 'manual',
          'createdAt': 'now',
          'updatedAt': 'now',
        },
        'created': true,
      };
    });
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
      transport: Dio()..httpClientAdapter = adapter,
    );
    final store = VoiceDictionaryStore(client);
    addTearDown(client.dispose);
    addTearDown(store.dispose);

    await store.load(force: true);
    expect(store.loadError, isNotNull);
    expect(store.ready, false);

    failGet = false;
    await store.load(force: true);
    expect(store.loadError, isNull);
    expect(store.ready, true);
    expect(store.containsTerm('  cafe\u0301 project '), true);
    expect(store.containsTerm('unrelated'), false);

    final refusal = await store.add('Other');
    expect(refusal?.kind, VoiceDictionaryRefusalKind.rateLimited);
    expect(store.loadError, isNull);

    failPost = false;
    expect(await store.add('New'), isNull);
  });
}
