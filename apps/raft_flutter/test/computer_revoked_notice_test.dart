import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/features/computer_detail_view.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/runtime_auth_fixture.dart';

/// Web v1.45 ComputerRevokedNotice (W45-07-10, #603): the page of a machine
/// whose Computers were all revoked (`revocation` on the machine list) says
/// when and why, how many agents went offline, the setup command that
/// reattaches it, and that its agents can move from their own pages, in
/// place of "Migrate to Computer"; its status reads "Key revoked".
class _Workspace extends FixtureWorkspace {
  _Workspace(super.client) {
    server = RaftRecord({'id': 's', 'role': 'member', 'slug': 'acme'});
  }
}

Map<String, dynamic> machine({
  Map<String, dynamic>? revocation,
  bool attached = true,
}) => {
  'id': 'c',
  'name': 'build-box',
  'isComputer': false,
  'status': 'offline',
  'os': 'linux',
  'runtimes': <String>[],
  'computerAttachedByCurrentUser': attached,
  'revocation': ?revocation,
};

const _revocation = {
  'at': '2026-11-20T10:00:00.000Z',
  'via': 'member_removed',
  'byUserName': 'Bob',
  'subjectUserName': 'Alice',
  'departureReason': 'removed',
};

void main() {
  late _Workspace w;
  Finder key(String k) => find.byKey(ValueKey(k));
  Finder rich(String text) => find.text(text, findRichText: true);
  Finder richContaining(String text) =>
      find.textContaining(text, findRichText: true);

  Future<void> mount(
    WidgetTester t, {
    Map<String, dynamic>? revocation = _revocation,
    bool attached = true,
    int agents = 2,
    Size size = const Size(900, 1800),
    double textScale = 1,
  }) async {
    final client = FixtureClient();
    w = _Workspace(client)
      ..agents = [
        for (var i = 0; i < agents; i++)
          {'id': 'a$i', 'name': 'agent-$i', 'machineId': 'c'},
      ];
    addTearDown(() async {
      w.dispose();
      await client.stream.close();
      await client.dispose();
    });
    await w.entityDirectory.preload();
    t.view.physicalSize = size;
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(
      MaterialApp(
        theme: raftTheme(),
        home: Scaffold(
          body: ComputerDetailPanel(
            controller: w,
            machine: machine(revocation: revocation, attached: attached),
          ),
        ),
      ),
    );
    await settle(t, 8);
  }

  testWidgets('a revoked Computer says when and why, the agents that went '
      'offline, and the two ways back, in place of Migrate', (t) async {
    await mount(t);
    expect(key('computer-revoked'), findsOneWidget);
    expect(rich('Key revoked'), findsOneWidget);
    expect(rich('Disconnected on Nov 20, 2026'), findsOneWidget);
    expect(
      richContaining(
        "Bob removed Alice from the server, so this Computer's key was "
        'revoked. 2 agents on it are offline.',
      ),
      findsOneWidget,
    );
    expect(rich('Bring it back'), findsOneWidget);
    // The code panel breaks the command anywhere; Copy copies it verbatim.
    final setup = t.widget<RaftCopyableCode>(
      key('computer-revoked-setup-command'),
    );
    expect(setup.command, contains('--machine c'));
    expect(
      rich("Or move its agents to another computer, from each agent's page."),
      findsOneWidget,
    );
    expect(key('computer-section-migrate'), findsNothing);
  });

  testWidgets('the warning banner leads with an alert triangle (Web '
      'withIcon, <TriangleAlert />)', (t) async {
    await mount(t);
    expect(
      find.descendant(
        of: key('computer-revoked-banner'),
        matching: find.byWidgetPredicate(
          (w) => w is RaftIcon && w.glyph == RaftGlyph.triangleAlert,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('every viewer sees it, and a cause the page does not know says '
      'only that the key was revoked', (t) async {
    await mount(
      t,
      attached: false,
      agents: 0,
      revocation: {'at': '2026-11-20T10:00:00.000Z', 'via': 'something_new'},
    );
    expect(key('computer-revoked'), findsOneWidget);
    expect(rich("This Computer's key was revoked."), findsOneWidget);
    expect(
      rich('Connect commands and API key rotation are admin-only.'),
      findsNothing,
    );
  });

  testWidgets('without a revocation the legacy row keeps Migrate', (t) async {
    await mount(t, revocation: null);
    expect(key('computer-revoked'), findsNothing);
    expect(key('computer-section-migrate'), findsOneWidget);
    expect(rich('Key revoked'), findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the notice fits a 360x800 phone at text scale $scale', (
      t,
    ) async {
      await mount(t, size: const Size(360, 800), textScale: scale);
      await t.ensureVisible(key('computer-revoked-recovery'));
      await settle(t);
      expect(key('computer-revoked'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
