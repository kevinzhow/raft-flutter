import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/artifacts/artifact_models.dart';
import 'package:raft_flutter/features/artifacts/artifact_presence.dart';

// `artifactPresenceModel`, rule for rule against Web
// `packages/web/src/apps/artifacts/artifactPresenceModel.ts`:
//
//  - each person counts once, by their read position;
//  - the route leaves the reader out, so the reader is added here, here now,
//    as `self`;
//  - "updated since" is always measured against the latest version, never the
//    one on screen;
//  - on an older version only `ownRead` says how far the reader got, and
//    without it they are in neither count;
//  - here now first, then who has read it, the most recent first.

void main() {
  ArtifactActor actor(String id, {String type = 'user', String? gone}) =>
      ArtifactActor(
        type: type,
        id: id,
        name: id,
        displayName: id.toUpperCase(),
        gone: gone,
      );

  ArtifactPresence? read(Map<String, Object?> json) =>
      ArtifactPresence.fromJson(json);

  Map<String, Object?> wire(
    String id, {
    String type = 'user',
    String? at,
    String? state,
  }) => {
    'actor': {
      'type': type,
      'id': id,
      'name': id,
      'displayName': id.toUpperCase(),
      'avatarUrl': null,
    },
    'at': ?at,
    'state': ?state,
    'path': null,
    'since': '2026-11-20T09:00:00.000Z',
  };

  test('nothing but a map answers nothing', () {
    expect(read(const {}), isNotNull);
    expect(ArtifactPresence.fromJson(null), isNull);
    expect(ArtifactPresence.fromJson('presence'), isNull);
    final empty = read(const {})!;
    expect(empty.viewing, isEmpty);
    expect(empty.readCurrentVersion, isEmpty);
    expect(empty.ownReadVersion, isNull);
  });

  test('an actor with no id is left out: it can be neither counted once nor '
      'opened', () {
    final answer = read({
      'viewing': [
        {
          'actor': const {'type': 'user', 'name': 'nobody'},
          'state': 'viewing',
        },
        wire('u2', state: 'viewing'),
      ],
    })!;
    expect(answer.viewing.map((v) => v.actor.id), ['u2']);
  });

  test('an agent reading and writing keeps its state; anything else is '
      'viewing', () {
    final answer = read({
      'viewing': [
        wire('a1', type: 'agent', state: 'reading'),
        wire('a2', type: 'agent', state: 'writing'),
        wire('u2', state: 'nonsense'),
      ],
    })!;
    expect(answer.viewing.map((v) => v.state), [
      ArtifactHereState.reading,
      ArtifactHereState.writing,
      ArtifactHereState.viewing,
    ]);
  });

  test('one person counted once, by their read position', () {
    final answer = read({
      'readCurrentVersion': [wire('u2', at: '2026-11-20T09:00:00.000Z')],
      // The same person again, behind: the first position wins.
      'readOtherVersion': [wire('u2', at: '2026-11-19T09:00:00.000Z')],
    })!;
    final model = artifactPresenceModel(answer);
    expect(model.rows.length, 1);
    expect(model.rows.single.updatedSince, isFalse);
    expect(model.seenLatest, 1);
    expect(model.notSeenLatest, 0);
  });

  test('here now wins over a read position, and keeps its "updated since"', () {
    final answer = read({
      'viewing': [wire('u2', state: 'viewing')],
      'readOtherVersion': [wire('u2', at: '2026-11-19T09:00:00.000Z')],
    })!;
    final model = artifactPresenceModel(answer);
    expect(model.rows.length, 1, reason: 'not once here and once read');
    expect(model.here.single.here, ArtifactHereState.viewing);
    expect(model.here.single.updatedSince, isTrue);
    expect(model.notSeenLatest, 1);
  });

  test('the reader is added here now as self, and the route\'s own entry for '
      'them is dropped', () {
    final answer = read({
      'viewing': [wire('u1', state: 'viewing'), wire('u2', state: 'viewing')],
      'readCurrentVersion': [wire('u1', at: '2026-11-20T09:00:00.000Z')],
    })!;
    final model = artifactPresenceModel(
      answer,
      viewer: actor('u1'),
      shownVersion: 3,
      latestVersion: 3,
    );
    expect(model.here.map((r) => r.actor.id), ['u2', 'u1']);
    expect(model.here.last.self, isTrue, reason: 'the reader comes last');
    expect(model.othersHereNow, 1);
    expect(model.seenLatest, 1, reason: 'the reader is on the latest');
    expect(model.notSeenLatest, 0);
  });

  test('alone, nobody but the reader is in the list', () {
    final model = artifactPresenceModel(
      read(const {})!,
      viewer: actor('u1'),
      shownVersion: 2,
      latestVersion: 2,
    );
    expect(model.rows.length, 1);
    expect(model.someoneElse, isFalse);
    expect(model.othersHereNow, 0);
  });

  test('"updated since" is measured against the latest version, not the one '
      'on screen', () {
    final answer = read({
      'readOtherVersion': [wire('u2', at: '2026-11-19T09:00:00.000Z')],
      'ownRead': const {'version': 4, 'at': '2026-11-20T09:00:00.000Z'},
    })!;
    // The reader is looking at v2 of 4, and has read up to v4 themselves.
    final model = artifactPresenceModel(
      answer,
      viewer: actor('u1'),
      shownVersion: 2,
      latestVersion: 4,
    );
    expect(
      model.here.single.updatedSince,
      isFalse,
      reason: 'their own position is the latest, though they show an older one',
    );
    expect(
      model.rows.last.updatedSince,
      isTrue,
      reason: 'u2 stopped before the latest, whatever is on screen',
    );
    expect(model.seenLatest, 1);
    expect(model.notSeenLatest, 1);
  });

  test('an older version with no ownRead leaves the reader out of both '
      'counts', () {
    final answer = read({
      'readCurrentVersion': [wire('u2', at: '2026-11-20T09:00:00.000Z')],
    })!;
    final model = artifactPresenceModel(
      answer,
      viewer: actor('u1'),
      shownVersion: 1,
      latestVersion: 3,
    );
    expect(model.seenLatest, 1, reason: 'u2 only');
    expect(model.notSeenLatest, 0);
    expect(model.here.single.self, isTrue);
    expect(
      model.here.single.updatedSince,
      isFalse,
      reason: 'unknown is not "behind"',
    );
  });

  test('who has read it comes after here now, the most recent first', () {
    final answer = read({
      'viewing': [wire('u4', state: 'viewing')],
      'readCurrentVersion': [
        wire('u2', at: '2026-11-18T09:00:00.000Z'),
        wire('u3', at: '2026-11-20T09:00:00.000Z'),
      ],
    })!;
    final model = artifactPresenceModel(answer);
    expect(model.rows.map((r) => r.actor.id), ['u4', 'u3', 'u2']);
    expect(model.rows.first.here, ArtifactHereState.viewing);
    expect(model.rows.last.here, isNull);
  });

  test('a reader outside a viewer is added to nothing', () {
    final answer = read({
      'viewing': [wire('u2', state: 'viewing')],
      'ownRead': const {'version': 1, 'at': '2026-11-20T09:00:00.000Z'},
    })!;
    final model = artifactPresenceModel(answer);
    expect(model.here.every((r) => !r.self), isTrue);
    expect(model.seenLatest, 0);
    expect(model.notSeenLatest, 0, reason: 'ownRead is nobody\'s without one');
  });

  test('a person and an agent of the same id are two people', () {
    final answer = read({
      'viewing': [
        wire('x', state: 'viewing'),
        wire('x', type: 'agent', state: 'writing'),
      ],
    })!;
    expect(artifactPresenceModel(answer).here.length, 2);
  });
}
