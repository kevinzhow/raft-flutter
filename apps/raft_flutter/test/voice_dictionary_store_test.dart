import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';

import 'package:raft_flutter/data/voice_dictionary_store.dart';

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
void main() {
  test('session end retires shared store before stream closure', () async {
    final client = RaftClient(
      origin: 'https://example.invalid',
      sessionStore: MemorySessionStore(),
    );
    addTearDown(client.dispose);
    final store = VoiceDictionaryStore.of(client);
    expect(VoiceDictionaryStore.of(client), same(store));
    await client.logout();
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
    client.serverId = 'another';
    expect(store.error, isNull);
    expect(store.entries, isEmpty);
    expect(store.limits, isNull);
  });
}
