import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/device_preferences.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/artifacts/artifact_recent.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/artifact_fake_client.dart';

// The Artifacts a person opened lately beside each conversation
// (Web `artifactRecentStore.ts`), in this app's per-device store. The rules
// this pins, each one Web's:
//
//  - at most five per conversation, most recently opened first, one row per
//    Artifact; opening one again moves it to the front with its new title and
//    version;
//  - the `{v: 1, conversations}` envelope: another `v` reads as nothing;
//  - per entry and not per blob: a bad id, version or opening drops that
//    entry, and a conversation keeps its good rows;
//  - an unchanged list is not written (`sameItems`), so re-opening the same
//    Artifact does not move that conversation up the 200-entry cap;
//  - the key is nullable, and null is neither a read nor a write.

void main() {
  const other = 'pt_1f0c2a6e-5f2f-4d0a-9b3a-2c7c1d8e4f55';
  const third = 'pt_2a7b3c4d-5e6f-4071-8293-a4b5c6d7e8f9';
  late ArtifactFakeClient client;
  late WorkspaceController w;

  /// The one key this person and server read and write.
  String key() =>
      '$artifactRecentStoragePrefix'
      '${jsonEncode(const ["https://api.raft.build", "u1", "s1"])}';

  Future<void> prefs([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    addTearDown(DevicePreferences.reset);
    await DevicePreferences.load();
  }

  setUp(() {
    client = ArtifactFakeClient();
    w = WorkspaceController(client)
      ..server = RaftRecord({'id': 's1', 'role': 'owner', 'name': 'Dev'});
  });

  tearDown(() => w.dispose());

  ArtifactRecentEntry entry(
    String id, {
    String title = 'probe',
    int version = 1,
    required int openedAt,
  }) => ArtifactRecentEntry(
    id: id,
    title: title,
    version: version,
    openedAt: openedAt,
  );

  /// The stored blob, as a conversation id to its `at` and its entries.
  Map<String, Object?> stored() =>
      jsonDecode(DevicePreferences.current!.getString(key())!)
          as Map<String, Object?>;

  Map<String, Object?> conversationsOf(Map<String, Object?> blob) =>
      blob['conversations']! as Map<String, Object?>;

  /// One conversation's blob, written straight into the store.
  String blob(Map<String, Object?> conversations, {int version = 1}) =>
      jsonEncode({'v': version, 'conversations': conversations});

  Map<String, Object?> conversation(
    List<Map<String, Object?>> items, {
    int at = 1,
  }) => {'at': at, 'items': items};

  test(
    'most recently opened first, one row per Artifact, at most five',
    () async {
      await prefs();
      for (final (index, id) in const [
        artifactId,
        other,
        third,
        'pt_3b8c4d5e-6f70-4182-93a4-b5c6d7e8f901',
        'pt_4c9d5e6f-7081-4293-a4b5-c6d7e8f90123',
        'pt_5da6ef70-8192-43a4-b5c6-d7e8f9012345',
      ].indexed) {
        rememberArtifactRecent(
          w,
          'c1',
          entry(id, openedAt: 1000 + index),
          now: DateTime.fromMillisecondsSinceEpoch(2000 + index),
        );
      }

      final items = recallArtifactRecent(w, 'c1');
      expect(items.length, artifactRecentMax);
      expect(items.map((item) => item.openedAt), [
        1005,
        1004,
        1003,
        1002,
        1001,
      ], reason: 'the most recent five, newest first; the oldest fell off');
    },
  );

  test(
    'opening one again moves it to the front with its title and version',
    () async {
      await prefs();
      rememberArtifactRecent(w, 'c1', entry(artifactId, openedAt: 1000));
      rememberArtifactRecent(w, 'c1', entry(other, openedAt: 1001));
      rememberArtifactRecent(
        w,
        'c1',
        entry(artifactId, title: 'renamed', version: 4, openedAt: 1002),
      );

      final items = recallArtifactRecent(w, 'c1');
      expect(items.map((item) => item.id), [artifactId, other]);
      expect(items.first.title, 'renamed');
      expect(items.first.version, 4);
    },
  );

  test('each conversation keeps its own list', () async {
    await prefs();
    rememberArtifactRecent(w, 'c1', entry(artifactId, openedAt: 1000));
    rememberArtifactRecent(w, 'c2', entry(other, openedAt: 1001));

    expect(recallArtifactRecent(w, 'c1').single.id, artifactId);
    expect(recallArtifactRecent(w, 'c2').single.id, other);
    expect(recallArtifactRecent(w, 'c3'), isEmpty);
  });

  test('a blob of another version reads as nothing', () async {
    await prefs({
      key(): blob({
        'c1': conversation([entry(artifactId, openedAt: 1000).toJson()]),
      }, version: 2),
    });

    expect(recallArtifactRecent(w, 'c1'), isEmpty);
  });

  test('text that does not parse reads as nothing', () async {
    await prefs({key(): 'not json'});
    expect(recallArtifactRecent(w, 'c1'), isEmpty);
  });

  test('a bad entry among good ones drops only itself; a conversation whose '
      'every entry fails is dropped', () async {
    await prefs({
      key(): blob({
        'c1': conversation([
          {'id': 'not-an-artifact', 'title': 'x', 'version': 1, 'openedAt': 9},
          entry(artifactId, title: 'kept', openedAt: 1000).toJson(),
          {...entry(other, openedAt: 1001).toJson(), 'version': 0},
          {...entry(third, openedAt: 1002).toJson(), 'openedAt': 9e15},
        ]),
        'c2': conversation([
          {...entry(other, openedAt: 1000).toJson(), 'version': 1.5},
        ]),
      }),
    });

    final items = recallArtifactRecent(w, 'c1');
    expect(items.map((item) => item.title), ['kept']);
    expect(recallArtifactRecent(w, 'c2'), isEmpty);
  });

  test('a title is cut at 300 characters', () async {
    await prefs();
    rememberArtifactRecent(
      w,
      'c1',
      entry(artifactId, title: 'a' * 400, openedAt: 1000),
    );
    expect(recallArtifactRecent(w, 'c1').single.title.length, 300);
  });

  test('an unchanged list is not written, so its conversation does not move '
      'up the 200-entry cap', () async {
    final conversations = <String, Object?>{
      for (var i = 0; i < artifactRecentMaxConversations; i++)
        'c$i': conversation([
          entry(artifactId, openedAt: 1000).toJson(),
        ], at: 1000 + i),
    };
    await prefs({key(): blob(conversations)});

    // The same Artifact, the same title, version and opening: `sameItems`
    // suppresses the write, so `c0` keeps its old `at` and is the one the cap
    // drops when a new conversation arrives.
    rememberArtifactRecent(
      w,
      'c0',
      entry(artifactId, openedAt: 1000),
      now: DateTime.fromMillisecondsSinceEpoch(9000),
    );
    expect(
      (conversationsOf(stored())['c0']! as Map)['at'],
      1000,
      reason: 'nothing was written for c0',
    );

    rememberArtifactRecent(
      w,
      'fresh',
      entry(other, openedAt: 2000),
      now: DateTime.fromMillisecondsSinceEpoch(9001),
    );
    final kept = conversationsOf(stored());
    expect(kept.length, artifactRecentMaxConversations);
    expect(kept.containsKey('fresh'), isTrue);
    expect(
      kept.containsKey('c0'),
      isFalse,
      reason: 'the least recently written went first',
    );
  });

  test('a changed list does refresh its conversation, which then survives the '
      'cap', () async {
    final conversations = <String, Object?>{
      for (var i = 0; i < artifactRecentMaxConversations; i++)
        'c$i': conversation([
          entry(artifactId, openedAt: 1000).toJson(),
        ], at: 1000 + i),
    };
    await prefs({key(): blob(conversations)});

    rememberArtifactRecent(
      w,
      'c0',
      entry(artifactId, version: 7, openedAt: 1000),
      now: DateTime.fromMillisecondsSinceEpoch(9000),
    );
    rememberArtifactRecent(
      w,
      'fresh',
      entry(other, openedAt: 2000),
      now: DateTime.fromMillisecondsSinceEpoch(9001),
    );

    final kept = conversationsOf(stored());
    expect(kept.containsKey('c0'), isTrue);
    expect(kept.containsKey('c1'), isFalse);
  });

  test('no signed-in person, no server, and an id of the wrong shape are '
      'neither read nor written', () async {
    await prefs({
      key(): blob({
        'c1': conversation([entry(artifactId, openedAt: 1000).toJson()]),
      }),
    });
    expect(recallArtifactRecent(w, 'c1'), isNotEmpty);
    expect(
      recallArtifactRecent(w, 'c 1'),
      isEmpty,
      reason: 'a conversation id that is not Web\'s ID shape',
    );

    client.user = null;
    expect(recallArtifactRecent(w, 'c1'), isEmpty);
    rememberArtifactRecent(w, 'c1', entry(other, openedAt: 2000));
    client.user = RaftRecord({'id': 'u1'});
    expect(recallArtifactRecent(w, 'c1').map((item) => item.id), [
      artifactId,
    ], reason: 'the write with no key never happened');

    client.selectServer(null);
    expect(recallArtifactRecent(w, 'c1'), isEmpty);
  });

  test('no device store at all remembers nothing and reads nothing', () {
    DevicePreferences.reset();
    expect(recallArtifactRecent(w, 'c1'), isEmpty);
    rememberArtifactRecent(w, 'c1', entry(artifactId, openedAt: 1000));
    expect(recallArtifactRecent(w, 'c1'), isEmpty);
  });

  test('the conversation in this app\'s own words', () {
    expect(
      artifactRecentWhere(RaftChannel({'id': 'c1', 'name': 'design'})),
      '#design',
    );
    expect(
      artifactRecentWhere(
        RaftChannel({'id': 'd1', 'type': 'dm', 'peerDisplayName': 'Remy'}),
      ),
      'Remy',
    );
    expect(artifactRecentWhere(RaftChannel({'id': 'c2'})), '');
  });

  test('two entries or more make it a switcher (R5)', () {
    final one = [entry(artifactId, openedAt: 1000)];
    expect(ArtifactRecentShown.switchable(const []), isFalse);
    expect(ArtifactRecentShown.switchable(one), isFalse);
    expect(
      ArtifactRecentShown.switchable([...one, entry(other, openedAt: 1001)]),
      isTrue,
    );
  });
}
