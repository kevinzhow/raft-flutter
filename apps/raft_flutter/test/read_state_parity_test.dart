import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/user_activity.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/chat_view.dart';
import 'package:raft_sync/raft_sync.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_focus_receipt_test.dart' show contextRows;

/// Source messageStore read-state parity: opening clears the local unread,
/// the read receipt survives the user backing out, scrolling back to the
/// latest end reads, and returning to the foreground reads.
class _Client extends RaftClient {
  _Client()
    : super(
        origin: 'https://public-fixture.invalid',
        sessionStore: MemorySessionStore(),
      ) {
    user = RaftRecord({'id': 'alice', 'displayName': 'Alice'});
    selectServer('s');
  }
  final stream = StreamController<RaftEvent>.broadcast(sync: true);
  final calls = <String>[];
  Completer<dynamic>? pendingRead;
  bool failRead = false;
  bool failGapRead = false;
  int serverUnread = 1;
  Map<String, dynamic>? serverUnreadSummary;
  Map<String, Object>? detailReadState;
  List<Map<String, dynamic>> pageRows = [message('m', 1)];
  List<Map<String, dynamic>> syncRows = [];
  final channelRows = [
    RaftChannel({'id': 'c', 'name': 'design', 'joined': true}),
  ];

  static Map<String, dynamic> message(String id, int seq) => {
    'id': id,
    'channelId': 'c',
    'serverId': 's',
    'seq': '$seq',
    'content': 'Public fixture $id',
    'senderId': 'other',
    'senderType': 'user',
    'createdAt': '2026-10-08T00:00:00Z',
  };

  @override
  Stream<RaftEvent> get events => stream.stream;
  @override
  void connect() {}
  @override
  void joinChannel(String id) {}
  @override
  Future<List<RaftRecord>> servers() async => [
    RaftRecord({'id': 's', 'name': 'Fixture', 'role': 'owner'}),
  ];
  @override
  Future<List<RaftChannel>> channels({bool dm = false}) async =>
      dm ? [] : channelRows;
  @override
  Future<Map<String, dynamic>> messagePage(
    String id, {
    int limit = 50,
    BigInt? before,
    BigInt? after,
  }) async {
    calls.add('messages:$id');
    return {'messages': pageRows, 'threadSummariesByParentMessageId': {}};
  }

  @override
  Future<dynamic> get(String path, {Map<String, dynamic>? query}) async {
    calls.add('GET:$path');
    if (path == '/channels/unread') {
      return {
        'channels': {'c': serverUnreadSummary ?? serverUnread},
      };
    }
    if (path == '/messages/sync') {
      if (failGapRead) {
        throw const RaftApiException('Fixture gap failure', status: 500);
      }
      return syncRows;
    }
    if (path == '/channels/c') {
      return {
        'id': 'c',
        'serverId': 's',
        'name': 'design',
        'joined': true,
        'readState': ?detailReadState,
      };
    }
    if (path.endsWith('/sidebar-order')) {
      return {'pinned': [], 'customSections': [], 'sectionPlacements': []};
    }
    if (path.endsWith('/setup-projection')) {
      return {'phase': 'complete', 'surface': 'complete', 'blocksChat': false};
    }
    if (path == '/auth/providers') return {'providers': []};
    if (path == '/auth/identities') {
      return {'passwordConfigured': true, 'identities': []};
    }
    return [];
  }

  @override
  Future<dynamic> post(String path, {dynamic data}) async {
    calls.add('POST:$path');
    if (path.endsWith('/read')) {
      if (pendingRead != null) return pendingRead!.future;
      if (failRead) throw const RaftApiException('boom', status: 500);
      serverUnread = 0;
      return {'maxReadSeq': int.parse('${data['seq']}'), 'readStateVersion': 1};
    }
    if (path == '/feature-flags/evaluate') return {'evaluations': []};
    return {};
  }

  int get reads => calls.where((c) => c == 'POST:/channels/c/read').length;
}

Future<WorkspaceController> _mobile(_Client c) async {
  final w = WorkspaceController(c, mobileNavigation: true);
  await w.bootstrap();
  w.setForeground(true);
  return w;
}

