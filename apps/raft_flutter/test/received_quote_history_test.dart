import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/history_read_policy.dart';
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
  test('foreground quote joins prefetch and keeps viewer proof off disk', () async {
    final cache = _ObservedCache();
    final (w, api) = await fixture('owner', cache: cache);
    addTearDown(() async {
      w.dispose();
      await cache.close();
    });
    w.loading = false;
    w.messageDomain.ledger.switchServer('s1');
    final target = RaftChannel({'id': 'c2', 'name': 'two', 'joined': true});
    w.channels = [...w.channels, target];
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
          {...row(quoted, 'c2', 2), 'content': excerpt},
          {
            ...row(carrier, 'c2', 3),
            'content': '> $excerpt\n> msg=0b0b0b0b\n\nShip today.',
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
      receivedQuotes(w.messageDomain, presented).values.map((q) => q.messageId),
      [quoted],
    );
    expect(presented.json, isNot(contains('resolvedQuotes')));
    expect(saved.read<String>('payload'), contains('Ship today.'));
    expect(saved.read<String>('payload'), isNot(contains('resolvedQuotes')));
  });
}
