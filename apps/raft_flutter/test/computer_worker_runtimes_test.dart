// W45-07-05 (Web 1.45 MachineWorkerRuntimesSection.tsx,
// machineWorkerRuntimes.ts, workerRuntimeRows.ts): the Computer page's
// "Runtimes for Workers", behind `worker_v1`, with one switch per runtime
// that saves at once, Owned/Public wording and Make it mine.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mobile_computer_navigation_test.dart'
    show computer, fixture, loadComputerPageFonts;

const _put = 'PUT /servers/a/machines/computer-a/worker-runtimes';

class _Runtimes {
  _Runtimes({
    Map<String, dynamic> extra = const {},
    this.flagOn = true,
    String role = 'owner',
  }) {
    machine = {
      ...computer,
      'runtimes': ['codex', 'claude'],
      'workerRuntimesTurnedOn': ['codex', 'gemini'],
      'canChangeWorkerRuntimes': true,
      'workerRuntimesChangeBy': 'owner_or_admin',
      'ownerUserId': 'alice',
      'owner': {'id': 'alice', 'name': 'alice', 'displayName': 'Alice'},
      ...extra,
    };
    f.servers[0]['role'] = role;
    f.overrides['POST /feature-flags/evaluate'] = (o) {
      evaluations.add(o.data as Map);
      return {
        'evaluations': [
          {'key': 'worker_v1', 'enabled': flagOn},
        ],
      };
    };
    f.overrides['GET /servers/a/machines'] = (_) => {
      'machines': [machine],
      'latestComputerVersion': '1.0.44',
    };
    f.overrides[_put] = (o) {
      final body = Map<String, dynamic>.from(o.data as Map);
      puts.add(body);
      if (refuse != null) {
        f.adapter.statuses[_put] = 403;
        return {'error': refuse, 'code': 'worker_runtimes_forbidden'};
      }
      f.adapter.statuses.remove(_put);
      machine = {...machine, 'workerRuntimesTurnedOn': body['runtimes']};
      return {'machine': machine};
    };
    f.overrides['PUT /servers/a/machines/computer-a/owner'] = (o) {
      owners.add(Map<String, dynamic>.from(o.data as Map));
      return {
        'machine': {
          ...machine,
          'ownerUserId': 'alice',
          'owner': {'id': 'alice', 'name': 'alice'},
        },
      };
    };
  }

  final f = fixture();
  final bool flagOn;
  late Map<String, dynamic> machine;
  final puts = <Map<String, dynamic>>[];
  final owners = <Map<String, dynamic>>[];
  final evaluations = <Map>[];
  int get workerAsks => evaluations
      .where((e) => (e['keys'] as List).contains('worker_v1'))
      .length;
  String? refuse;

  Future<void> open(WidgetTester t, {double width = 390}) async {
    await f.mount(
      t,
      'light',
      width,
      uri: Uri.parse('/s/alpha/computer/computer-a'),
    );
    addTearDown(() => f.close(t));
    await f.flush(t);
  }

  Finder get section => find.byKey(const ValueKey('computer-worker-runtimes'));
  Finder row(String id) => find.byKey(ValueKey('worker-runtime-row-$id'));
  Finder toggle(String id) => find.byKey(ValueKey('worker-runtime-switch-$id'));
  RaftSwitch switchOf(WidgetTester t, String id) =>
      t.widget<RaftSwitch>(toggle(id));
  Finder get changeBy =>
      find.byKey(const ValueKey('computer-worker-runtimes-change-by'));
  Finder get makeMine =>
      find.byKey(const ValueKey('computer-worker-runtimes-make-mine'));

  Future<void> see(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pump();
  }
}

