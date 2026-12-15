// Failed-turn notices per conversation (Web v1.63 components/message/
// conversationFailedTurnState.ts): reads, live pushes, the race between them,
// quota expiry, and Retry.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/failed_turn_store.dart';

FailedTurnNotice _notice({
  String turnId = 'turn-1',
  String agentId = 'agent-1',
  String channelId = 'chan-1',
  String? parentMessageId,
  String failureClass = 'ProviderServerError',
  String createdAt = '2026-12-15T10:00:00.000Z',
  String? resetsAt,
  bool canManage = false,
}) => FailedTurnNotice.read({
  'turnId': turnId,
  'agentId': agentId,
  'serverId': 'srv-1',
  'channelId': channelId,
  'parentMessageId': parentMessageId,
  'failureClass': failureClass,
  'resetsAt': resetsAt,
  'partialOutput': false,
  'canRetry': true,
  'canManage': canManage,
  'createdAt': createdAt,
})!;

Map<String, Object?> _wire(FailedTurnNotice n) => {
  'turnId': n.turnId,
  'agentId': n.agentId,
  'serverId': n.serverId,
  'channelId': n.channelId,
  'parentMessageId': n.parentMessageId,
  'failureClass': n.failureClass.wire,
  'resetsAt': n.resetsAt?.toIso8601String(),
  'partialOutput': n.partialOutput,
  'canRetry': n.canRetry,
  'canManage': n.canManage,
  'createdAt': n.createdAt.toIso8601String(),
};

const _chan = (channelId: 'chan-1', parentMessageId: null);

class _Server {
  final events = StreamController<RaftEvent>.broadcast(sync: true);
  final reads = <FailedTurnConversation>[];
  List<FailedTurnNotice> answer = const [];
  Completer<List<FailedTurnNotice>>? hold;

  /// With [queueReads], every read waits for its own completer here.
  bool queueReads = false;
  final pending = <Completer<List<FailedTurnNotice>>>[];
  final workspaceEnds = <void Function()>[];
  bool readFails = false;
  final retries = <String>[];
  Object? retryError;
  Completer<void>? retryHold;
  final details = <String>[];
  DateTime now = DateTime.utc(2026, 12, 15, 11);

  late final store = FailedTurnStore(
    events: events.stream,
    now: () => now,
    readNotices: (c) async {
      reads.add(c);
      if (readFails) throw const RaftApiException('no', status: 404);
      final held = hold;
      if (held != null) return held.future;
      if (queueReads) {
        final read = Completer<List<FailedTurnNotice>>();
        pending.add(read);
        return read.future;
      }
      return answer;
    },
    whenWorkspaceEnds: (callback) {
      workspaceEnds.add(callback);
      return () => workspaceEnds.remove(callback);
    },
    readDetail: (agentId, turnId) async {
      details.add(turnId);
      return 'diagnostic for $turnId';
    },
    sendRetry: (n) async {
      retries.add(n.turnId);
      await retryHold?.future;
      if (retryError case final error?) throw error;
    },
  );

  void push(String name, Object payload) =>
      events.add(RaftEvent(name, payload));
}

List<String> _turns(
  FailedTurnStore store, [
  FailedTurnConversation c = _chan,
]) => [for (final held in store.notices(c)) held.notice.turnId];

