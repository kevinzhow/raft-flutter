// W45-07-06 (Web 1.45 useComputerHandover.ts, ComputerHandoverButton.tsx,
// ComputerHandoverNotice.tsx, HandOverComputerDialog.tsx): hand a Computer
// over to another owner or admin, the pending handover with Cancel handover
// or Decline, and "upgrade this Computer first".
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/features/computer_handover.dart';
import 'package:raft_ui/raft_ui.dart';

import 'mobile_computer_navigation_test.dart'
    show computer, fixture, loadComputerPageFonts;

const _path = '/servers/a/machines/computer-a/handover';
const _pathB = '/servers/a/machines/computer-b/handover';
const _expires = '2026-12-08T12:00:00.000Z';

Map<String, dynamic> _person(String id, String display) => {
  'id': id,
  'name': id,
  'displayName': display,
};

class _Handover {
  _Handover({Map<String, dynamic> extra = const {}, String creator = 'erin'}) {
    machine = {
      ...computer,
      'creator': _person(creator, creator == 'alice' ? 'Alice' : 'Erin Ops'),
      ...extra,
    };
    f.overrides['GET /servers/a/machines'] = (_) => {
      'machines': [
        machine,
        {...machine, 'id': 'computer-b', 'name': 'Second Computer'},
      ],
      'latestComputerVersion': '1.0.44',
    };
    f.overrides['GET $_pathB'] = (_) => idle;
    f.overrides['GET /servers/a/members'] = (_) => [
      for (final (id, display, role) in [
        ('alice', 'Alice', 'owner'),
        ('bob', 'Bob Builder', 'member'),
        ('carol', 'Carol Guest', 'guest'),
        ('dave', 'Dave Dev', 'admin'),
        ('erin', 'Erin Ops', 'owner'),
      ])
        {'userId': id, 'name': id, 'displayName': display, 'role': role},
    ];
    f.overrides['GET $_path'] = (_) => state;
    f.overrides['POST $_path'] = (o) {
      posts.add(Map<String, dynamic>.from(o.data as Map));
      if (refuse) {
        f.adapter.statuses['POST $_path'] = 409;
        return {'error': 'nope', 'code': 'handover_designee_ineligible'};
      }
      f.adapter.statuses.remove('POST $_path');
      final to = (o.data as Map)['toUserId'] as String;
      state = pending(to, to == 'dave' ? 'Dave Dev' : 'Alice');
      return state;
    };
    f.overrides['DELETE $_path'] = (_) {
      deletes++;
      if (refuse) {
        f.adapter.statuses['DELETE $_path'] = 403;
        return {'error': 'nope', 'code': 'handover_forbidden'};
      }
      f.adapter.statuses.remove('DELETE $_path');
      state = idle;
      return state;
    };
  }

  final f = fixture();
  late Map<String, dynamic> machine;
  final posts = <Map<String, dynamic>>[];
  int deletes = 0;
  bool refuse = false;

  static const idle = <String, dynamic>{
    'handover': null,
    'canDesignate': true,
    'canCancel': false,
    'upgradeRequired': false,
    'minimumComputerVersion': '1.0.40',
  };

  static Map<String, dynamic> pending(
    String to,
    String display, {
    bool canCancel = true,
  }) => {
    'handover': {
      'id': 'h1',
      'to': _person(to, display),
      'fromUserId': 'erin',
      'createdBy': 'erin',
      'createdAt': '2026-12-07T12:00:00.000Z',
      'expiresAt': _expires,
    },
    'canDesignate': true,
    'canCancel': canCancel,
    'upgradeRequired': false,
    'minimumComputerVersion': '1.0.40',
  };

  Map<String, dynamic> state = idle;

  int get reads =>
      f.adapter.calls.where((c) => c.path == _path && c.method == 'GET').length;

  /// Every handover write, to any Computer.
  List<String> get writes => [
    for (final c in f.adapter.calls)
      if (c.method != 'GET' && c.path.endsWith('/handover'))
        '${c.method} ${c.path} ${c.data}',
  ];

  /// The page moves to [uri] (another Computer, or the Computers list).
  Future<void> go(WidgetTester t, String uri) async {
    f.workspace(t).navigation.navigate(RaftLocation.parse(uri));
    f.workspace(t).notifyListeners();
    await f.flush(t);
    // The phone's page transition (450 ms) ends; the page it left goes.
    await t.pump(const Duration(seconds: 1));
    await f.flush(t);
  }

  /// A dialog that is still open is pressed: whatever it sends shows in
  /// [writes].
  Future<void> pressIfOpen(WidgetTester t) async {
    if (dialog.evaluate().isEmpty) return;
    await t.tap(confirm);
    await f.flush(t);
  }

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

  Finder get button => find.byKey(const ValueKey('computer-hand-over'));
  Finder get dialog => find.byKey(const ValueKey('hand-over-computer-dialog'));
  Finder get banner => find.byKey(const ValueKey('computer-handover-pending'));
  Finder get cancel => find.byKey(const ValueKey('computer-handover-cancel'));
  Finder get upgradeFirst =>
      find.byKey(const ValueKey('computer-handover-upgrade-first'));
  Finder inDialog(Finder child) => find.descendant(of: dialog, matching: child);
  Finder get confirm => inDialog(find.widgetWithText(RaftButton, 'Hand over'));