void main() {
  testWidgets('worker_v1 off: no section', (t) async {
    final h = _Runtimes(flagOn: false);
    await h.open(t);
    expect(h.workerAsks, 1);
    expect(h.section, findsNothing);
  });

  testWidgets('a server that sends no list: no section, and the flag is not '
      'asked until the list arrives', (t) async {
    final h = _Runtimes(extra: {'workerRuntimesTurnedOn': null});
    await h.open(t);
    expect(h.section, findsNothing);
    expect(h.workerAsks, 0);

    h.machine = {
      ...h.machine,
      'workerRuntimesTurnedOn': ['codex'],
    };
    h.f.client.event('machine:updated', {
      'serverId': 'a',
      'machineId': 'computer-a',
    });
    await h.f.flush(t);
    await t.pump(const Duration(seconds: 1));
    await h.f.flush(t);
    expect(h.workerAsks, 1);
    await h.see(t, h.section);
    expect(h.switchOf(t, 'codex').value, isTrue);
  });

  testWidgets('lists the reported runtimes, then those turned on it no '
      'longer reports, each with its switch', (t) async {
    final h = _Runtimes();
    await h.open(t);
    await h.see(t, h.section);
    expect(find.text('Runtimes for Workers'), findsOneWidget);
    final tops = [
      for (final id in ['codex', 'claude', 'gemini'])
        t.getTopLeft(h.row(id)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(h.switchOf(t, 'codex').value, isTrue);
    expect(h.switchOf(t, 'claude').value, isFalse);
    expect(h.switchOf(t, 'gemini').value, isTrue);
    expect(
      find.descendant(
        of: h.changeBy,
        matching: find.textContaining('this Computer’s owner'),
      ),
      findsOneWidget,
    );
    expect(h.makeMine, findsNothing);
  });

  testWidgets('a switch saves the whole list at once', (t) async {
    final h = _Runtimes();
    await h.open(t);
    await h.see(t, h.toggle('claude'));
    await t.tap(h.toggle('claude'));
    await h.f.flush(t);
    expect(h.puts, [
      {
        'runtimes': ['codex', 'gemini', 'claude'],
      },
    ]);
    expect(h.switchOf(t, 'claude').value, isTrue);
    await h.see(t, h.toggle('codex'));
    await t.tap(h.toggle('codex'));
    await h.f.flush(t);
    expect(h.puts.last, {
      'runtimes': ['gemini', 'claude'],
    });
    expect(h.switchOf(t, 'codex').value, isFalse);
  });

  testWidgets('a refusal puts the switch back and says why under its row', (
    t,
  ) async {
    final h = _Runtimes()
      ..refuse = 'Only @bob, this Computer’s owner, can change this.';
    await h.open(t);
    await h.see(t, h.toggle('claude'));
    await t.tap(h.toggle('claude'));
    await h.f.flush(t);
    expect(h.puts, hasLength(1));
    expect(h.switchOf(t, 'claude').value, isFalse);
    expect(
      find.byKey(const ValueKey('worker-runtime-status-claude')),
      findsOneWidget,
    );
    expect(
      find.text('Only @bob, this Computer’s owner, can change this.'),
      findsOneWidget,
    );
  });

  testWidgets('a viewer the server does not let change them sees them '
      'switched off', (t) async {
    final h = _Runtimes(
      role: 'member',
      extra: {'canChangeWorkerRuntimes': false},
    );
    await h.open(t);
    await h.see(t, h.toggle('codex'));
    expect(h.switchOf(t, 'codex').enabled, isFalse);
    await t.tap(h.toggle('codex'), warnIfMissed: false);
    await h.f.flush(t);
    expect(h.puts, isEmpty);
  });

  testWidgets('a Public Computer: any member may change them, and whoever '
      'connected it can make it theirs', (t) async {
    final h = _Runtimes(
      extra: {
        'ownerUserId': null,
        'owner': null,
        'workerRuntimesChangeBy': 'any_member',
        'computerAttachedByCurrentUser': true,
      },
    );
    await h.open(t);
    await h.see(t, h.changeBy);
    expect(
      find.text(
        'This Computer is Public: any member of this server can change this.',
      ),
      findsOneWidget,
    );
    await h.see(t, h.makeMine);
    await t.tap(h.makeMine);
    await h.f.flush(t);
    expect(h.owners, [
      {'ownerUserId': 'alice'},
    ]);
  });

  testWidgets('another page\'s change arrives with machine:updated', (t) async {
    final h = _Runtimes();
    await h.open(t);
    await h.see(t, h.toggle('claude'));
    expect(h.switchOf(t, 'claude').value, isFalse);
    h.machine = {
      ...h.machine,
      'workerRuntimesTurnedOn': ['codex', 'gemini', 'claude'],
    };
    h.f.client.event('machine:updated', {
      'serverId': 'a',
      'machineId': 'computer-a',
    });
    await h.f.flush(t);
    await t.pump(const Duration(seconds: 1));
    await h.f.flush(t);
    expect(h.switchOf(t, 'claude').value, isTrue);
  });

  testWidgets('an Owner with an empty name reads as Public, as Web\'s '
      '`!ownerName`', (t) async {
    final h = _Runtimes(
      extra: {
        'owner': {'id': 'alice', 'name': '', 'displayName': 'Alice'},
      },
    );
    await h.open(t);
    await h.see(t, h.changeBy);
    expect(
      find.text(
        'This Computer is Public: any member of this server can change this.',
      ),
      findsOneWidget,
    );
  });

  for (final (scale, beside) in [(1.0, true), (3.1, false)]) {
    testWidgets('fits a 360x800 phone at text scale $scale, Make it mine '
        '${beside ? 'beside' : 'under'} its line', (t) async {
      await loadComputerPageFonts(t);
      final h = _Runtimes(
        extra: {
          'ownerUserId': null,
          'owner': null,
          'workerRuntimesChangeBy': 'any_member',
          'computerAttachedByCurrentUser': true,
        },
      )..refuse = 'Couldn’t change Claude Code for Workers. Try again.';
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await h.open(t, width: 360);
      t.view.physicalSize = const Size(360, 800);
      await h.f.flush(t);
      await h.see(t, h.toggle('claude'));
      await t.tap(h.toggle('claude'));
      await h.f.flush(t);
      await h.see(t, h.makeMine);
      expect(t.takeException(), isNull);
      expect(t.getRect(h.section).right, lessThanOrEqualTo(360));
      expect(
        t.getTopLeft(h.makeMine).dx >= t.getTopRight(h.changeBy).dx,
        beside,
      );
    });
  }
}
