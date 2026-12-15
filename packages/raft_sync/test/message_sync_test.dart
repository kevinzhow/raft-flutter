import 'package:raft_sync/raft_sync.dart';
import 'package:test/test.dart';

Map<String, dynamic> row(String id, dynamic seq, {String channel = 'c1'}) => {
  'id': id,
  'channelId': channel,
  'seq': seq,
  'content': 'loaded text',
  'senderName': 'Alice',
  'commentRef': {'id': 'comment'},
};
void main() {
  test('mounted sparse message core accepts jumps and drops duplicate or regressed channel facts', () {
    final sync = MessageSync();
    expect(sync.consumeNew(row('a', 2))?['id'], 'a');
    expect(sync.consumeNew(row('b', 99))?['id'], 'b');
    expect(sync.consumeNew(row('b', 99)), isNull);
    expect(sync.consumeNew(row('late', 10)), isNull);
    expect(sync.consumeNew(row('other', 1, channel: 'c2'))?['id'], 'other');
    expect(sync.core.pendingRequests(), isEmpty);
  });
  test('missing sequences use legacy ingress and large uint64 strings remain exact', () {
    final sync = MessageSync();
    expect(sync.consumeNew(row('legacy', null))?['id'], 'legacy');
    expect(sync.consumeNew(row('a', '9007199254740993'))?['id'], 'a');
    expect(sync.consumeNew(row('b', '9007199254740992')), isNull);
    expect(
      sync.core.scopeSyncState('messages', 'c1')?['appliedSeq'],
      '9007199254740993',
    );
  });
  test('revocation discards private folded projections and does not affect another channel', () {
    final sync = MessageSync();
    sync.consumeNew(row('secret', 10));
    sync.consumeNew(row('public', 30, channel: 'c2'));
    sync.revokeChannel('c1');
    expect(sync.core.state('messages', 'c1'), isNull);
    expect(sync.core.state('messages', 'c2'), isNotNull);
    sync.reset();
    expect(sync.core.state('messages', 'c2'), isNull);
  });
  test('socket task updates merge loaded fields and preserve shared-null comment references', () {
    final ledger = MessageLedger()..switchServer('s1');
    final generation = ledger.generation;
    ledger.ingest([row('a', 2)], expectedGeneration: generation);
    expect(
      ledger.ingestUpdate({
        'id': 'a',
        'channelId': 'c1',
        'taskStatus': 'done',
        'commentRef': null,
      }, expectedGeneration: generation),
      true,
    );
    final actual = ledger.messages('c1').single;
    expect(actual['content'], 'loaded text');
    expect(actual['senderName'], 'Alice');
    expect(actual['seq'], 2);
    expect(actual['commentRef'], {'id': 'comment'});
    expect(actual['taskStatus'], 'done');
    expect(
      ledger.ingestUpdate({
        'id': 'unknown',
        'channelId': 'c1',
        'taskStatus': 'done',
      }, expectedGeneration: generation),
      false,
    );
    expect(ledger.messages('c1'), hasLength(1));
    ledger.switchServer('s2');
    expect(
      ledger.ingestUpdate({
        'id': 'a',
        'channelId': 'c1',
      }, expectedGeneration: generation),
      false,
    );
  });
  test('a live edit replaces the words and stamps editedAt in place', () {
    final ledger = MessageLedger()..switchServer('s1');
    final generation = ledger.generation;
    ledger.ingest([row('a', 2)], expectedGeneration: generation);
    // What `message:updated` carries for an author's own edit (server
    // #17863: the saved row, with `editedAt` and the new `bodyRevision`).
    expect(
      ledger.ingestUpdate({
        'id': 'a',
        'channelId': 'c1',
        'content': 'edited text',
        'editedAt': '2026-11-01T10:30:00Z',
        'bodyRevision': 2,
      }, expectedGeneration: generation),
      true,
    );
    final actual = ledger.messages('c1').single;
    expect(actual['content'], 'edited text');
    expect(actual['editedAt'], '2026-11-01T10:30:00Z');
    // The row keeps its place and everything the edit did not touch.
    expect(actual['senderName'], 'Alice');
    expect(actual['seq'], 2);
  });
  test('a copy with an older bodyRevision never overwrites a newer one; an '
      'absent revision is not compared', () {
    // Web tests/messageMutation.test.ts (v1.63): a slow save answer that
    // arrives after a newer edit's echo changes nothing.
    final ledger = MessageLedger()..switchServer('s1');
    final generation = ledger.generation;
    ledger.ingest([
      {
        ...row('a', 2),
        'content': 'third',
        'bodyRevision': '3',
        'editedAt': '2026-12-02T09:01:30.000Z',
      },
    ], expectedGeneration: generation);
    Map<String, dynamic> held() => ledger.messages('c1').single;
    ledger.ingestUpdate({
      'id': 'a',
      'channelId': 'c1',
      'content': 'second',
      'bodyRevision': '2',
      'editedAt': '2026-12-02T09:01:00.000Z',
    }, expectedGeneration: generation);
    expect(held()['content'], 'third');
    expect(held()['bodyRevision'], '3');
    expect(held()['editedAt'], '2026-12-02T09:01:30.000Z');
    // A number and a string are the same revision space.
    ledger.ingestUpdate({
      'id': 'a',
      'channelId': 'c1',
      'content': 'second again',
      'bodyRevision': 2,
    }, expectedGeneration: generation);
    expect(held()['content'], 'third');
    ledger.ingestUpdate({
      'id': 'a',
      'channelId': 'c1',
      'content': 'fourth',
      'bodyRevision': 4,
    }, expectedGeneration: generation);
    expect(held()['content'], 'fourth');
    // A copy without a revision (a list, another producer) still applies.
    ledger.ingestUpdate({
      'id': 'a',
      'channelId': 'c1',
      'content': 'from a list',
    }, expectedGeneration: generation);
    expect(held()['content'], 'from a list');
    // Revisions compare as whole numbers, not as text.
    expect(
      mergeMessageProjection(
        {...row('b', 3), 'content': 'tenth', 'bodyRevision': '10'},
        {...row('b', 3), 'content': 'ninth', 'bodyRevision': '9'},
      )['content'],
      'tenth',
    );
  });
  test('a copy dropped for its older bodyRevision changes nothing: no '
      'revision, no change for readers, and not applied (Martin P3-4 on '
      '#964)', () {
    final ledger = MessageLedger()..switchServer('s1');
    final generation = ledger.generation;
    ledger.ingest([
      {...row('a', 2), 'content': 'third', 'bodyRevision': '3'},
    ], expectedGeneration: generation);
    final before = ledger.revision;
    final older = {
      'id': 'a',
      'channelId': 'c1',
      'content': 'second',
      'bodyRevision': '2',
    };
    expect(ledger.ingestUpdate(older, expectedGeneration: generation), isFalse);
    expect(ledger.revision, before);
    expect(ledger.changesAfter(before), isEmpty);

    final newer = {...older, 'content': 'fourth', 'bodyRevision': '4'};
    expect(ledger.ingestUpdate(newer, expectedGeneration: generation), isTrue);
    expect(ledger.revision, greaterThan(before));
    expect(
      [for (final change in ledger.changesAfter(before)!) change.messageId],
      ['a'],
    );
  });
  test('deletion and delegation facts survive a copy that lacks them', () {
    final ledger = MessageLedger()..switchServer('s1');
    final generation = ledger.generation;
    ledger.ingest([
      {
        ...row('a', 2),
        'deletedAt': '2026-11-01T10:00:00Z',
        'deletedBy': 'author',
        'delegatedBy': {'id': 'a9', 'name': 'friday'},
        'delegatedByAgentId': 'a9',
        'editedAt': '2026-11-01T09:30:00Z',
      },
    ], expectedGeneration: generation);
    // A later partial update (another producer, a /messages/sync page) carries
    // none of them. Web keeps these facts once known (messageStore.ts
    // STICKY_MESSAGE_FACT_KEYS): losing `deletedBy` would reword a deleted
    // message as RFC 077's retraction, and losing `delegatedBy` would drop a
    // live "sent by".
    expect(
      ledger.ingestUpdate({
        'id': 'a',
        'channelId': 'c1',
        'taskStatus': 'done',
        'deletedAt': null,
        'deletedBy': null,
        'delegatedBy': null,
        'delegatedByAgentId': null,
        'editedAt': null,
      }, expectedGeneration: generation),
      true,
    );
    final actual = ledger.messages('c1').single;
    expect(actual['deletedAt'], '2026-11-01T10:00:00Z');
    expect(actual['deletedBy'], 'author');
    expect(actual['delegatedBy'], {'id': 'a9', 'name': 'friday'});
    expect(actual['delegatedByAgentId'], 'a9');
    expect(actual['taskStatus'], 'done');
    // Losing `editedAt` would take the "(edited)" marker off a message its
    // author changed (#proj-chat:#55).
    expect(actual['editedAt'], '2026-11-01T09:30:00Z');
    // A row that never carried them keeps saying nothing.
    expect(
      mergeMessageProjection(row('b', 3), row('b', 3))['deletedBy'],
      isNull,
    );
  });
}
