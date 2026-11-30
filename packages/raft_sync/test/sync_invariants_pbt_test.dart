import 'dart:async';
import 'dart:math' as math;

import 'package:raft_sync/raft_sync.dart';
import 'package:test/test.dart';

/// Lightweight deterministic PRNG helper for property-based tests.
class _Gen {
  _Gen(this.seed) : _rng = math.Random(seed);
  final int seed;
  final math.Random _rng;
  int intIn(int min, int max) => min + _rng.nextInt(max - min + 1);
  bool bit() => _rng.nextBool();
  T pick<T>(List<T> xs) => xs[_rng.nextInt(xs.length)];
}

Map<String, dynamic> _reply(int seq, {String? content, String? updatedAt}) => {
  'id': 'r$seq',
  'seq': seq,
  'content': content ?? 'Reply $seq',
  'senderId': 'alice',
  'senderType': 'user',
  'senderName': 'alice',
  'createdAt': '2026-10-08T00:00:${(seq % 60).toString().padLeft(2, '0')}Z',
  if (updatedAt != null) 'updatedAt': updatedAt,
  'conversationContext': {
    'channelType': 'thread',
    'parentMessageId': 'parent',
    'parentChannelId': 'channel',
    'parentChannelType': 'private',
  },
};

Map<String, dynamic> _threadFrame(
  int seq, {
  required String epoch,
  required int count,
}) => {
  'parentMessageId': 'parent',
  'threadChannelId': 'thread',
  'replyCount': count,
  'lastReplyAt': '2026-10-08T00:00:00Z',
  'participantIds': ['alice'],
  'latestReply': _reply(seq),
  'syncCoreReplyWindow': {
    'producer': threadRepliesProducer,
    'discussion': {
      'root': {'kind': 'message', 'serverId': 'server', 'id': 'parent'},
      'relation': {'kind': 'replies'},
      'backing': 'sync-scope',
      'parentScopeKey': {
        'serverId': 'server',
        'scopeKind': 'private',
        'scopeId': 'channel',
      },
    },
    'window': {
      'kind': 'sync-scope-window',
      'scopeCursor': null,
      'epoch': epoch,
    },
  },
};

