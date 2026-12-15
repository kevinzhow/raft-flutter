// An agent's turn that failed, and Retry (server 1.63 routes/channels.ts:5028,
// routes/agents.ts:6177-6270; shared/src/failedTurnNotice.ts; Web
// components/message/conversationFailedTurnState.ts): what each call sends,
// how notices are read, and how Retry's refusals come back.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:raft_client/raft_client.dart';
import 'package:test/test.dart';

class _Adapter implements HttpClientAdapter {
  final calls = <RequestOptions>[];
  final answers = <String, (int, Object?, Map<String, String>)>{};
  bool offline = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    calls.add(options);
    if (offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'offline',
      );
    }
    final (status, body, headers) =
        answers['${options.method} ${options.path}'] ??
        (200, {'ok': true}, const <String, String>{});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        for (final entry in headers.entries) entry.key: [entry.value],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<(RaftClient, _Adapter, List<Duration>)> _client() async {
  final store = MemorySessionStore();
  await store.write(
    'https://example.invalid',
    Session(accessToken: 'a', refreshToken: 'r', cachedUser: {'id': 'me'}),
  );
  final adapter = _Adapter();
  adapter.answers['GET /auth/me'] = (200, {'id': 'me'}, const {});
  final slept = <Duration>[];
  final client = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: store,
    transport: Dio()..httpClientAdapter = adapter,
    sleep: (d) async => slept.add(d),
  );
  addTearDown(client.dispose);
  await client.restore(cachedFirst: true);
  await client.sessionValidated;
  client.serverId = 'srv-current';
  adapter.calls.clear();
  return (client, adapter, slept);
}

Map<String, Object?> _notice({
  String failureClass = 'ProviderServerError',
  String? parentMessageId,
  String? resetsAt,
  String createdAt = '2026-12-15T10:00:00.000Z',
  Object? authKind,
}) => {
  'turnId': 'turn-1',
  'agentId': 'agent-1',
  'serverId': 'srv-agent',
  'channelId': 'chan-1',
  'parentMessageId': parentMessageId,
  'failureClass': failureClass,
  'resetsAt': resetsAt,
  'partialOutput': false,
  'canRetry': true,
  'canManage': false,
  'managerDisplayName': 'Kevin',
  'providerName': 'Claude',
  'runtimeName': 'Claude Code',
  'authKind': ?authKind,
  'createdAt': createdAt,
};

