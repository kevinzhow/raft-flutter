import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/history_read_policy.dart';
import 'package:raft_flutter/data/message_history_pages.dart';
import 'package:raft_flutter/data/received_message_quote.dart';
import 'package:raft_flutter/platform/message_history.dart';
import 'package:raft_flutter/platform/workspace_cache.dart';

import 'message_context_transition_test.dart' show row;
import 'message_presentation_test.dart' show fixture;

class _ObservedReads extends HistoryReadPolicy {
  final joined = Completer<void>();
  int tailConsumers = 0;

  @override
  Future<Map<String, dynamic>> fetch(
    HistoryReadKey key,
    HistoryReadReason reason,
    Future<Map<String, dynamic>> Function() read,
  ) {
    final result = super.fetch(key, reason, read);
    if (key.$4 == 'c2' && ++tailConsumers == 2) joined.complete();
    return result;
  }
}

class _History extends SqliteMessageHistory {
  _History(DriftWorkspaceCache cache)
    : super(
        cache,
        cache.transaction,
        readLegacy: (_, _, _, _, _) async => null,
        writeLegacy: (_, _, _, _, _, _) async {},
        automaticMaintenance: false,
      );

  final _observedReads = _ObservedReads();

  @override
  _ObservedReads get reads => _observedReads;
}

class _ObservedCache extends DriftWorkspaceCache {
  _ObservedCache() : super(NativeDatabase.memory());

  late final _history = _History(this);

  @override
  _History get messageHistory => _history;
}