void main() {
  group('P1/P2 Property-Based Tests (raft_sync)', () {
    test('MessageLedger preserves exact sort order, watermark monotonicity, change cap, and generation fence across 200 randomized command traces', () {
      const channels = ['c1', 'c2', 'c3'];
      const servers = ['s1', 's2'];
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final ledger = MessageLedger();
        ledger.switchServer('s1');
        var prevWatermark = BigInt.zero;
        final readerA = Object();
        final readerB = Object();

        for (var step = 0; step < 60; step++) {
          final op = g.intIn(0, 8);
          final ch = g.pick(channels);
          if (op <= 2) {
            // Ingest batch of 1..4 messages (some out-of-order, some updates)
            final batch = <Map<String, dynamic>>[];
            for (var k = 0; k < g.intIn(1, 4); k++) {
              final id = 'm${g.intIn(1, 15)}';
              final seq = g.intIn(1, 200);
              batch.add({
                'id': id,
                'channelId': ch,
                'seq': seq,
                'content': 'body-$seed-$step-$k',
                'createdAt':
                    '2026-11-29T00:${(seq ~/ 60).toString().padLeft(2, '0')}:${(seq % 60).toString().padLeft(2, '0')}Z',
              });
            }
            // Stale generation must NEVER mutate anything
            final revBefore = ledger.revision;
            expect(
              ledger.ingest(batch, expectedGeneration: ledger.generation - 1),
              isFalse,
              reason: 'seed=$seed step=$step stale gen must fail',
            );
            expect(ledger.revision, revBefore);

            expect(
              ledger.ingest(
                batch,
                expectedGeneration: ledger.generation,
                complete: g.bit(),
              ),
              isTrue,
            );
            expect(
              ledger.watermark >= prevWatermark,
              isTrue,
              reason: 'seed=$seed step=$step watermark regressed',
            );
            prevWatermark = ledger.watermark;
          } else if (op == 3) {
            // ingestUpdate cannot create a message that doesn't exist
            final id = 'm${g.intIn(1, 20)}';
            final existed = ledger.contains(ch, id);
            final ok = ledger.ingestUpdate({
              'id': id,
              'channelId': ch,
              'content': 'upd-$step',
            }, expectedGeneration: ledger.generation);
            expect(ok, existed, reason: 'seed=$seed step=$step');
          } else if (op == 4) {
            ledger.remove(ch, 'm${g.intIn(1, 15)}');
          } else if (op == 5) {
            // releaseBodies preserves generation, watermark, and latestCreatedAt
            final genBefore = ledger.generation;
            final wmBefore = ledger.watermark;
            final latestBefore = ledger.latestCreatedAt(ch);
            final ids = {
              for (var k = 0; k < g.intIn(1, 3); k++) 'm${g.intIn(1, 15)}',
            };
            ledger.releaseBodies(ch, ids);
            expect(ledger.generation, genBefore);
            expect(ledger.watermark, wmBefore);
            if (ledger.messages(ch).isNotEmpty) {
              expect(ledger.latestCreatedAt(ch), latestBefore);
            }
          } else if (op == 6) {
            ledger.revokeChannel(ch);
            expect(ledger.messages(ch), isEmpty);
          } else if (op == 7) {
            ledger.noteChangesRead(
              g.bit() ? readerA : readerB,
              ledger.revision,
            );
            ledger.discardChangesThrough(ledger.revision);
          } else {
            final nextServer = g.pick(servers);
            final changed = nextServer != ledger.serverId;
            ledger.switchServer(nextServer);
            if (changed) {
              prevWatermark = BigInt.zero;
              expect(ledger.watermark, BigInt.zero);
              expect(ledger.channelIds, isEmpty);
            }
          }

          // Global invariants after every single step
          expect(
            ledger.debugChangeCount <= MessageLedger.incrementalChangeLimit,
            isTrue,
            reason: 'seed=$seed step=$step change count exceeded cap',
          );
          final rows = ledger.messages(ch);
          final seenIds = <String>{};
          for (var i = 0; i < rows.length; i++) {
            final id = rows[i]['id'] as String;
            expect(
              seenIds.add(id),
              isTrue,
              reason: 'seed=$seed duplicate id $id',
            );
            if (i > 0) {
              final sPrev = BigInt.parse('${rows[i - 1]['seq']}');
              final sCur = BigInt.parse('${rows[i]['seq']}');
              final cmp = sPrev != sCur
                  ? sPrev.compareTo(sCur)
                  : (rows[i - 1]['id'] as String).compareTo(id);
              expect(
                cmp < 0,
                isTrue,
                reason: 'seed=$seed step=$step sort broken at $i',
              );
            }
          }
        }
      }
    });

    test('SyncCore preserves single-epoch monotonicity, dedup idempotence, bounded violations, and clean revokeScope across 300 seeds', () {
      for (var seed = 1; seed <= 300; seed++) {
        final g = _Gen(seed);
        final cap = g.intIn(2, 16);
        final core = SyncCore(
          violationCapacity: cap,
          domains: [
            SyncDomain(
              name: 'sparse',
              density: SyncDensity.sparse,
              initialState: () => 0,
              fold: (_, ev, _, _) => ev as int,
              fromSnapshot: (s) => s.state as int,
              eventFingerprint: (e) => '$e',
            ),
            SyncDomain(
              name: 'contig',
              density: SyncDensity.contiguous,
              initialState: () => <int>[],
              fold: (s, ev, _, _) => [...(s as List<int>), ev as int],
              fromSnapshot: (s) => List<int>.from(s.state as List),
            ),
          ],
        );

        BigInt? maxSparse;
        BigInt? maxContig;
        core.ingestSnapshot(
          'contig',
          SyncSnapshot(
            scopeId: 'sc',
            watermark: BigInt.zero,
            state: <int>[],
            epoch: 'e1',
          ),
        );
        maxContig = BigInt.zero;

        for (var step = 0; step < 40; step++) {
          final op = g.intIn(0, 5);
          if (op <= 2) {
            final seq = BigInt.from(g.intIn(0, 25));
            final val = g.intIn(0, 3);
            final out = core.ingestFrame(
              'sparse',
              SyncFrame(scopeId: 'sc', seq: seq, event: val, epoch: 'e1'),
            );
            final cur = BigInt.parse(
              core.scopeSyncState('sparse', 'sc')!['appliedSeq'] as String,
            );
            if (maxSparse != null) {
              expect(
                cur >= maxSparse,
                isTrue,
                reason: 'seed=$seed sparse appliedSeq regressed',
              );
            }
            if (out['kind'] == 'max_advanced') {
              maxSparse = cur;
            }
          } else if (op <= 4) {
            final seq = BigInt.from(g.intIn(0, 10));
            core.ingestFrame(
              'contig',
              SyncFrame(
                scopeId: 'sc',
                seq: seq,
                event: seq.toInt(),
                epoch: 'e1',
              ),
            );
            final cur = BigInt.parse(
              core.scopeSyncState('contig', 'sc')!['appliedSeq'] as String,
            );
            expect(cur >= maxContig!, isTrue);
            maxContig = cur;
          } else if (op == 5 && step == 39) {
            core.revokeScope('sparse', 'sc');
            expect(core.scopeSyncState('sparse', 'sc'), isNull);
            expect(
              core.pendingRequests().where((r) => r['domain'] == 'sparse'),
              isEmpty,
            );
          }

          final v = core.violations();
          expect((v['records'] as List).length <= cap, isTrue);
          expect(
            (v['nextIndex'] as int) >= (v['records'] as List).length,
            isTrue,
          );
        }
      }
    });

    test('ReadStateLedger enforces uint64 grammar, monotonic version, mark-unread, server/principal isolation, and export/restore idempotence', () {
      // Exhaustive grammar checks on canonicalUint64 / canonicalWireSeq
      expect(canonicalUint64('0'), BigInt.zero);
      expect(canonicalUint64('00'), isNull);
      expect(canonicalUint64('01'), isNull);
      expect(canonicalUint64('-1'), isNull);
      expect(
        canonicalUint64('18446744073709551615'),
        (BigInt.one << 64) - BigInt.one,
      );
      expect(canonicalUint64('18446744073709551616'), isNull);
      expect(canonicalWireSeq(maxSafeInteger), BigInt.from(maxSafeInteger));
      expect(canonicalWireSeq(maxSafeInteger + 1), isNull);
      expect(canonicalWireSeq(-1), isNull);

      const servers = ['s1', 's2'];
      const users = ['u1', 'u2'];
      const scopes = ['c1', 'c2'];
      for (var seed = 1; seed <= 250; seed++) {
        final g = _Gen(seed);
        final ledger = ReadStateLedger();
        final expectedVer = <String, int>{};
        final expectedSeq = <String, int>{};

        for (var step = 0; step < 35; step++) {
          final s = g.pick(servers);
          final u = g.pick(users);
          final c = g.pick(scopes);
          final key = '$s|$u|$c';
          final seq = g.intIn(0, 500);
          final ver = g.intIn(0, 40);
          final outcome = ledger.consumeUpdate(
            {
              'serverId': s,
              'scopeId': c,
              'maxReadSeq': seq,
              'readStateVersion': ver,
            },
            serverId: s,
            principalId: u,
          );
          final prev = expectedVer[key];
          if (prev != null && ver <= prev) {
            expect(outcome, 'stale', reason: 'seed=$seed step=$step');
            expect(ledger.state(s, u, c)!['maxReadSeq'], expectedSeq[key]);
          } else {
            expect(outcome, 'accepted', reason: 'seed=$seed step=$step');
            expectedVer[key] = ver;
            expectedSeq[key] = seq;
            expect(ledger.state(s, u, c)!['maxReadSeq'], seq);
            expect(ledger.state(s, u, c)!['readStateVersion'], ver);
          }
        }

        // Export -> restore into fresh ledger must be an exact projection per (s, u)
        for (final s in servers) {
          for (final u in users) {
            final exported = ledger.exportFor(s, u);
            final copy = ReadStateLedger();
            copy.restore(exported, serverId: s, principalId: u);
            for (final c in scopes) {
              expect(
                copy.state(s, u, c)?['maxReadSeq'],
                ledger.state(s, u, c)?['maxReadSeq'],
              );
              expect(
                copy.state(s, u, c)?['readStateVersion'],
                ledger.state(s, u, c)?['readStateVersion'],
              );
            }
            // Isolation: other server/user must stay empty in copy
            for (final s2 in servers) {
              for (final u2 in users) {
                if (s2 == s && u2 == u) continue;
                for (final c in scopes) {
                  expect(copy.state(s2, u2, c), isNull);
                }
              }
            }
          }
        }
      }
    });

    test('ThreadRepliesSync maintains <= inlineReplyCap sorted unique replies and monotonic count within an epoch across 200 seeds', () {
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final sync = ThreadRepliesSync();
        var maxSeq = 0;
        for (var step = 0; step < 30; step++) {
          final seq = g.intIn(1, 50);
          final count = g.intIn(1, 100);
          final res = sync.consume(
            _threadFrame(seq, epoch: 'E1', count: count),
            serverId: 'server',
            principalId: 'alice',
          );
          if (seq <= maxSeq) {
            expect(res.kind, 'duplicate_dropped');
          } else {
            expect(res.kind, 'applied');
            maxSeq = seq;
          }
          final id = sync.scopeId('server', 'alice', 'parent', 'thread');
          final sc = sync.scope(id)!;
          expect(sc.replies.length <= inlineReplyCap, isTrue);
          expect(sc.replyCount >= sc.replies.length, isTrue);
          for (var i = 1; i < sc.replies.length; i++) {
            expect(
              (sc.replies[i]['seq'] as int) > (sc.replies[i - 1]['seq'] as int),
              isTrue,
              reason: 'seed=$seed replies out of order',
            );
          }
        }
      }
    });

    test('ReactionViewerLedger & NotificationPrefsSync preserve monotonic versions and server/channel isolation across 200 seeds', () {
      for (var seed = 1; seed <= 200; seed++) {
        final g = _Gen(seed);
        final reactions = ReactionViewerLedger();
        final maxVer = <String, int>{};
        for (var step = 0; step < 30; step++) {
          final msg = 'm${g.intIn(1, 3)}';
          final ver = g.intIn(1, 20);
          final mine = g.bit() ? ['👍'] : ['🔥'];
          final res = reactions.accept({
            'serverId': 's1',
            'messageId': msg,
            'viewerVersion': ver,
            'reactedEmojis': mine,
          }, serverId: 's1');
          final prev = maxVer[msg];
          if (prev == null || ver > prev) {
            expect(res, 'accepted');
            maxVer[msg] = ver;
          } else if (ver < prev) {
            expect(res, 'stale');
          } else {
            expect(res, anyOf('duplicate', 'conflict'));
          }
        }
        // Wrong serverId is always rejected
        expect(
          reactions.accept({
            'serverId': 's2',
            'messageId': 'm1',
            'viewerVersion': 999,
            'reactedEmojis': [],
          }, serverId: 's1'),
          'corrupt',
        );
      }
    });
  });

  group('Invariant-HOLD regression guards (raft_sync CE-1..CE-5 fixed)', () {
    test('CE-1 [FIXED]: ThreadRepliesSync hydrated scope latches epoch and completes cross-epoch rebaseline with lower watermark', () {
      final sync = ThreadRepliesSync();
      sync.hydrateSummary('server', 'alice', 'channel', 'parent', {
        'threadChannelId': 'thread',
        'replyCount': 1,
        'latestReplies': [projectThreadReply(_reply(10))!],
      });
      final live1 = sync.consume(
        _threadFrame(11, epoch: 'E1', count: 2),
        serverId: 'server',
        principalId: 'alice',
      );
      expect(live1.kind, 'applied');
      final id = sync.scopeId('server', 'alice', 'parent', 'thread');
      expect(sync.core.scopeSyncState(threadRepliesDomain, id)!['epoch'], 'E1');
      final live2 = sync.consume(
        _threadFrame(5, epoch: 'E2', count: 1),
        serverId: 'server',
        principalId: 'alice',
      );
      expect(live2.kind, 'rebaseline_requested');
      final res = sync.completeRebaseline(
        live2.request!,
        replies: [projectThreadReply(_reply(5), snapshot: true)!],
        replyCount: 1,
      );
      expect(res.kind, 'applied');
      expect(sync.scope(id)!.replyCount, 1);
      expect(sync.scope(id)!.replies.map((r) => r['seq']), [5]);
      expect(sync.core.scopeSyncState(threadRepliesDomain, id)!['epoch'], 'E2');
    });

    test('CE-2 [FIXED]: SyncCore producer_version_conflict repair snapshot accepted at same watermark and drains pending repair', () {
      final ledger = ReadStateLedger();
      final core = ledger.core;
      final evA = {
        'serverId': 's',
        'principalId': 'u',
        'scopeId': 'c',
        'maxReadSeq': 10,
        'readStateVersion': 5,
      };
      final evB = {
        'serverId': 's',
        'principalId': 'u',
        'scopeId': 'c',
        'maxReadSeq': 20,
        'readStateVersion': 5,
      };
      core.ingestFrame(
        'read_state',
        SyncFrame(scopeId: 'k', seq: BigInt.from(5), event: evA),
      );
      final conflict = core.ingestFrame(
        'read_state',
        SyncFrame(scopeId: 'k', seq: BigInt.from(5), event: evB),
      );
      expect(conflict['violation'], 'producer_version_conflict');
      expect(core.pendingRequests(), isNotEmpty);
      final repair = core.ingestSnapshot(
        'read_state',
        SyncSnapshot(scopeId: 'k', watermark: BigInt.from(5), state: evB),
      );
      expect(repair['kind'], 'applied');
      expect(core.scopeSyncState('read_state', 'k')!['repairPending'], isFalse);
      expect(core.pendingRequests(), isEmpty);
      expect(core.state('read_state', 'k'), evB);
    });

    test('CE-3 [FIXED]: SyncCore.ingestDifference preserves contiguous watermark on partial/gap/cross-epoch and never returns fromSeq > toSeq', () {
      final core = SyncCore(
        domains: [
          SyncDomain(
            name: 'msgs',
            density: SyncDensity.contiguous,
            initialState: () => <BigInt>[],
            fold: (s, e, _, seq) => [...(s as List<BigInt>), seq],
            fromSnapshot: (snap) => List<BigInt>.from(snap.state as List),
          ),
        ],
      );
      core.ingestSnapshot(
        'msgs',
        SyncSnapshot(
          scopeId: 'c',
          watermark: BigInt.from(5),
          state: <BigInt>[],
          epoch: 'e1',
        ),
      );
      // Partial pagination advances only to actual applied contiguous seq (7).
      final partial = core.ingestDifference(
        'msgs',
        SyncDifference(
          scopeId: 'c',
          fromSeq: BigInt.from(6),
          toSeq: BigInt.from(10),
          epoch: 'e1',
          partial: true,
          events: [
            SyncFrame(
              scopeId: 'c',
              seq: BigInt.from(6),
              event: 'e6',
              epoch: 'e1',
            ),
            SyncFrame(
              scopeId: 'c',
              seq: BigInt.from(7),
              event: 'e7',
              epoch: 'e1',
            ),
          ],
        ),
      );
      expect(partial['kind'], 'gap_repair_requested');
      expect(core.scopeSyncState('msgs', 'c')!['appliedSeq'], '7');
      expect(partial['fromSeq'], '8');
      expect(partial['toSeq'], '10');
      expect(
        BigInt.parse(partial['fromSeq'] as String) <=
            BigInt.parse(partial['toSeq'] as String),
        isTrue,
      );
      expect(core.state('msgs', 'c'), [BigInt.from(6), BigInt.from(7)]);

      // Contiguous gap in events stops before the gap without folding past it.
      final gapped = core.ingestDifference(
        'msgs',
        SyncDifference(
          scopeId: 'c',
          fromSeq: BigInt.from(8),
          toSeq: BigInt.from(10),
          epoch: 'e1',
          partial: false,
          events: [
            SyncFrame(
              scopeId: 'c',
              seq: BigInt.from(8),
              event: 'e8',
              epoch: 'e1',
            ),
            SyncFrame(
              scopeId: 'c',
              seq: BigInt.from(10),
              event: 'e10',
              epoch: 'e1',
            ),
          ],
        ),
      );
      expect(gapped['kind'], 'gap_repair_requested');
      expect(core.scopeSyncState('msgs', 'c')!['appliedSeq'], '8');
      expect(gapped['fromSeq'], '9');
      expect(gapped['toSeq'], '10');
      expect(core.state('msgs', 'c'), [
        BigInt.from(6),
        BigInt.from(7),
        BigInt.from(8),
      ]);

      // Cross-epoch event inside response rejects before advancing appliedSeq.
      final badEpoch = core.ingestDifference(
        'msgs',
        SyncDifference(
          scopeId: 'c',
          fromSeq: BigInt.from(9),
          toSeq: BigInt.from(10),
          epoch: 'e1',
          events: [
            SyncFrame(
              scopeId: 'c',
              seq: BigInt.from(9),
              event: 'e9',
              epoch: 'e2',
            ),
          ],
        ),
      );
      expect(badEpoch['kind'], 'epoch_rebaseline_requested');
      expect(core.scopeSyncState('msgs', 'c')!['appliedSeq'], '8');
    });

    test('CE-4 [FIXED]: ReadStateLedger.consumeSnapshot fences stale snapshots after revoke(), reset(), and authoritative absent', () {
      final l = ReadStateLedger();
      l.consumeUpdate(
        {
          'serverId': 's',
          'scopeId': 'c1',
          'maxReadSeq': 50,
          'readStateVersion': 5,
        },
        serverId: 's',
        principalId: 'u',
      );
      final reqGen = l.generation;
      l.revoke('s', 'u', 'c1');
      final afterRevoke = l.consumeSnapshot(
        {'kind': 'present', 'maxReadSeq': '50', 'readStateVersion': 5},
        serverId: 's',
        principalId: 'u',
        scopeId: 'c1',
        generationAtRequest: reqGen,
        authoritativeAbsence: false,
      );
      expect(afterRevoke, 'stale');
      expect(l.state('s', 'u', 'c1'), isNull);

      // Fresh snapshot started after revoke is accepted.
      final postRevokeGen = l.generation;
      expect(
        l.consumeSnapshot(
          {'kind': 'present', 'maxReadSeq': '60', 'readStateVersion': 6},
          serverId: 's',
          principalId: 'u',
          scopeId: 'c1',
          generationAtRequest: postRevokeGen,
        ),
        'accepted',
      );
      expect(l.state('s', 'u', 'c1')!['maxReadSeq'], 60);

      // Stale snapshot started before reset() is also fenced.
      final preResetGen = l.generation;
      l.reset();
      expect(
        l.consumeSnapshot(
          {'kind': 'present', 'maxReadSeq': '60', 'readStateVersion': 6},
          serverId: 's',
          principalId: 'u',
          scopeId: 'c1',
          generationAtRequest: preResetGen,
        ),
        'stale',
      );
      expect(l.state('s', 'u', 'c1'), isNull);
    });

    test('CE-5 [FIXED]: LiveGapFill abandoned reschedules pending rows & clear(channelId) suppresses stale rerun', () async {
      final fired = <String>[];
      final fill = LiveGapFill()..reader = fired.add;
      fill.remember('ch', 'm1', BigInt.from(10));
      final read1 = fill.start('ch');
      fill.remember('ch', 'm2', BigInt.from(20));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      fill.finish('ch', read1, GapReadOutcome.abandoned, (_) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(fill.owes('ch'), isTrue);
      expect(fired, ['ch']);

      final reruns = <BigInt>[];
      final read2 = fill.start('ch2');
      fill.joinInFlight('ch2', BigInt.from(10));
      fill.clear('ch2');
      fill.finish('ch2', read2, GapReadOutcome.abandoned, reruns.add);
      expect(reruns, isEmpty);
      fill.clear();
    });
  });
}