void main() {
  group('reading', () {
    test('a notice reads every field Web keeps', () {
      final n = FailedTurnNotice.read(
        _notice(failureClass: 'AuthError', authKind: 'machine_sign_in'),
      )!;
      expect(n.turnId, 'turn-1');
      expect(n.serverId, 'srv-agent');
      expect(n.parentMessageId, isNull);
      expect(n.failureClass, FailedTurnClass.auth);
      expect(n.canRetry, isTrue);
      expect(n.managerDisplayName, 'Kevin');
      expect(n.authKind, FailedTurnAuthKind.machineSignIn);
      expect(n.createdAt, DateTime.utc(2026, 12, 15, 10));
    });

    test('a guest sees an account problem as manager_action_required', () {
      expect(
        FailedTurnNotice.read(_notice(failureClass: 'manager_action_required'))!
            .failureClass,
        FailedTurnClass.managerActionRequired,
      );
    });

    test('what Web drops is dropped', () {
      expect(FailedTurnNotice.read(_notice(failureClass: 'Nope')), isNull);
      expect(FailedTurnNotice.read({..._notice(), 'canRetry': 'yes'}), isNull);
      expect(FailedTurnNotice.read({..._notice(), 'createdAt': 3}), isNull);
      expect(FailedTurnNotice.read('x'), isNull);
    });

    test('a cleared event reads; without a reason it is dropped', () {
      final c = FailedTurnCleared.read({
        'agentId': 'agent-1',
        'turnId': 'turn-1',
        'channelId': 'chan-1',
        'parentMessageId': 'root-1',
        'reason': 'agent_replied',
      })!;
      expect(c.parentMessageId, 'root-1');
      expect(c.reason, 'agent_replied');
      expect(
        FailedTurnCleared.read({
          'agentId': 'agent-1',
          'turnId': 'turn-1',
          'channelId': 'chan-1',
        }),
        isNull,
      );
    });

    test('a quota notice expires at its reset; auto-resume when the reset '
        'falls well inside its day', () {
      final n = FailedTurnNotice.read(
        _notice(
          failureClass: 'quota_exhausted',
          resetsAt: '2026-12-15T12:00:00.000Z',
        ),
      )!;
      expect(n.quotaResetElapsed(DateTime.utc(2026, 12, 15, 11, 59)), isFalse);
      expect(n.quotaResetElapsed(DateTime.utc(2026, 12, 15, 12)), isTrue);
      expect(n.quotaAutoResumeEligible, isTrue);
      final weekly = FailedTurnNotice.read(
        _notice(
          failureClass: 'quota_exhausted',
          resetsAt: '2026-12-16T09:59:30.000Z',
        ),
      )!;
      expect(weekly.quotaAutoResumeEligible, isFalse, reason: 'inside 1 min');
      expect(
        FailedTurnNotice.read(_notice())!.quotaResetElapsed(DateTime.utc(2027)),
        isFalse,
      );
    });
  });

  group('calls', () {
    test('a conversation\'s notices, and a thread\'s', () async {
      final (client, adapter, _) = await _client();
      adapter.answers['GET /channels/chan-1/failed-turns'] = (
        200,
        {
          'failedTurns': [
            _notice(),
            {'junk': true},
          ],
        },
        const {},
      );
      final notices = await client.failedTurns('chan-1');
      expect(notices.single.turnId, 'turn-1');
      await client.failedTurns('chan-1', parentMessageId: 'root-1');
      expect(adapter.calls.last.queryParameters, {'parentMessageId': 'root-1'});
    });

    test('detail: the trimmed text, or null', () async {
      final (client, adapter, _) = await _client();
      const path = 'GET /agents/agent-1/failed-turns/turn-1/detail';
      adapter.answers[path] = (200, {'rawDetail': '  boom  '}, const {});
      expect(await client.failedTurnDetail('agent-1', 'turn-1'), 'boom');
      adapter.answers[path] = (200, {'rawDetail': '   '}, const {});
      expect(await client.failedTurnDetail('agent-1', 'turn-1'), isNull);
    });

    test('retry goes from its conversation on the current workspace (a '
        'joint channel\'s notice names the agent\'s server)', () async {
      final (client, adapter, slept) = await _client();
      const path = 'POST /agents/agent-1/failed-turns/turn-1/retry';
      adapter.answers[path] = (
        200,
        {'status': 'retrying', 'turnId': 'turn-1'},
        const {},
      );
      await client.retryFailedTurn(
        FailedTurnNotice.read(_notice(parentMessageId: 'root-1'))!,
      );
      final call = adapter.calls.last;
      expect(call.headers['X-Server-Id'], 'srv-current');
      expect(call.data, {'channelId': 'chan-1', 'parentMessageId': 'root-1'});
      expect(slept, isEmpty);
    });

    for (final (status, body, refusal) in [
      (
        503,
        {'code': 'computer_offline', 'error': 'x'},
        FailedTurnRetryRefusal.computerOffline,
      ),
      (
        429,
        {'code': 'retry_rate_limited', 'error': 'x'},
        FailedTurnRetryRefusal.rateLimited,
      ),
      (
        409,
        {'code': 'blocker_not_cleared', 'error': 'x'},
        FailedTurnRetryRefusal.changed,
      ),
      (
        403,
        {'code': 'retry_needs_manager', 'error': 'x'},
        FailedTurnRetryRefusal.changed,
      ),
      (
        404,
        {'code': 'feature_disabled', 'error': 'x'},
        FailedTurnRetryRefusal.failed,
      ),
      (500, {'error': 'x'}, FailedTurnRetryRefusal.failed),
    ]) {
      test('retry answered $status is ${refusal.name}, at once', () async {
        final (client, adapter, slept) = await _client();
        adapter.answers['POST /agents/agent-1/failed-turns/turn-1/retry'] = (
          status,
          body,
          const {'Retry-After': '120'},
        );
        await expectLater(
          client.retryFailedTurn(FailedTurnNotice.read(_notice())!),
          throwsA(
            isA<FailedTurnRetryException>()
                .having((e) => e.refusal, 'refusal', refusal)
                .having((e) => e.status, 'status', status),
          ),
        );
        expect(slept, isEmpty, reason: 'a 429 is not waited out');
      });
    }
  });
}