void main() {
  test('[BP-READ-001] opening a conversation clears its Home unread even when the user backs out before the receipt resolves', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    expect(w.section, 'home');
    expect(w.conversationReads.unread['c'], 1);
    c.pendingRead = Completer<dynamic>();
    final open = w.selectChannel(w.channels.single);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    // Source clears the local unread on open, before any network round trip.
    expect(w.conversationReads.unread['c'], 0);
    expect(c.calls, contains('POST:/channels/c/read'));
    // Back to Home while the receipt is still in flight.
    w.setSection('home');
    c.pendingRead!.complete({'maxReadSeq': 1, 'readStateVersion': 1});
    await open;
    await Future<void>.delayed(Duration.zero);
    expect(w.section, 'home');
    expect(w.conversationReads.unread['c'] ?? 0, 0);
  });

  test('opening a conversation clears its mention marker with the count (Web clearUnread)', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    w.conversationReads.mentions = {'c'};
    c.pendingRead = Completer<dynamic>();
    final open = w.selectChannel(w.channels.single);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(w.conversationReads.unread['c'], 0);
    expect(w.conversationReads.mentions, isNot(contains('c')));
    c.pendingRead!.complete({'maxReadSeq': 1, 'readStateVersion': 1});
    await open;
  });

  test('a successful receipt for a conversation the user already left clears the stale unread', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.selectChannel(w.channels.single);
    expect(w.conversationReads.unread['c'], 0);
    // The member marks it unread, then a read is in flight when they leave.
    w.conversationReads.unread = {'c': 1};
    expect(w.conversationReads.unread['c'], 1);
    c.pendingRead = Completer<dynamic>();
    final read = w.markRead('c');
    await Future<void>.delayed(Duration.zero);
    w.setSection('home');
    c.pendingRead!.complete({'maxReadSeq': 1, 'readStateVersion': 2});
    await read;
    expect(w.conversationReads.unread['c'], 0);
  });

  test('a stale receipt never erases messages that arrived after it', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.selectChannel(w.channels.single);
    c.pendingRead = Completer<dynamic>();
    final read = w.markRead('c');
    await Future<void>.delayed(Duration.zero);
    w.setSection('home');
    c.serverUnread = 1;
    c.stream.add(RaftEvent('message:new', _Client.message('newer', 5)));
    await Future<void>.delayed(Duration.zero);
    expect(w.conversationReads.unread['c'], 1);
    c.pendingRead!.complete({'maxReadSeq': 1, 'readStateVersion': 3});
    await read;
    await Future<void>.delayed(Duration.zero);
    expect(w.conversationReads.unread['c'], 1);
  });

  test('[BP-READ-054] returning to the foreground with the conversation open sends the read', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    w.setForeground(false);
    c.pageRows = [...c.pageRows, _Client.message('later', 2)];
    c.stream.add(RaftEvent('message:new', _Client.message('later', 2)));
    await Future<void>.delayed(Duration.zero);
    // Backgrounded: counted, not read.
    expect(c.reads, before);
    expect(w.conversationReads.unread['c'], 1);
    w.setForeground(true);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before + 1);
    expect(w.conversationReads.unread['c'], 0);
  });

  test('[BP-READ-015] phone: a live append at the bottom is read with no pointer activity (owner decision 2026-10-12)', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    RaftUserActivity.forget();
    expect(RaftUserActivity.recent, false);
    c.stream.add(RaftEvent('message:new', _Client.message('live', 2)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before + 1);
    expect(w.conversationReads.unread['c'] ?? 0, 0);
  });

  test('[BP-READ-016] phone: a live append while scrolled above the bottom stays unread', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    RaftUserActivity.forget();
    w.conversationReads.setTimelineAtBottom('c', false);
    c.stream.add(RaftEvent('message:new', _Client.message('live', 2)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before);
    expect(w.conversationReads.unread['c'], 1);
  });

  test('desktop: a live append without recent activity stays unread', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final c = _Client();
    final w = WorkspaceController(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.bootstrap();
    w.setForeground(true);
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    RaftUserActivity.forget();
    c.stream.add(RaftEvent('message:new', _Client.message('live', 2)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before);
    expect(w.conversationReads.unread['c'], 1);
    // With recent activity the same arrival is read.
    RaftUserActivity.mark();
    c.stream.add(RaftEvent('message:new', _Client.message('live2', 3)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before + 1);
  });

  test('[BP-READ-016] desktop: a live append while scrolled above the bottom stays unread even with recent activity', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final c = _Client();
    final w = WorkspaceController(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.bootstrap();
    w.setForeground(true);
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    w.conversationReads.setTimelineAtBottom('c', false);
    RaftUserActivity.mark();
    c.stream.add(RaftEvent('message:new', _Client.message('live', 2)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before);
    expect(w.conversationReads.unread['c'], 1);
    // Back at the latest end the same arrival is read.
    w.conversationReads.setTimelineAtBottom('c', true);
    RaftUserActivity.mark();
    c.stream.add(RaftEvent('message:new', _Client.message('live2', 3)));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(c.reads, before + 1);
  });

  test('[BP-READ-024] a gap fill while scrolled above the bottom counts the arrivals instead of reading them', () async {
    final c = _Client();
    final w = WorkspaceController(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.bootstrap();
    w.setForeground(true);
    await w.selectChannel(w.channels.single);
    final before = c.reads;
    w.conversationReads.setTimelineAtBottom('c', false);
    c.syncRows = [_Client.message('gap1', 2), _Client.message('gap2', 3)];
    await w.messageDomain.navigation.syncVisibleScopes();
    await Future<void>.delayed(Duration.zero);
    expect(
      w.messageDomain.messages.map((m) => m.id),
      containsAll(['gap1', 'gap2']),
    );
    expect(c.reads, before, reason: 'the reader never reached these rows');
    expect(w.conversationReads.unread['c'], 2);
  });

  test(
    '[BP-READ-024] a gap fill at the latest end reads the arrivals',
    () async {
      final c = _Client();
      final w = WorkspaceController(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      await w.bootstrap();
      w.setForeground(true);
      await w.selectChannel(w.channels.single);
      final before = c.reads;
      c.syncRows = [_Client.message('gap1', 2)];
      await w.messageDomain.navigation.syncVisibleScopes();
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(c.reads, before + 1);
      expect(w.conversationReads.unread['c'] ?? 0, 0);
    },
  );

  // THE unread rule (packages/server/src/services/inboxUnreadEligibility.ts,
  // `inboxRowMessageCountsUnreadSql`) and its pure copy `countsForViewer`
  // (packages/shared/src/activityUnreadPredicate.ts) decide what the server
  // counts. `/channels/unread` answers by that rule, so a local +1 the rule
  // excludes is a count no refresh will ever confirm.
  const uncounted = <String, Map<String, dynamic>>{
    'a system line the reader caused (predicate_channel_own_caused_system)': {
      'messageType': 'system',
      'systemSubtype': 'channel.member_joined',
      'causalActorType': 'user',
      'causalActorId': 'alice',
    },
    'a noise subtype (predicate_channel_uncounted_subtype)': {
      'messageType': 'system',
      'systemSubtype': 'task.deleted_summary',
      'causalActorType': 'user',
      'causalActorId': 'bob',
    },
    'an agents-only subtype (predicate_channel_agent_only_line)': {
      'messageType': 'system',
      'systemSubtype': 'agent.server_role_hint',
      'causalActorType': 'agent',
      'causalActorId': 'helper',
    },
    'a history-only notice (predicate_channel_history_only_notice)': {
      'messageType': 'system',
      'systemSubtype': 'channel.human_membership',
      'causalActorType': 'user',
      'causalActorId': 'bob',
      'countsUnread': false,
    },
    'a line quiet for people (step 2c)': {
      'messageType': 'system',
      'systemSubtype': 'task.status_changed',
      'causalActorType': 'user',
      'causalActorId': 'bob',
      'quietForPeople': true,
    },
  };

  Map<String, dynamic> systemLine(String id, int seq, Map<String, dynamic> p) =>
      {..._Client.message(id, seq), 'senderId': 'system', ...p};

  test(
    'the sidebar count never counts a system line the server does not count',
    () async {
      final c = _Client();
      final w = await _mobile(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      // Nothing is open, so a live arrival counts where it lands.
      expect(w.section, 'home');
      expect(w.conversationReads.unread['c'], 1);
      var seq = 2;
      for (final line in uncounted.entries) {
        c.stream.add(
          RaftEvent('message:new', systemLine('s$seq', seq, line.value)),
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
        expect(
          w.conversationReads.unread['c'],
          1,
          reason: 'the server never counts ${line.key}',
        );
        seq++;
      }
      // Not every system line is noise: "bob joined the channel" is one unread
      // for everybody but bob (inboxUnreadEligibility.ts:11-13).
      c.stream.add(
        RaftEvent(
          'message:new',
          systemLine('joined', seq, {
            'messageType': 'system',
            'systemSubtype': 'channel.member_joined',
            'causalActorType': 'user',
            'causalActorId': 'bob',
          }),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 2);
    },
  );

  test('a notice that mentions the reader lights the sidebar @ without counting', () async {
    final c = _Client();
    final w = await _mobile(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    expect(w.conversationReads.unread['c'], 1);
    expect(w.conversationReads.mentions, isNot(contains('c')));
    // predicate_channel_history_only_mentioning_viewer: a history-only
    // notice's subject gets it as a personal mention. The server keeps the two
    // rules apart (inboxRowMessageCountsUnreadSql has no mention arm,
    // inboxPersonalMentionSql has no exclusions), so the @ lights and the
    // count stays.
    c.stream.add(
      RaftEvent(
        'message:new',
        systemLine('notice', 2, {
          'messageType': 'system',
          'systemSubtype': 'channel.human_membership',
          'causalActorType': 'user',
          'causalActorId': 'bob',
          'countsUnread': false,
          'mentions': [
            {'type': 'user', 'id': 'alice'},
          ],
        }),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(w.conversationReads.unread['c'], 1);
    expect(w.conversationReads.mentions, contains('c'));
  });

  test('projecting the loaded window does not bring back a system line the server does not count', () async {
    final c = _Client();
    final w = WorkspaceController(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.bootstrap();
    w.setForeground(true);
    await w.selectChannel(w.channels.single);
    expect(w.conversationReads.unread['c'], 0);
    // Scrolled above the latest end, so the arrival is not read on screen.
    w.conversationReads.setTimelineAtBottom('c', false);
    c.stream.add(
      RaftEvent(
        'message:new',
        systemLine('left', 2, {
          'messageType': 'system',
          'systemSubtype': 'channel.member_joined',
          'causalActorType': 'user',
          'causalActorId': 'alice',
        }),
      ),
    );
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
    expect(w.conversationReads.unread['c'], 0);
    // A read accepted from another device projects the loaded window
    // (workspace_session_read_events.dart). It reads the same rows by the same
    // rule, so it must not count what the arrival did not.
    w.conversationReads.projectReadState('c');
    expect(
      w.conversationReads.unread['c'],
      0,
      reason: 'the projection and the arrival answer to one rule',
    );
  });

  for (final (name, hasActivity, liveAfterSummary, readSeq, expected) in [
    ('keeps the missing served activity', false, false, 1, 2),
    (
      'keeps the missing served activity after a newer live row',
      false,
      true,
      1,
      2,
    ),
    ('uses an exact loaded match', true, true, 1, 1),
    ('accepts a cursor through the missing activity', false, true, 5, 0),
  ]) {
    test('loaded read projection $name', () async {
      final c = _Client();
      final w = await _mobile(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      await w.selectChannel(w.channels.single);
      w.conversationReads.setTimelineAtBottom('c', false);
      if (hasActivity) {
        c.stream.add(RaftEvent('message:new', _Client.message('m5', 5)));
      }
      final own = RaftEvent('message:new', {
        ..._Client.message('m8', 8),
        'senderId': 'alice',
      });
      if (!liveAfterSummary) {
        c.stream.add(own);
        await Future<void>.delayed(Duration.zero);
      }

      c.serverUnreadSummary = {
        'unreadCount': 2,
        'hasMention': true,
        'readState': {
          'kind': 'present',
          'readStateVersion': 2,
          'maxReadSeq': '1',
          'latestActivity': {'messageId': 'm5', 'seq': '5'},
        },
      };
      await w.refreshUnread();
      if (liveAfterSummary) c.stream.add(own);
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 2);
      expect(w.conversationReads.mentions.contains('c'), isTrue);
      final loadedIds = w.messageDomain.ledger
          .messages('c')
          .map((row) => row['id']);
      expect(loadedIds, contains('m8'));
      expect(loadedIds.contains('m5'), hasActivity);

      c.stream.add(
        RaftEvent('read_state:updated', {
          'serverId': 's',
          'scopeId': 'c',
          'maxReadSeq': readSeq,
          'readStateVersion': 3,
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], expected);
      expect(w.conversationReads.mentions.contains('c'), expected == 2);
    });
  }

  for (final missingProof in [
    'unknown activity',
    'legacy count',
    'live gap',
    'newer detail',
  ]) {
    test('loaded read retains unread across $missingProof', () async {
      final c = _Client();
      final w = await _mobile(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      await w.selectChannel(w.channels.single);
      w.conversationReads.setTimelineAtBottom('c', false);
      final legacy = missingProof == 'legacy count';
      final gap = missingProof == 'live gap';
      final detail = missingProof == 'newer detail';
      // Observe a server count after the open-time local hold has elapsed.
      w.conversationReads.queue.forgetSuppression('c');
      c.serverUnread = 3;
      if (!legacy) {
        c.serverUnreadSummary = {
          'unreadCount': 3,
          'hasMention': true,
          'readState': {
            'kind': 'present',
            'readStateVersion': 2,
            'maxReadSeq': '1',
            if (missingProof != 'unknown activity')
              'latestActivity': {'messageId': 'm5', 'seq': '5'},
          },
        };
      }
      await w.refreshUnread();
      c.failGapRead = gap;
      final tail = gap ? _Client.message('m5', 5) : _Client.message('m8', 8);
      c.stream.add(
        RaftEvent('message:new', {...tail, if (!gap) 'senderId': 'alice'}),
      );
      await Future<void>.delayed(Duration.zero);
      await Future<void>.delayed(Duration.zero);
      expect(LiveGapFill.of(w.messageDomain.ledger).owes('c'), gap);
      expect(w.conversationReads.unread['c'], gap ? 4 : 3);
      expect(w.conversationReads.mentions.contains('c'), !legacy);

      if (detail) {
        c.detailReadState = {
          'kind': 'present',
          'maxReadSeq': '5',
          'readStateVersion': 3,
          'latestActivity': {'messageId': 'm7', 'seq': '7'},
        };
        await w.refreshChannel('c');
      } else {
        c.stream.add(
          const RaftEvent('read_state:updated', {
            'serverId': 's',
            'scopeId': 'c',
            'maxReadSeq': 1,
            'readStateVersion': 3,
          }),
        );
      }
      await Future<void>.delayed(Duration.zero);
      expect(w.readState.state('s', 'alice', 'c')?['readStateVersion'], 3);
      expect(w.conversationReads.unread['c'], gap ? 4 : 3);
      expect(w.conversationReads.mentions.contains('c'), !legacy);
    });
  }

  test(
    'a read from another device keeps the @ of a notice it did not cover',
    () async {
      final c = _Client();
      final w = WorkspaceController(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      await w.bootstrap();
      w.setForeground(true);
      await w.selectChannel(w.channels.single);
      w.conversationReads.setTimelineAtBottom('c', false);
      // One ordinary unread, then a notice the server does not count that
      // names her.
      c.stream.add(
        RaftEvent('message:new', {
          ..._Client.message('m2', 2),
          'senderId': 'bob',
        }),
      );
      await Future<void>.delayed(Duration.zero);
      c.stream.add(
        RaftEvent(
          'message:new',
          systemLine('notice', 3, {
            'messageType': 'system',
            'systemSubtype': 'channel.human_membership',
            'causalActorType': 'user',
            'causalActorId': 'bob',
            'countsUnread': false,
            'mentions': [
              {'type': 'user', 'id': 'alice'},
            ],
          }),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 1);
      expect(w.conversationReads.mentions, contains('c'));
      // She reads through m2 elsewhere. The notice is still above her cursor,
      // and the server's @ rule is not the count's: `inboxPersonalMentionSql`
      // takes the cursor and nothing else, so the @ stays lit.
      c.stream.add(
        const RaftEvent('read_state:updated', {
          'serverId': 's',
          'scopeId': 'c',
          'maxReadSeq': 2,
          'readStateVersion': 2,
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 0);
      expect(
        w.conversationReads.mentions,
        contains('c'),
        reason: 'the notice she has not reached still names her',
      );
      // Then she reads the notice too: the count was already 0, and the @
      // must still go out with the mention it stood for.
      c.stream.add(
        const RaftEvent('read_state:updated', {
          'serverId': 's',
          'scopeId': 'c',
          'maxReadSeq': 3,
          'readStateVersion': 3,
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 0);
      expect(
        w.conversationReads.mentions,
        isNot(contains('c')),
        reason: 'nothing above her cursor names her any more',
      );
    },
  );

  test(
    'a read past the only mention puts out the @ while later unread remains',
    () async {
      final c = _Client();
      final w = WorkspaceController(c);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      await w.bootstrap();
      w.setForeground(true);
      await w.selectChannel(w.channels.single);
      w.conversationReads.setTimelineAtBottom('c', false);
      // A message that names her, then one that does not.
      c.stream.add(
        RaftEvent('message:new', {
          ..._Client.message('m2', 2),
          'senderId': 'bob',
          'mentions': [
            {'type': 'user', 'id': 'alice'},
          ],
        }),
      );
      await Future<void>.delayed(Duration.zero);
      c.stream.add(
        RaftEvent('message:new', {
          ..._Client.message('m3', 3),
          'senderId': 'bob',
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 2);
      expect(w.conversationReads.mentions, contains('c'));
      // She reads the mention elsewhere; m3 is still unread. Web's
      // `loadedReadStateProjection` answers the @ over the messages above the
      // cursor alone, so with none of them naming her the @ goes out.
      c.stream.add(
        const RaftEvent('read_state:updated', {
          'serverId': 's',
          'scopeId': 'c',
          'maxReadSeq': 2,
          'readStateVersion': 2,
        }),
      );
      await Future<void>.delayed(Duration.zero);
      expect(w.conversationReads.unread['c'], 1);
      expect(w.conversationReads.mentions, isNot(contains('c')));
    },
  );

  test('[BP-READ-078] a gap sync page takes numeric and decimal-string seq alike (v1.21.2 leaked strings from /messages/sync)', () async {
    final c = _Client();
    final w = WorkspaceController(c);
    addTearDown(() async {
      w.dispose();
      await c.stream.close();
    });
    await w.bootstrap();
    w.setForeground(true);
    await w.selectChannel(w.channels.single);
    c.syncRows = [
      {..._Client.message('as-string', 2), 'seq': '2'},
      {..._Client.message('as-number', 3), 'seq': 3},
    ];
    await w.messageDomain.navigation.syncVisibleScopes();
    await Future<void>.delayed(Duration.zero);
    expect(w.messageDomain.messages.map((m) => m.id), [
      'm',
      'as-string',
      'as-number',
    ]);
    expect(w.messageDomain.ledger.watermark, BigInt.from(3));
  });

  testWidgets(
    'phone timeline reports its bottom edge; live append reads only at the bottom',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = _Client();
      final w = WorkspaceController(c, mobileNavigation: true);
      addTearDown(() async {
        w.dispose();
        await c.stream.close();
      });
      w.server = RaftRecord({'id': 's', 'role': 'owner'});
      w.channel = RaftChannel({'id': 'c', 'name': 'design', 'joined': true});
      w.channels = [w.channel!];
      w.setForeground(true);
      w.messageDomain.ledger.switchServer('s');
      final rows = [
        for (final r in contextRows('row', count: 60)) {...r, 'channelId': 'c'},
      ];
      w.messageDomain.ledger.ingest(
        rows,
        expectedGeneration: w.messageDomain.ledger.generation,
      );
      w.messageDomain.visibleIds['c'] = rows
          .map((r) => r['id'] as String)
          .toSet();
      await tester.pumpWidget(
        MaterialApp(
          theme: raftTheme(),
          home: Scaffold(body: RaftChatView(controller: w)),
        ),
      );
      await tester.pumpAndSettle();
      final dynamic state = tester.state(find.byType(RaftChatView));
      final ScrollController viewport = state.viewport;
      RaftUserActivity.forget();
      Future<void> arrive(String id, int seq) => tester.runAsync(() async {
        c.stream.add(
          RaftEvent('message:new', {
            ..._Client.message(id, seq),
            'senderId': 'bob',
          }),
        );
        await Future<void>.delayed(Duration.zero);
        await Future<void>.delayed(Duration.zero);
      });
      await arrive('at-bottom', 998);
      await tester.pump();
      expect(c.reads, 1);
      expect(w.conversationReads.unread['c'] ?? 0, 0);
      viewport.jumpTo(viewport.offset - 2400);
      await tester.pumpAndSettle();
      expect(state.atBottom, false);
      await arrive('above', 999);
      await tester.pump();
      expect(c.reads, 1);
      expect(w.conversationReads.unread['c'], 1);
      viewport.jumpTo(viewport.position.maxScrollExtent);
      await tester.pumpAndSettle();
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      expect(c.reads, 2);
      expect(w.conversationReads.unread['c'], 0);
      await tester.pumpWidget(const SizedBox());
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );

  for (final (dark) in [(false)]) {
    testWidgets(
      '${dark ? 'dark' : 'light'} live message while scrolled up stays unread; scrolling to the bottom reads it',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final c = _Client();
        final w = WorkspaceController(c);
        addTearDown(() async {
          w.dispose();
          await c.stream.close();
        });
        w.server = RaftRecord({'id': 's', 'role': 'owner'});
        w.channel = RaftChannel({'id': 'c', 'name': 'design', 'joined': true});
        w.channels = [w.channel!];
        w.setForeground(true);
        w.messageDomain.ledger.switchServer('s');
        final rows = [
          for (final r in contextRows('row', count: 60))
            {...r, 'channelId': 'c'},
        ];
        w.messageDomain.ledger.ingest(
          rows,
          expectedGeneration: w.messageDomain.ledger.generation,
        );
        w.messageDomain.visibleIds['c'] = rows
            .map((r) => r['id'] as String)
            .toSet();
        await tester.pumpWidget(
          MaterialApp(
            theme: raftTheme(dark: dark),
            home: Scaffold(body: RaftChatView(controller: w)),
          ),
        );
        await tester.pumpAndSettle();
        final dynamic state = tester.state(find.byType(RaftChatView));
        final ScrollController viewport = state.viewport;
        viewport.jumpTo(viewport.offset - 2400);
        await tester.pumpAndSettle();
        expect(state.atBottom, false);
        // Idle user: the live arrival counts instead of reading.
        RaftUserActivity.forget();
        await tester.runAsync(() async {
          c.stream.add(
            RaftEvent('message:new', {
              ..._Client.message('live', 999),
              'senderId': 'bob',
            }),
          );
          await Future<void>.delayed(Duration.zero);
        });
        await tester.pump();
        expect(w.conversationReads.unread['c'], 1);
        expect(c.reads, 0);
        // Back to the latest end.
        viewport.jumpTo(viewport.position.maxScrollExtent);
        await tester.pump();
        await tester.runAsync(() => Future<void>.delayed(Duration.zero));
        await tester.pumpAndSettle();
        expect(state.atBottom, true);
        expect(c.reads, 1);
        expect(w.conversationReads.unread['c'], 0);
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