  Future<void> see(WidgetTester t, Finder target) async {
    await t.ensureVisible(target);
    await t.pump();
  }

  Future<void> openDialog(WidgetTester t) async {
    await see(t, button);
    await t.tap(button);
    await f.flush(t);
    expect(dialog, findsOneWidget);
  }

  Future<void> pick(WidgetTester t, String label) async {
    await t.tap(inDialog(find.byKey(const ValueKey('hand-over-person'))));
    await t.pumpAndSettle();
    await t.tap(find.text(label).last);
    await t.pumpAndSettle();
  }
}

void main() {
  testWidgets('a machine that is not a Computer is not asked', (t) async {
    final h = _Handover(extra: {'isComputer': false});
    await h.open(t);
    expect(h.reads, 0);
    expect(h.button, findsNothing);
  });

  testWidgets('Hand over sits beside who attached it for those who may '
      'designate; the dialog offers only owners and admins other than them, '
      'and says how it completes', (t) async {
    final h = _Handover();
    await h.open(t);
    expect(h.reads, 1);
    await h.openDialog(t);
    expect(find.text('Hand over this Computer'), findsOneWidget);
    expect(
      h.inDialog(find.byKey(const ValueKey('hand-over-computer-name'))),
      findsOneWidget,
    );
    expect(
      h.inDialog(
        find.textContaining('raft-computer handover accept /alpha on that'),
      ),
      findsOneWidget,
    );
    // The machine is registered to alice, not to erin who attached it.
    expect(
      h.inDialog(find.byKey(const ValueKey('hand-over-registrant'))),
      findsNothing,
    );
    expect(
      h.inDialog(
        find.textContaining(
          'Erin Ops\'s Claude and Codex sign-ins on Build Computer',
        ),
      ),
      findsOneWidget,
    );
    expect(t.widget<RaftButton>(h.confirm).onPressed, isNull);
    await t.tap(h.inDialog(find.byKey(const ValueKey('hand-over-person'))));
    await t.pumpAndSettle();
    expect(find.text('Alice (you)'), findsOneWidget);
    expect(find.text('Dave Dev'), findsOneWidget);
    expect(find.text('Bob Builder'), findsNothing);
    expect(find.text('Carol Guest'), findsNothing);
    // Erin attached it: only the page's Attached by names her, not the list.
    expect(find.text('Erin Ops'), findsOneWidget);
    await t.tap(find.text('Dave Dev').last);
    await t.pumpAndSettle();
    expect(h.posts, isEmpty);

    await t.tap(h.confirm);
    await h.f.flush(t);
    expect(h.posts, [
      {'toUserId': 'dave'},
    ]);
    expect(h.dialog, findsNothing);
    await h.see(t, h.banner);
    expect(find.text('Handing over to Dave Dev'), findsOneWidget);
    expect(
      find.descendant(
        of: h.banner,
        matching: find.textContaining(
          RegExp(r'Dave Dev has until Dec \d+, 2026, .* to sign in on this'),
        ),
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(RaftButton, 'Cancel handover'), findsOneWidget);
  });

  testWidgets('who attached it hands it over: their own sign-ins, and the '
      'registration moves too', (t) async {
    final h = _Handover(creator: 'alice');
    await h.open(t);
    await h.openDialog(t);
    expect(
      h.inDialog(
        find.textContaining('Your Claude and Codex sign-ins on Build Computer'),
      ),
      findsOneWidget,
    );
    expect(
      h.inDialog(find.byKey(const ValueKey('hand-over-registrant'))),
      findsOneWidget,
    );
  });

  testWidgets('a refusal keeps the dialog open with the failure and reads '
      'the handover again', (t) async {
    final h = _Handover()..refuse = true;
    await h.open(t);
    await h.openDialog(t);
    await h.pick(t, 'Dave Dev');
    await t.tap(h.confirm);
    await h.f.flush(t);
    expect(h.posts, hasLength(1));
    expect(h.dialog, findsOneWidget);
    expect(
      h.inDialog(find.byKey(const ValueKey('hand-over-failed'))),
      findsOneWidget,
    );
    expect(h.reads, 2);
    expect(h.banner, findsNothing);
  });

  testWidgets('Cancel handover sends DELETE and the banner goes; a refused '
      'cancel toasts and reads again', (t) async {
    final h = _Handover()..state = _Handover.pending('dave', 'Dave Dev');
    await h.open(t);
    await h.see(t, h.cancel);
    h.refuse = true;
    await t.tap(h.cancel);
    await h.f.flush(t);
    expect(h.deletes, 1);
    expect(
      find.text("Couldn't cancel the handover. Try again."),
      findsOneWidget,
    );
    expect(h.reads, 2);
    expect(h.banner, findsOneWidget);
    await t.pump(const Duration(seconds: 6));
    await h.f.flush(t);

    h.refuse = false;
    await h.see(t, h.cancel);
    await t.tap(h.cancel);
    await h.f.flush(t);
    expect(h.deletes, 2);
    expect(h.banner, findsNothing);
    expect(h.button, findsOneWidget);
  });

  testWidgets('the designee reads what to run and may Decline', (t) async {
    final h = _Handover()..state = _Handover.pending('alice', 'Alice');
    await h.open(t);
    await h.see(t, h.banner);
    expect(find.text('Handing over to you'), findsOneWidget);
    expect(
      find.descendant(
        of: h.banner,
        matching: find.textContaining(
          'run raft-computer handover accept /alpha on this machine',
        ),
      ),
      findsOneWidget,
    );
    expect(find.widgetWithText(RaftButton, 'Decline'), findsOneWidget);
    await t.tap(h.cancel);
    await h.f.flush(t);
    expect(h.deletes, 1);
    expect(h.banner, findsNothing);
  });

  testWidgets('who may not cancel sees the pending handover without a '
      'button; who may not designate sees no Hand over', (t) async {
    final h = _Handover()
      ..state = {
        ..._Handover.pending('dave', 'Dave Dev', canCancel: false),
        'canDesignate': false,
      };
    await h.open(t);
    await h.see(t, h.banner);
    expect(h.cancel, findsNothing);
    expect(h.button, findsNothing);
  });

  testWidgets('below the handover version: no Hand over, and the notice says '
      'to upgrade first', (t) async {
    final h = _Handover()..state = {..._Handover.idle, 'upgradeRequired': true};
    await h.open(t);
    expect(h.button, findsNothing);
    await h.see(t, h.upgradeFirst);
    expect(
      find.text(
        'Upgrade this Computer first: handing it over needs Raft Computer '
        '1.0.40 or later.',
      ),
      findsOneWidget,
    );
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets('at $width the dialog closes when the page shows another '
        'Computer, and nothing is handed over', (t) async {
      final h = _Handover();
      await h.open(t, width: width);
      await h.openDialog(t);
      await h.pick(t, 'Dave Dev');
      await h.go(t, '/s/alpha/computer/computer-b');
      await h.pressIfOpen(t);
      expect(h.writes, isEmpty);
      expect(h.dialog, findsNothing);
    });

    testWidgets('at $width the dialog closes when the Computer page goes '
        'away, and nothing is handed over', (t) async {
      final h = _Handover();
      await h.open(t, width: width);
      await h.openDialog(t);
      await h.pick(t, 'Dave Dev');
      await h.go(t, '/s/alpha/computers');
      await h.pressIfOpen(t);
      expect(h.writes, isEmpty);
      expect(h.dialog, findsNothing);
    });
  }

  testWidgets('a role that drops to member reads the handover again: Hand '
      'over goes and its open dialog closes', (t) async {
    final h = _Handover();
    await h.open(t, width: 1280);
    expect(h.reads, 1);
    await h.openDialog(t);
    h.state = {..._Handover.idle, 'canDesignate': false};
    for (final s in h.f.servers) {
      s['role'] = 'member';
    }
    unawaited(h.f.workspace(t).revalidateServerDirectory());
    await h.f.flush(t);
    expect(h.f.workspace(t).server!.string('role'), 'member');
    expect(h.reads, 2);
    expect(h.dialog, findsNothing);
    expect(h.button, findsNothing);
    expect(h.writes, isEmpty);
  });

  testWidgets('a page with no server id reads nothing', (t) async {
    final h = _Handover();
    await h.open(t);
    final before = h.f.adapter.calls.length;
    final handover = ComputerHandover(h.f.workspace(t));
    handover.watch(serverId: '', machineId: 'computer-a', isComputer: true);
    await h.f.flush(t);
    expect([
      for (final c in h.f.adapter.calls.skip(before))
        if (c.path.contains('/servers//')) c.path,
    ], isEmpty);
    handover.dispose();
  });

  testWidgets('the expiry reads without a Localizations above it', (t) async {
    String? text;
    await t.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            text = handoverExpires(context, DateTime.utc(2026, 12, 8, 12));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(t.takeException(), isNull);
    expect(text, contains('2026'));
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the banner, Hand over and the dialog fit a 360x800 phone at '
        'text scale $scale', (t) async {
      // Real glyph widths: the test font's square glyphs make every label
      // far wider than on a device.
      await loadComputerPageFonts(t);
      final h = _Handover(creator: 'alice')
        ..state = _Handover.pending('dave', 'Dave Dev');
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await h.open(t, width: 360);
      t.view.physicalSize = const Size(360, 800);
      await h.f.flush(t);
      await h.see(t, h.cancel);
      expect(t.takeException(), isNull, reason: 'the page');
      expect(t.getRect(h.banner).right, lessThanOrEqualTo(360));
      await h.openDialog(t);
      expect(t.takeException(), isNull, reason: 'the dialog');
      await t.drag(
        h.inDialog(find.byType(Scrollable)).first,
        const Offset(0, -2000),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  }
}
