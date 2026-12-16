import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

/// Answers each request from a script and records what was asked.
class _Adapter implements HttpClientAdapter {
  _Adapter(this.respond);
  final (int, Map<String, dynamic>) Function(RequestOptions) respond;
  final calls = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    final (status, body) = respond(options);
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

void main() {
  test(
    'dictionary reads server limits and sends all five exact requests',
    () async {
      final adapter = _Adapter(
        (r) => (
          200,
          switch (r.method) {
            'GET' => {
              'settings': {'enabled': true, 'autoLearnEnabled': false},
              'entries': [],
              'limits': {
                'maxEntries': 7,
                'maxTermCodePoints': 12,
                'hotwordMaxCodePoints': 8,
                'maxInjectedHot': 3,
                'maxInjectedTerms': 5,
              },
            },
            'POST' => {
              'entry': {
                'id': 'e',
                'term': 'Raft',
                'source': 'manual',
                'createdAt': 'now',
                'updatedAt': 'now',
              },
              'created': true,
            },
            'PATCH' => {
              'settings': {'enabled': false, 'autoLearnEnabled': true},
            },
            _ => {'deletedCount': 3},
          },
        ),
      );
      final client = RaftClient(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = adapter,
      );
      addTearDown(client.dispose);
      expect((await client.fetchVoiceDictionary()).limits.maxEntries, 7);
      expect((await client.addVoiceDictionaryTerm('Raft')).created, true);
      await client.deleteVoiceDictionaryTerm('a/b');
      expect(await client.clearVoiceDictionary(), 3);
      expect(
        (await client.patchVoiceDictionarySettings(enabled: false)).enabled,
        false,
      );
      expect(adapter.calls.map((r) => r.method), [
        'GET',
        'POST',
        'DELETE',
        'DELETE',
        'PATCH',
      ]);
      expect(adapter.calls[2].path, '/voice/dictation/dictionary/a%2Fb');
      expect(adapter.calls.last.data, {'enabled': false});
    },
  );
  for (final code in [
    'invalid_term',
    'auto_learn_disabled',
    'dictionary_full',
    'voice_dictation_dictionary_disabled',
    'dictionary_entry_not_found',
    'dictionary_rate_limited',
  ]) {
    test('mock transport refusal $code', () async {
      final adapter = _Adapter(
        (_) => (
          400,
          {
            'error': 'refused',
            'code': code,
            'details': {'reason': 'empty', 'maxEntries': 9},
          },
        ),
      );
      final client = RaftClient(
        origin: 'https://example.invalid',
        sessionStore: MemorySessionStore(),
        transport: Dio()..httpClientAdapter = adapter,
      );
      addTearDown(client.dispose);
      await expectLater(
        client.addVoiceDictionaryTerm('x'),
        throwsA(
          isA<VoiceDictionaryRefusal>().having(
            (e) => e.kind,
            'typed refusal',
            isNot(VoiceDictionaryRefusalKind.unknown),
          ),
        ),
      );
    });
  }
  for (final reason in [
    'empty',
    'too_long',
    'control_chars',
    'forbidden_chars',
    'too_many_words',
    'not_useful',
  ]) {
    test('typed invalid term: $reason', () {
      final refusal = VoiceDictionaryRefusal.fromError(
        RaftApiException.response(
          'bad',
          status: 400,
          body: {
            'error': 'bad',
            'code': 'invalid_term',
            'details': {'reason': reason},
          },
        ),
      );
      expect(refusal.kind, VoiceDictionaryRefusalKind.invalidTerm);
      expect(refusal.reason?.wire, reason);
    });
  }
  test('full and rate limited refusals', () {
    expect(
      VoiceDictionaryRefusal.fromError(
        RaftApiException.response(
          'full',
          status: 409,
          body: {
            'code': 'dictionary_full',
            'details': {'maxEntries': 9},
          },
        ),
      ).maxEntries,
      9,
    );
    expect(
      VoiceDictionaryRefusal.fromError(
        const RaftApiException('rate', status: 429),
      ).kind,
      VoiceDictionaryRefusalKind.rateLimited,
    );
  });
}