void main() {
  for (final scenario in [
    'retraction',
    'write failure',
    'capacity limit',
    'live deletion without SQLite',
  ]) {
    final opensOnline = scenario == 'capacity limit';
    final withoutCache = scenario == 'live deletion without SQLite';
    test(
      'quote context ${opensOnline ? 'opens online at the' : 'keeps the tail after a'} $scenario',
      () async {
        var free = 2 << 30;
        final cache = withoutCache
            ? null
            : DriftWorkspaceCache(
                NativeDatabase.memory(),
                automaticHistoryMaintenance: false,
                historyAvailableSpace: (_) async => free,
              );
        final (w, api) = await fixture('owner', cache: cache);
        addTearDown(() async {
          w.dispose();
          await cache?.close();
        });
        w.loading = false;
        final messages = w.messageDomain;
        messages.ledger.switchServer('s1');
        const quoted = '0b0b0b0b-0000-4000-8000-000000000002';
        const carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
        const deletedAt = '2026-12-07T18:00:00.000Z';
        final original = row(quoted, 'c1', 2);
        api.routes['GET /messages/channel/c1'] = (_) => {
          'messages': [
            row('tail', 'c1', 50),
            {
              ...row(carrier, 'c1', 51),
              'content': '> Release gates are green\n> msg=0b0b0b0b',
              'resolvedQuotes': {
                '0': {
                  'messageId': quoted,
                  'shortId': '0b0b0b0b',
                  'author': {'name': 'Bob', 'type': 'user'},
                  'createdAt': '2026-11-20T10:42:00.000Z',
                  'isPartial': false,
                },
              },
            },
          ],
        };
        final started = Completer<void>();
        final release = Completer<Map<String, dynamic>>();
        api.routes['GET /messages/context/$quoted'] = (_) {
          started.complete();
          return release.future;
        };
        api.routes['POST /channels/c1/read'] = (_) => {};
        await w.selectChannel(w.channel!, autoRead: false);
        if (withoutCache) {
          messages.ledger.ingest([
            original,
          ], expectedGeneration: messages.ledger.generation);
        }
        final scope = MessageHistoryPages.scope(messages, 'c1')!;
        final presented = messages.messages.last;
        final quote = receivedQuotes(messages, presented).values.single;
        final tail = messages.messages.map((m) => m.id).toList();
        expect(tail, ['tail', carrier]);
        expect(messages.state.hasNewer, isFalse);

        final jump = jumpToReceivedQuote(messages, presented, quote);
        await started.future.timeout(const Duration(seconds: 5));
        try {
          if (withoutCache) {
            messages.ledger.remove('c1', quoted);
          } else if (scenario == 'retraction') {
            await cache!.messageHistory.acceptEvents(scope, [
              {...original, 'deletedAt': deletedAt},
            ], live: true);
            final stored = await cache.messageHistory.projections(scope, [
              quoted,
            ]);
            expect(stored[quoted]?['deletedAt'], deletedAt);
          } else if (opensOnline) {
            free = 512 << 20;
          } else {
            await cache!.customStatement('''
              CREATE TRIGGER reject_quote_context
              BEFORE INSERT ON raft_history_rows WHEN NEW.message_id = '$quoted'
              BEGIN SELECT RAISE(ABORT, 'fixture rejects context write'); END
            ''');
          }
        } finally {
          release.complete({
            'channelId': 'c1',
            'targetMessageId': quoted,
            'hasOlder': true,
            'hasNewer': true,
            'messages': [row('before', 'c1', 1), original],
          });
        }

        expect(
          await jump.timeout(const Duration(seconds: 5)),
          switch (scenario) {
            'retraction' ||
            'live deletion without SQLite' => ReceivedQuoteJump.unavailable,
            'write failure' => ReceivedQuoteJump.failed,
            _ => ReceivedQuoteJump.opened,
          },
        );
        if (opensOnline) {
          expect(messages.messages.map((m) => m.id), ['before', quoted]);
          expect(messages.state.hasNewer, isTrue);
          final stored = await cache!.messageHistory.projections(scope, [
            quoted,
          ]);
          expect(stored[quoted], isNull);
          return;
        }
        expect(messages.messages.map((m) => m.id), tail);
        expect(messages.state.hasNewer, isFalse);
        expect(messages.state.hasMore, isFalse);
        expect(messages.state.highlightedMessageId, isNull);
      },
    );
  }

  for (final type in ['channel', 'dm']) {
    test(
      'foreground $type excerpt joins prefetch and keeps viewer proof off disk',
      () async {
        final cache = _ObservedCache();
        final (w, api) = await fixture('owner', cache: cache);
        addTearDown(() async {
          w.dispose();
          await cache.close();
        });
        w.loading = false;
        w.messageDomain.ledger.switchServer('s1');
        final target = RaftChannel({
          'id': 'c2',
          'name': 'two',
          'type': type,
          if (type == 'channel') 'joined': true,
        });
        if (type == 'dm') {
          w.dms = [target];
        } else {
          w.channels = [...w.channels, target];
        }
        w.conversationReads.unread = {'c2': 2};
        const quoted = '0b0b0b0b-0000-4000-8000-000000000002';
        const carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
        const excerpt = 'Release gates are green';
        const path = '/messages/channel/c2';
        final started = Completer<void>();
        final release = Completer<Map<String, dynamic>>();
        api.routes['GET $path'] = (_) {
          if (!started.isCompleted) started.complete();
          return release.future;
        };

        expect(w.channel?.id, isNot(target.id));
        final prefetch = w.prefetchLikelyChannels();
        await started.future.timeout(const Duration(seconds: 5));
        final opening = w.selectChannel(target, autoRead: false);
        try {
          await cache.messageHistory.reads.joined.future.timeout(
            const Duration(seconds: 5),
          );
          expect(w.messageDomain.state.channelLoading, isTrue);
        } finally {
          release.complete({
            'messages': [
              {
                ...row(quoted, 'c2', 2),
                'content': 'QA report. $excerpt. Ship today.',
              },
              {
                ...row(carrier, 'c2', 3),
                'content': '> $excerpt\n> msg=0b0b0b0b\n\nShip today.',
                'resolvedQuotes': {
                  '0': {
                    'messageId': quoted,
                    'shortId': '0b0b0b0b',
                    'author': {'name': 'Bob', 'type': 'user'},
                    'createdAt': '2026-11-20T10:42:00.000Z',
                    'isPartial': true,
                  },
                },
              },
            ],
          });
          await Future.wait([prefetch, opening])
              .timeout(const Duration(seconds: 5));
        }

        expect(api.calls.where((r) => r.path == path), hasLength(1));
        final presented = w.messageDomain.messages.singleWhere(
          (m) => m.id == carrier,
        );
        final saved = await cache
            .customSelect(
              "SELECT payload FROM raft_history_rows WHERE message_id = '$carrier'",
            )
            .getSingle();
        expect(
          receivedQuotes(
            w.messageDomain,
            presented,
          ).values.map((q) => q.messageId),
          [quoted],
        );
        expect(presented.json, isNot(contains('resolvedQuotes')));
        final canonical = w.messageDomain.ledger.message(target.id, carrier);
        expect(canonical?['content'], contains('Ship today.'));
        expect(canonical, isNot(contains('resolvedQuotes')));
        expect(saved.read<String>('payload'), contains('Ship today.'));
        expect(
          saved.read<String>('payload'),
          isNot(contains('resolvedQuotes')),
        );
      },
    );
  }

  test('a reopened thread needs fresh viewer proof and stores only the reply', () async {
    final cache = DriftWorkspaceCache(
      NativeDatabase.memory(),
      automaticHistoryMaintenance: false,
    );
    final (w, api) = await fixture('owner', cache: cache);
    addTearDown(() async {
      w.dispose();
      await cache.close();
    });
    w.loading = false;
    final m = w.messageDomain;
    m.ledger.switchServer('s1');
    const carrier = 'aaaaaaaa-0000-4000-8000-000000000003';
    const quoted = '0b0b0b0b-0000-4000-8000-000000000002';
    const path = '/messages/channel/t1';
    var verified = true;
    api.routes['GET /messages/context/thread-root'] = (_) => {
      'messages': [row('thread-root', 'c1', 1)],
    };
    api.routes['GET $path'] = (_) => {
      'messages': [
        {
          ...row(carrier, 't1', 2),
          'content': '> Original reply\n> msg=0b0b0b0b\n\nAnswer',
          'resolvedQuotes': {
            if (verified)
              '0': {
                'messageId': quoted,
                'shortId': '0b0b0b0b',
                'author': {'name': 'Bob', 'type': 'user'},
                'createdAt': '2026-11-20T10:42:00.000Z',
                'isPartial': false,
              },
          },
        },
      ],
    };
    api.routes['POST /channels/t1/read'] = (_) => {};
    Future<void> open() => w.openThreadIdentity(
      parentChannelId: 'c1',
      parentMessageId: 'thread-root',
      initialThreadChannelId: 't1',
      navigate: false,
    );

    await open();
    final first = w.replies.single;
    expect(receivedQuotes(m, first).values.single.messageId, quoted);
    final saved = await cache
        .customSelect(
          "SELECT payload FROM raft_history_rows WHERE message_id = '$carrier'",
        )
        .getSingle();
    expect(saved.read<String>('payload'), contains('Answer'));
    expect(saved.read<String>('payload'), isNot(contains('resolvedQuotes')));

    w.closeThread(navigate: false);
    expect(receivedQuotes(m, first), isEmpty);
    verified = false;
    await open();
    expect(w.replies.single.id, carrier);
    expect(receivedQuotes(m, w.replies.single), isEmpty);
    expect(api.calls.where((request) => request.path == path), hasLength(2));
  });
}