void main() {
  test('watching reads the conversation; notices come oldest first, one '
      'per agent', () async {
    final s = _Server()
      ..answer = [
        _notice(
          turnId: 'b',
          agentId: 'agent-2',
          createdAt: '2026-12-15T10:05:00Z',
        ),
        _notice(turnId: 'a', createdAt: '2026-12-15T10:00:00Z'),
        _notice(turnId: 'old', createdAt: '2026-12-15T09:00:00Z'),
      ];
    final stop = s.store.watch(_chan);
    await pumpEventQueue();
    expect(s.reads, [_chan]);
    expect(_turns(s.store), ['a', 'b']);
    stop();
    expect(_turns(s.store), isEmpty, reason: 'unwatched: forgotten');
  });

  test('a thread is its own conversation', () async {
    final s = _Server();
    const thread = (channelId: 'chan-1', parentMessageId: 'root-1');
    s.store.watch(thread);
    await pumpEventQueue();
    s.push(agentTurnFailedEvent, _wire(_notice(parentMessageId: 'root-1')));
    s.push(agentTurnFailedEvent, _wire(_notice(turnId: 'chan')));
    expect(_turns(s.store, thread), ['turn-1']);
    expect(_turns(s.store), isEmpty, reason: 'the channel is not watched');
  });

  test('a push during a read wins over that read, for its agent', () async {
    final s = _Server()..hold = Completer();
    s.store.watch(_chan);
    s.now = s.now.add(const Duration(seconds: 1));
    s.push(agentTurnFailedEvent, _wire(_notice(turnId: 'pushed')));
    s.hold!.complete([
      _notice(turnId: 'read', createdAt: '2026-12-15T10:30:00Z'),
      _notice(turnId: 'other', agentId: 'agent-2'),
    ]);
    await pumpEventQueue();
    expect(_turns(s.store), ['pushed', 'other']);
  });

  test('a clear for the held turn removes it; for another turn it does '
      'nothing', () async {
    final s = _Server()..answer = [_notice()];
    s.store.watch(_chan);
    await pumpEventQueue();
    Map<String, Object?> cleared(String turnId) => {
      'agentId': 'agent-1',
      'turnId': turnId,
      'channelId': 'chan-1',
      'parentMessageId': null,
      'reason': 'agent_replied',
    };
    s.push(agentTurnFailedClearedEvent, cleared('turn-9'));
    expect(_turns(s.store), ['turn-1']);
    s.push(agentTurnFailedClearedEvent, cleared('turn-1'));
    expect(_turns(s.store), isEmpty);
  });

  test(
    'an older notice of the same agent does not replace a newer one',
    () async {
      final s = _Server();
      s.store.watch(_chan);
      await pumpEventQueue();
      s.push(
        agentTurnFailedEvent,
        _wire(_notice(turnId: 'new', createdAt: '2026-12-15T10:10:00Z')),
      );
      s.push(
        agentTurnFailedEvent,
        _wire(_notice(turnId: 'old', createdAt: '2026-12-15T10:00:00Z')),
      );
      expect(_turns(s.store), ['new']);
    },
  );

  test('a reconnect reads every watched conversation again', () async {
    final s = _Server();
    s.store.watch(_chan);
    await pumpEventQueue();
    s.push('connected', const {});
    await pumpEventQueue();
    expect(s.reads, [_chan, _chan]);
  });

  test('a failed read holds nothing', () async {
    final s = _Server()..answer = [_notice()];
    s.store.watch(_chan);
    await pumpEventQueue();
    s.readFails = true;
    await s.store.refresh(_chan);
    expect(_turns(s.store), isEmpty);
  });

  test('a manager\'s notice brings its diagnostic text, read once', () async {
    final s = _Server()..answer = [_notice(canManage: true)];
    s.store.watch(_chan);
    await pumpEventQueue();
    await s.store.refresh(_chan);
    await pumpEventQueue();
    expect(s.details, ['turn-1']);
    expect(s.store.detail('turn-1'), 'diagnostic for turn-1');
  });

  test('a quota notice goes at its reset and the conversation is read '
      'again; with auto-resume an eligible one stays', () {
    fakeAsync((async) {
      final s = _Server();
      final start = DateTime.utc(2026, 12, 15, 11);
      s.now = start;
      s.answer = [
        _notice(
          failureClass: 'quota_exhausted',
          createdAt: '2026-12-15T10:00:00Z',
          resetsAt: '2026-12-15T11:00:30Z',
        ),
      ];
      s.store.watch(_chan);
      async.flushMicrotasks();
      expect(_turns(s.store), ['turn-1']);
      s.answer = const [];
      s.now = start.add(const Duration(seconds: 31));
      async.elapse(const Duration(seconds: 31));
      expect(_turns(s.store), isEmpty);
      expect(s.reads.length, 2);

      final r = _Server()..store.autoResume = true;
      r.now = start;
      r.answer = [
        _notice(
          failureClass: 'quota_exhausted',
          createdAt: '2026-12-15T10:00:00Z',
          resetsAt: '2026-12-15T11:00:30Z',
        ),
      ];
      r.store.watch(_chan);
      async.flushMicrotasks();
      r.now = start.add(const Duration(minutes: 2));
      async.elapse(const Duration(minutes: 2));
      expect(_turns(r.store), ['turn-1']);
    });
  });

  group('Retry', () {
    test(
      'taken: the notice goes; a second press meanwhile does nothing',
      () async {
        final s = _Server()
          ..answer = [_notice()]
          ..retryHold = Completer();
        s.store.watch(_chan);
        await pumpEventQueue();
        final first = s.store.retry(s.store.notices(_chan).single.notice);
        expect(s.store.isRetrying('turn-1'), isTrue);
        expect(await s.store.retry(_notice()), isNull);
        s.retryHold!.complete();
        expect(await first, isNull);
        expect(s.retries, ['turn-1']);
        expect(_turns(s.store), isEmpty);
        expect(s.store.isRetrying('turn-1'), isFalse);
      },
    );

    test(
      'too many presses: the refusal comes back and the notice stays',
      () async {
        final s = _Server()
          ..answer = [_notice()]
          ..retryError = const FailedTurnRetryException(
            FailedTurnRetryRefusal.rateLimited,
            status: 429,
          );
        s.store.watch(_chan);
        await pumpEventQueue();
        expect(
          await s.store.retry(_notice()),
          FailedTurnRetryRefusal.rateLimited,
        );
        expect(_turns(s.store), ['turn-1']);
      },
    );

    test('blocker or rights changed: the conversation is read again', () async {
      final s = _Server()
        ..answer = [_notice()]
        ..retryError = const FailedTurnRetryException(
          FailedTurnRetryRefusal.changed,
          status: 409,
        );
      s.store.watch(_chan);
      await pumpEventQueue();
      expect(await s.store.retry(_notice()), FailedTurnRetryRefusal.changed);
      await pumpEventQueue();
      expect(s.reads.length, 2);
    });
  });

  group('Martin R1 on #972', () {
    test('with auto-resume, a reset reads the conversation again (Retry may '
        'now be offered)', () {
      fakeAsync((async) {
        final s = _Server()..store.autoResume = true;
        final start = DateTime.utc(2026, 12, 15, 11);
        s.now = start;
        s.answer = [
          _notice(
            failureClass: 'quota_exhausted',
            createdAt: '2026-12-15T10:00:00Z',
            resetsAt: '2026-12-15T11:00:30Z',
          ),
        ];
        s.store.watch(_chan);
        async.flushMicrotasks();
        s.now = start.add(const Duration(seconds: 31));
        async.elapse(const Duration(seconds: 31));
        expect(s.reads.length, 2);
        expect(_turns(s.store), ['turn-1']);
      });
    });

    test('auto-resume turning on reads what is watched again', () async {
      final s = _Server();
      s.store.watch(_chan);
      await pumpEventQueue();
      s.store.autoResume = true;
      await pumpEventQueue();
      expect(s.reads.length, 2);
    });

    test('an older read answering after a newer one is dropped', () async {
      final s = _Server()..queueReads = true;
      s.store.watch(_chan);
      unawaited(s.store.refresh(_chan));
      expect(s.pending.length, 2);
      s.pending[1].complete(const []);
      await pumpEventQueue();
      s.pending[0].complete([_notice(turnId: 'stale')]);
      await pumpEventQueue();
      expect(_turns(s.store), isEmpty);
    });

    test('a read from before an unwatch does not come back after a new '
        'watch', () async {
      final s = _Server()..queueReads = true;
      final stop = s.store.watch(_chan);
      stop();
      s.store.watch(_chan);
      s.pending[1].complete(const []);
      await pumpEventQueue();
      s.pending[0].complete([_notice(turnId: 'stale')]);
      await pumpEventQueue();
      expect(_turns(s.store), isEmpty);
    });

    test(
      'dispose lets go of the workspace hook and drops reads under way',
      () async {
        final s = _Server()..answer = [_notice(canManage: true)];
        s.store.watch(_chan);
        await pumpEventQueue();
        s.queueReads = true;
        unawaited(s.store.refresh(_chan));
        s.store.dispose();
        expect(s.workspaceEnds, isEmpty);
        s.pending.single.complete([_notice(turnId: 'late', canManage: true)]);
        await pumpEventQueue();
        expect(_turns(s.store), isEmpty);
        expect(s.details, [
          'turn-1',
        ], reason: 'no detail read for the late one');
      },
    );

    test('the workspace ending forgets every notice and detail; reads under '
        'way are dropped', () async {
      final s = _Server()..answer = [_notice(canManage: true)];
      s.store.watch(_chan);
      await pumpEventQueue();
      await pumpEventQueue();
      expect(s.store.detail('turn-1'), isNotNull);
      s.queueReads = true;
      unawaited(s.store.refresh(_chan));
      // As RaftClient runs them: once, then forgotten.
      final ends = List.of(s.workspaceEnds);
      s.workspaceEnds.clear();
      for (final end in ends) {
        end();
      }
      expect(_turns(s.store), isEmpty);
      expect(s.store.detail('turn-1'), isNull);
      s.pending.single.complete([_notice(turnId: 'old-server')]);
      await pumpEventQueue();
      expect(_turns(s.store), isEmpty);
      expect(s.workspaceEnds, hasLength(1), reason: 'listening again');
    });
  });
}
