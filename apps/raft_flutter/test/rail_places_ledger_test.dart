import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/rail_places.dart';
import 'package:raft_flutter/data/rail_places_ledger.dart';

// The list as the server confirmed it and as this client shows it while its
// writes are out (review #823 B3): each race as a script of events and what
// is shown, the version confirmed and the versions sent after it.

RailPlaceKey k(String wire) =>
    RailPlaceKey.parse(wire, RailPlacesList.desktop)!;

List<RailPlaceKey> ks(String wires) => [for (final w in wires.split(' ')) k(w)];

RailPlacesSnapshot list(String wires, int version) => RailPlacesSnapshot(
  serverId: 's1',
  places: [for (final key in ks(wires)) BuiltInRailPlace(key.builtIn!)],
  version: version,
  placeableApps: const [],
);

/// One step of a race on a ledger that read `chat activity tasks` at v1.
sealed class Step {
  const Step();
}

/// Queues a write of [wires] (as write number n, counting from 0).
class Write extends Step {
  const Write(this.wires, {this.at});
  final String wires;
  final int? at;
}

/// Write [n]'s turn comes: records the version it is sent at, or its result.
class Send extends Step {
  const Send(this.n);
  final int n;
}

class Saved extends Step {
  const Saved(this.n, this.wires, this.version);
  final int n;
  final String wires;
  final int version;
}

class Conflict extends Step {
  const Conflict(this.n, this.wires, this.version);
  final int n;
  final String wires;
  final int version;
}

class Failed extends Step {
  const Failed(this.n);
  final int n;
}

class Push extends Step {
  const Push(this.wires, this.version);
  final String wires;
  final int version;
}

class Read extends Step {
  const Read(this.wires, this.version);
  final String wires;
  final int version;
}

typedef Race = ({
  String name,
  List<Step> steps,
  String shown,
  int confirmed,
  List<Object> sent,
});

final races = <Race>[
  (
    name: 'one write: sent at the version read, its answer shown',
    steps: const [
      Write('tasks chat activity'),
      Send(0),
      Saved(0, 'tasks chat activity', 2),
    ],
    shown: 'tasks chat activity',
    confirmed: 2,
    sent: [1],
  ),
  (
    name: 'a queued write goes at the version the one before it left',
    steps: const [
      Write('chat activity'),
      Write('activity chat'),
      Send(0),
      Saved(0, 'chat activity', 2),
      Send(1),
      Saved(1, 'activity chat', 3),
    ],
    shown: 'activity chat',
    confirmed: 3,
    sent: [1, 2],
  ),
  (
    name: 'the first answer does not take back a newer write still out',
    steps: const [
      Write('chat activity'),
      Write('activity chat'),
      Send(0),
      Saved(0, 'chat activity', 2),
    ],
    shown: 'activity chat',
    confirmed: 2,
    sent: [1],
  ),
  (
    name: 'a write queued behind a 409 is not sent; the 409\'s list shows',
    steps: const [
      Write('chat activity'),
      Write('activity chat'),
      Send(0),
      Conflict(0, 'chat activity computers apps', 5),
      Send(1),
    ],
    shown: 'chat activity computers apps',
    confirmed: 5,
    sent: [1, RailPlacesSaveResult.conflict],
  ),
  (
    name: 'a failure shows the newest list the server sent',
    steps: const [
      Write('tasks chat activity'),
      Send(0),
      Push('chat activity members', 2),
      Failed(0),
    ],
    shown: 'chat activity members',
    confirmed: 2,
    sent: [1],
  ),
  (
    name: 'two failures: the server\'s list, the second unsent',
    steps: const [
      Write('chat activity'),
      Write('activity chat'),
      Send(0),
      Failed(0),
      Send(1),
    ],
    shown: 'chat activity tasks',
    confirmed: 1,
    sent: [1, RailPlacesSaveResult.failed],
  ),
  (
    name: 'a 409 older than a push does not take the version back',
    steps: const [
      Write('chat activity'),
      Send(0),
      Push('members chat activity', 6),
      Conflict(0, 'computers chat activity', 5),
    ],
    shown: 'members chat activity',
    confirmed: 6,
    sent: [1],
  ),
  (
    name: 'a push at the version shown leaves a write still out shown',
    steps: const [
      Write('tasks chat activity'),
      Send(0),
      Push('chat activity tasks', 1),
    ],
    shown: 'tasks chat activity',
    confirmed: 1,
    sent: [1],
  ),
  (
    name: 'an older read does not undo a newer write',
    steps: const [
      Write('activity chat'),
      Send(0),
      Saved(0, 'activity chat', 2),
      Read('chat activity tasks', 1),
    ],
    shown: 'activity chat',
    confirmed: 2,
    sent: [1],
  ),
  (
    name: 'a dialog saves at the version it opened at, past a push',
    steps: const [
      Push('members chat activity', 2),
      Write('tasks chat activity', at: 1),
      Send(0),
    ],
    shown: 'tasks chat activity',
    confirmed: 2,
    sent: [1],
  ),
  (
    name: 'after a break, a new write goes at the confirmed version',
    steps: const [
      Write('chat activity'),
      Send(0),
      Conflict(0, 'members chat activity', 4),
      Write('chat activity'),
      Send(1),
    ],
    shown: 'chat activity',
    confirmed: 4,
    sent: [1, 4],
  ),
];

void main() {
  for (final race in races) {
    test(race.name, () {
      final ledger = RailPlacesLedger()..read(list('chat activity tasks', 1));
      final writes = <RailPlacesWrite>[];
      final sent = <Object>[];
      for (final step in race.steps) {
        switch (step) {
          case Write(:final wires, :final at):
            writes.add(ledger.write(ks(wires), at: at)!);
          case Send(:final n):
            final send = ledger.send(writes[n]);
            sent.add(send.result ?? send.version!);
          case Saved(:final n, :final wires, :final version):
            ledger.saved(writes[n], list(wires, version));
          case Conflict(:final n, :final wires, :final version):
            ledger.conflicted(writes[n], list(wires, version));
          case Failed(:final n):
            ledger.failed(writes[n]);
          case Push(:final wires, :final version):
            ledger.pushed(list(wires, version).places, version);
          case Read(:final wires, :final version):
            ledger.read(list(wires, version));
        }
      }
      expect(
        [for (final p in ledger.shown!.places) p.key.wire].join(' '),
        race.shown,
      );
      expect(ledger.confirmed!.version, race.confirmed);
      expect(sent, race.sent);
    });
  }

  test('R2-B3: right after a 409, with writes from the broken chain still '
      'queued, an edit is based on the 409\'s version', () {
    final ledger = RailPlacesLedger()..read(list('chat activity tasks', 1));
    final first = ledger.write(ks('chat activity'))!;
    ledger.write(ks('activity chat'));
    ledger.send(first);
    ledger.conflicted(first, list('members chat activity', 5));
    expect(ledger.base, 5);
    // A push before that edit's turn: it still goes at 5 and meets a 409.
    final edit = ledger.write(ks('chat activity'), at: ledger.base)!;
    ledger.pushed(list('computers chat activity', 6).places, 6);
    expect(ledger.send(edit).version, 5);
  });
}
