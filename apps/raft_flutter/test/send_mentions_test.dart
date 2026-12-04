import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';

class _Transport implements HttpClientAdapter {
  final writes = <Map<String, dynamic>>[];
  final firstWrite = Completer<void>();
  Completer<void>? pending;
  bool fail = true;
  Map<String, dynamic> receipt = const {};
  Completer<void>? pagePending;
  bool requestedPage = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions o,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    dynamic body;
    int status = 200;
    if (o.path == '/auth/login') {
      body = {
        'accessToken': 'fixture',
        'refreshToken': 'fixture',
        'user': {'id': 'alice'},
      };
    } else if (o.path.startsWith('/messages/channel/')) {
      requestedPage = true;
      if (pagePending != null) await pagePending!.future;
      body = {'messages': [], 'threadSummariesByParentMessageId': {}};
    } else if (o.path == '/v2/messages') {
      writes.add(Map<String, dynamic>.from(jsonDecode(jsonEncode(o.data))));
      if (writes.length == 1) firstWrite.complete();
      if (pending != null) await pending!.future;
      status = fail ? 503 : 200;
      body = fail
          ? {'error': 'Offline'}
          : {
              'message': {
                'id': 'receipt',
                'channelId': o.data['channelId'],
                'content': o.data['content'],
                'seq': '5',
              },
              ...receipt,
            };
    } else {
      body = {'channels': []};
    }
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

Future<WorkspaceController> _fixture(_Transport transport) async {
  final c = RaftClient(
    origin: 'https://example.invalid',
    sessionStore: MemorySessionStore(),
    transport: Dio()..httpClientAdapter = transport,
  );
  await c.login('fixture', 'fixture');
  c.selectServer('s1');
  final w = WorkspaceController(c)
    ..server = RaftRecord({'id': 's1', 'role': 'owner'})
    ..channel = RaftChannel({'id': 'c1', 'name': 'general', 'joined': true});
  w.messageDomain.ledger.switchServer('s1');
  return w;
}

const _firstQuote = '> First excerpt\n> msg=1234abcd';
const _secondQuote = '> Second excerpt\n> msg=8765dcba';
const _quotedSendMentions = [
  {'type': 'user', 'id': 'human', 'name': 'shared'},
];

void main() {
  test('structured quote alone keeps the draft and posts nothing', () async {
    final t = _Transport()..fail = false;
    final w = await _fixture(t);
    addTearDown(w.dispose);

    w.saveDraft(_firstQuote);
    final sent = await w.send(_firstQuote);
    expect(t.writes, isEmpty);
    expect(sent, isFalse);
    expect(w.drafts['c1'], _firstQuote);

    const ordinary = '> A handwritten blockquote';
    expect(await w.send(ordinary), isTrue);
    expect(t.writes.single['content'], ordinary);
  });

  test('structured quotes keep their boundary on a rejected attachment send and retry', () async {
    final allowReceipt = Completer<void>();
    final t = _Transport()..pending = allowReceipt;
    final w = await _fixture(t);
    addTearDown(w.dispose);
    const attachments = ['att-1', 'att-2'];
    String fallback(int count) => '[$count 个附件]';

    final sending = w.send(
      _firstQuote,
      attachments: attachments,
      mentions: _quotedSendMentions,
      attachmentsOnlyBody: fallback,
    );
    try {
      await Future.any([t.firstWrite.future, sending])
          .timeout(const Duration(seconds: 5));
      w.saveDraft(_secondQuote);
    } finally {
      allowReceipt.complete();
    }
    expect(await sending, isFalse);
    const merged = '$_firstQuote\n\n$_secondQuote';
    expect(
      (t.writes.single['content'], w.drafts['c1']),
      ('$_firstQuote\n\n[2 个附件]', merged),
    );
    expect(t.writes.single['attachmentIds'], attachments);
    expect(t.writes.single, isNot(contains('mentions')));

    t.fail = false;
    expect(
      await w.send(
        merged,
        attachments: attachments,
        attachmentsOnlyBody: fallback,
      ),
      isTrue,
    );
    expect(t.writes, hasLength(2));
    expect(t.writes.last['content'], '$merged\n\n[2 个附件]');
    expect(t.writes.last['attachmentIds'], attachments);
    expect(t.writes.last['randomId'], isNot(t.writes.first['randomId']));
  });

  test(
    'structured quotes with a reply preserve the existing send fields',
    () async {
      final t = _Transport()..fail = false;
      final w = await _fixture(t);
      addTearDown(w.dispose);
      const body = '$_firstQuote\n\n@shared Follow-up';
      expect(
        await w.send(
          body,
          mentions: _quotedSendMentions,
          asTask: true,
          randomId: 'quote-with-reply',
        ),
        isTrue,
      );
      expect(t.writes.single, containsPair('content', body));
      expect(t.writes.single, containsPair('mentions', _quotedSendMentions));
      expect(t.writes.single, containsPair('asTask', true));
      expect(t.writes.single, containsPair('randomId', 'quote-with-reply'));
      expect(t.writes.single, isNot(contains('quotes')));
    },
  );

  test('send receipt warnings are kept per scope until dismissed', () async {
    final t = _Transport()
      ..fail = false
      ..receipt = {
        'unresolvedMentionHandles': ['ghost', 3, 'nobody'],
        'deliveryWarnings': [
          {'targetType': 'agent', 'targetId': 'a1', 'reason': 'agent_stopped'},
          {'targetType': 'agent', 'targetId': '', 'reason': 'agent_stopped'},
        ],
      };
    final w = await _fixture(t);
    addTearDown(w.dispose);
    expect(w.sendWarningsFor().unresolved, isEmpty);
    expect(await w.send('@ghost @nobody hi'), true);
    expect(w.sendWarningsFor().unresolved, ['ghost', 'nobody']);
    expect(w.sendWarningsFor().agentStopped, true);
    w.dismissSendWarnings();
    expect(w.sendWarningsFor().unresolved, isEmpty);
    expect(w.sendWarningsFor().agentStopped, false);
    // The next receipt replaces (clears) the previous one.
    t.receipt = const {};
    expect(await w.send('plain'), true);
    expect(w.sendWarningsFor().unresolved, isEmpty);
  });
  test(
    'conversion pauses writes without consuming the existing retry identity',
    () async {
      final t = _Transport(), w = await _fixture(t);
      addTearDown(w.dispose);
      expect(await w.send('retained draft'), false);
      final identity = t.writes.single['randomId'];
      w.channel = RaftChannel({
        ...w.channel!.json,
        'conversionJob': {'id': 'job', 'status': 'running', 'phase': 'prepare'},
      });
      expect(w.conversationPaused, true);
      expect(await w.send('retained draft'), false);
      expect(t.writes, hasLength(1));
      expect(w.error, 'Channel conversion in progress');
      w.channel = RaftChannel({
        ...w.channel!.json,
        'conversionJob': {
          'id': 'job',
          'status': 'failed',
          'phase': 'prepare',
          'progress': {'rollbackState': 'restored'},
        },
      });
      t.fail = false;
      expect(w.conversationPaused, false);
      expect(await w.send('retained draft'), true);
      expect(t.writes.last['randomId'], identity);
      expect(w.error, isNull);
    },
  );
  test(
    'conversion projection controls whether a send reaches transport',
    () async {
      final t = _Transport()..fail = false;
      final w = await _fixture(t);
      addTearDown(w.dispose);
      final channel = w.channel!.json;
      const online = {
        'id': 'job',
        'status': 'running',
        'phase': 'online_move',
        'blocksSending': false,
      };
      const restored = {
        'id': 'job',
        'status': 'failed',
        'phase': 'prepare',
        'progress': {'rollbackState': 'restored'},
      };
      Map<String, Object?> pending(
        String kind,
        String jobId, {
        Map<String, Object?> job = online,
      }) => {
        'conversionState': {
          'status': 'pending',
          'command': {
            'id': 'command',
            'kind': kind,
            'status': 'pending',
            'jobId': jobId,
          },
          'job': job,
        },
      };

      for (final (label, conversion, allowed) in [
        (
          'online move',
          {
            'conversionState': {
              'status': 'running',
              'command': null,
              'job': online,
            },
          },
          true,
        ),
        ('matching cancel', pending('cancel', 'job'), true),
        (
          'matching retry after online switch',
          pending(
            'retry',
            'job',
            job: {...online, 'status': 'failed', 'phase': 'residual_cleanup'},
          ),
          true,
        ),
        ('cancel for another job', pending('cancel', 'other-job'), false),
        ('pending start', pending('start', 'job'), false),
        (
          'retry after a compensated failure',
          pending('retry', 'job', job: {...restored, 'blocksSending': false}),
          false,
        ),
        (
          'explicit fence on failed online move',
          {
            'conversionJob': {
              ...online,
              'status': 'failed',
              'blocksSending': true,
            },
          },
          false,
        ),
        ('legacy restored failure', {'conversionJob': restored}, true),
      ]) {
        w.channel = RaftChannel({...channel, ...conversion});
        final before = t.writes.length;
        expect(await w.send(label), allowed, reason: label);
        expect(w.conversationPaused, !allowed, reason: label);
        expect(t.writes.length - before, allowed ? 1 : 0, reason: label);
        if (allowed) expect(t.writes.last['content'], label);
      }
    },
  );
  test(
    'conversion arriving during history refresh cancels a pending send',
    () async {
      final t = _Transport()..pagePending = Completer<void>();
      final w = await _fixture(t);
      addTearDown(w.dispose);
      w.messageDomain.state.hasNewer = true;
      final sending = w.send('retained draft');
      while (!t.requestedPage) {
        await Future<void>.delayed(Duration.zero);
      }
      w.channel = RaftChannel({
        ...w.channel!.json,
        'conversionCommand': {
          'id': 'command',
          'status': 'pending',
          'kind': 'start',
        },
      });
      t.pagePending!.complete();
      expect(await sending, false);
      expect(t.writes, isEmpty);
    },
  );
  test('failed mention send retries same identity and changes request for a different identity', () async {
    final t = _Transport(), w = await _fixture(t);
    addTearDown(w.dispose);
    final human = [
      {'type': 'user', 'id': 'human', 'name': 'shared'},
    ];
    expect(await w.send('@shared 中文', mentions: human), false);
    expect(await w.send('@shared 中文', mentions: human), false);
    expect(t.writes[1]['randomId'], t.writes[0]['randomId']);
    expect(t.writes[0]['mentions'], human);
    expect(
      await w.send(
        '@shared 中文',
        mentions: [
          {'type': 'agent', 'id': 'agent', 'name': 'shared'},
        ],
      ),
      false,
    );
    expect(t.writes[2]['randomId'], isNot(t.writes[1]['randomId']));
  });
  test(
    'caller mutation cannot change an in-flight structured mention payload',
    () async {
      final t = _Transport()..pending = Completer<void>(),
          w = await _fixture(t);
      addTearDown(w.dispose);
      final mentions = <Map<String, dynamic>>[
        {'type': 'user', 'id': 'human', 'name': 'shared'},
      ];
      final sending = w.send('@shared', mentions: mentions);
      mentions.single['id'] = 'changed';
      mentions.add({'type': 'agent', 'id': 'other', 'name': 'other'});
      while (t.writes.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      expect(t.writes.single['mentions'], [
        {'type': 'user', 'id': 'human', 'name': 'shared'},
      ]);
      t.pending!.complete();
      expect(await sending, false);
    },
  );
  test('an accepted late send cannot rehydrate a revoked channel', () async {
    final t = _Transport()
          ..pending = Completer<void>()
          ..fail = false,
        w = await _fixture(t);
    addTearDown(w.dispose);
    final sending = w.send('private source');
    while (t.writes.isEmpty) {
      await Future<void>.delayed(Duration.zero);
    }
    w.channel = null;
    w.messageWindows.channelGeneration++;
    w.messageDomain.ledger.revokeChannel('c1');
    w.messageDomain.visibleIds.remove('c1');
    t.pending!.complete();
    expect(await sending, true);
    expect(w.messageDomain.ledger.messages('c1'), isEmpty);
    expect(w.messageDomain.visibleIds.containsKey('c1'), false);
  });
  test('navigation during latest-history refresh cannot send an old draft to the new channel', () async {
    final t = _Transport()..pagePending = Completer<void>();
    final w = await _fixture(t);
    addTearDown(w.dispose);
    w.messageDomain.state.hasNewer = true;
    final refreshed = <int>[];
    final sending = w.send(
      'old private draft',
      onWindowRefreshed: refreshed.add,
    );
    while (!t.requestedPage) {
      await Future<void>.delayed(Duration.zero);
    }
    w.channel = RaftChannel({'id': 'c2', 'name': 'other', 'joined': true});
    w.messageWindows.channelGeneration++;
    t.pagePending!.complete();
    expect(await sending, false);
    expect(t.writes, isEmpty);
    expect(refreshed, isEmpty);
    expect(w.error, isNull);
  });
  test(
    'late failed send cannot place an old conversation error in a new channel',
    () async {
      final t = _Transport()..pending = Completer<void>();
      final w = await _fixture(t);
      addTearDown(w.dispose);
      final sending = w.send('old draft');
      while (t.writes.isEmpty) {
        await Future<void>.delayed(Duration.zero);
      }
      w.channel = RaftChannel({'id': 'c2', 'name': 'other', 'joined': true});
      w.messageWindows.channelGeneration++;
      t.pending!.complete();
      expect(await sending, false);
      expect(w.error, isNull);
    },
  );
  test('only the controller intentional current-channel refresh publishes its accepted window', () async {
    final t = _Transport()..fail = false;
    final w = await _fixture(t);
    addTearDown(w.dispose);
    w.messageDomain.state.hasNewer = true;
    final refreshed = <int>[];
    expect(
      await w.send('current draft', onWindowRefreshed: refreshed.add),
      true,
    );
    expect(refreshed, [w.messageDomain.channelGeneration]);
    expect(t.writes.single['channelId'], 'c1');
  });
  test('plain sends omit mentions and preserve retry identity', () async {
    final t = _Transport(), w = await _fixture(t);
    addTearDown(w.dispose);
    await w.send('plain');
    await w.send('plain', mentions: []);
    expect(t.writes.every((r) => !r.containsKey('mentions')), true);
    expect(t.writes[1]['randomId'], t.writes[0]['randomId']);
  });
}
