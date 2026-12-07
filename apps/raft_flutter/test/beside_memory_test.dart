// The beside memory's record (Web 1.45 store/besideMemory.ts): what is kept,
// in which shape, and how much.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/beside_memory.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _store = BesideMemoryStore(
  origin: 'https://fixture.invalid',
  userId: 'alice',
  serverId: 's1',
);
final _key =
    '$besideMemoryStoragePrefix.${Uri.encodeComponent('https://fixture.invalid')}.alice.s1';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    DevicePreferences.adopt(await SharedPreferences.getInstance());
  });
  tearDown(DevicePreferences.reset);

  group('normalize', () {
    test('keeps only well-formed parts, a tab only with an agent', () {
      expect(
        BesideState.fromJson({
          'artifact': {'id': 'pt_a', 'version': 0},
          'profile': 'human:bob',
          'agentTab': 'activity',
          'front': 'thread',
        }),
        const BesideState(
          artifact: (id: 'pt_a', version: null),
          profile: 'human:bob',
          front: BesideKind.artifact,
        ),
      );
      expect(
        BesideState.fromJson({
          'artifact': {'id': 'bad id'},
          'profile': 'external:c1:m1',
        }),
        BesideState.empty,
      );
      expect(
        BesideState.fromJson({
          'profile': 'agent:a1',
          'agentTab': 'usage',
          'front': 'profile',
        }),
        const BesideState(
          profile: 'agent:a1',
          agentTab: 'usage',
          front: BesideKind.profile,
        ),
      );
    });
  });

  group('nextBesideState', () {
    const both = BesideState(
      artifact: (id: 'pt_a', version: 2),
      profile: 'agent:a1',
    );

    test('what just opened is in front', () {
      const artifactOnly = BesideState(artifact: (id: 'pt_a', version: 2));
      expect(nextBesideState(artifactOnly, both).front, BesideKind.profile);
      expect(
        nextBesideState(const BesideState(profile: 'agent:a1'), both).front,
        BesideKind.artifact,
      );
    });

    test('a new pinned version counts as opened', () {
      final before = both.withFront(BesideKind.profile);
      const after = BesideState(
        artifact: (id: 'pt_a', version: 3),
        profile: 'agent:a1',
      );
      expect(nextBesideState(before, after).front, BesideKind.artifact);
    });

    test('the front stays while it is open; a pick wins', () {
      final before = both.withFront(BesideKind.profile);
      expect(nextBesideState(before, both).front, BesideKind.profile);
      expect(
        nextBesideState(before, both, BesideKind.artifact).front,
        BesideKind.artifact,
      );
    });
  });

  group('planBesideRestore', () {
    const remembered = BesideState(
      artifact: (id: 'pt_a', version: 2),
      profile: 'agent:a1',
      agentTab: 'usage',
      front: BesideKind.profile,
    );

    test('nothing shown restores everything, the front as remembered', () {
      final plan = planBesideRestore(remembered, BesideState.empty);
      expect(plan.restore, remembered);
      expect(plan.front, BesideKind.profile);
    });

    test('what is shown wins and stays in front', () {
      final plan = planBesideRestore(
        remembered,
        const BesideState(artifact: (id: 'pt_b', version: null)),
      );
      expect(
        plan.restore,
        const BesideState(
          profile: 'agent:a1',
          agentTab: 'usage',
          front: BesideKind.profile,
        ),
      );
      expect(plan.front, BesideKind.artifact);
    });
  });

  group('store', () {
    test('one entry per person and server, versioned, with write times', () {
      _store.remember(
        'c1',
        const BesideState(
          artifact: (id: 'pt_a', version: 2),
          profile: 'agent:a1',
          agentTab: 'usage',
          front: BesideKind.profile,
        ),
        now: 5,
      );
      expect(jsonDecode(DevicePreferences.current!.getString(_key)!), {
        'v': 1,
        'conversations': {
          'c1': {
            'artifact': {'id': 'pt_a', 'version': 2},
            'profile': 'agent:a1',
            'agentTab': 'usage',
            'front': 'profile',
            'at': 5,
          },
        },
      });
      expect(
        const BesideMemoryStore(
          origin: 'https://fixture.invalid',
          userId: 'alice',
          serverId: 's2',
        ).recall('c1'),
        isNull,
      );
    });

    test('another version or unreadable data reads as nothing', () async {
      for (final raw in [
        '{"v":2,"conversations":{"c1":{"profile":"agent:a1"}}}',
        'not json',
        '{"v":1,"conversations":[]}',
      ]) {
        await DevicePreferences.current!.setString(_key, raw);
        expect(_store.recall('c1'), isNull, reason: raw);
      }
    });

    test('nothing open removes the conversation, then the key', () {
      _store.remember('c1', const BesideState(profile: 'agent:a1'));
      _store.remember('c1', BesideState.empty);
      expect(DevicePreferences.current!.containsKey(_key), isFalse);
    });

    test('an origin with a trailing slash is the same account (the key the '
        'sign-out sweep removes)', () {
      const BesideMemoryStore(
        origin: 'https://fixture.invalid/',
        userId: 'alice',
        serverId: 's1',
      ).remember('c1', const BesideState(profile: 'agent:a1'));
      expect(DevicePreferences.current!.containsKey(_key), isTrue);
      expect(_store.recall('c1')?.profile, 'agent:a1');
    });

    test('keeps the 200 most recently written conversations', () {
      for (var i = 0; i <= besideMemoryMaxConversations; i++) {
        _store.remember('c$i', const BesideState(profile: 'agent:a1'), now: i);
      }
      expect(_store.recall('c0'), isNull);
      expect(_store.recall('c1'), isNotNull);
      expect(_store.recall('c$besideMemoryMaxConversations'), isNotNull);
      final stored =
          jsonDecode(DevicePreferences.current!.getString(_key)!) as Map;
      expect(
        (stored['conversations'] as Map).length,
        besideMemoryMaxConversations,
      );
    });
  });
}
