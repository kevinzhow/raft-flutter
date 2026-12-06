// Which agents an installed App reaches (Web 1.45 features/apps:
// InstallAgentAccessChoice.tsx, MarketplaceInstallConfirm.tsx,
// InstalledAppAgentAccess.tsx, AgentAccessChangeConfirm.tsx,
// AppServerVouchSwitch.tsx; server routes/integrations.ts
// `/installs/:installId/agent-access`, `/clients/:id/server-vouch`). The API is
// faked at the HTTP transport, so the bodies this app sends are what the
// tests read.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart'
    show WorkspaceEntityKind;
import 'package:raft_flutter/features/app_agent_access.dart';
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/integ_fixture.dart';

const _notifications = {
  'requested_groups': <String>[],
  'approved_groups': <String>[],
  'subscribed_events': <String>[],
  'effective_groups': <String>[],
  'effective_events': <String>[],
  'app_review_pending': false,
  'approval_required': false,
};

Map<String, dynamic> _listing({
  String? agentAccessDefault,
  bool installed = false,
}) => {
  'id': 'app1',
  'clientId': 'client_app1',
  'name': 'Acme',
  'description': 'desc',
  'category': 'Developer Tools',
  'publisherName': 'Labs',
  'homepageUrl': 'https://example.com',
  'returnUrl': 'https://example.com/cb',
  'allowedScopes': ['openid', 'profile'],
  'installedAt': installed ? '2026-12-01T00:00:00.000Z' : null,
  'privateShared': false,
  'publishStatus': 'published',
  'appNotificationGroups': <String>[],
  'appNotificationEvents': <String>[],
  'agentAccessDefault': ?agentAccessDefault,
};

Future<void> _pump(
  WidgetTester t,
  Widget child, {
  Size size = const Size(1280, 2400),
  double textScale = 1,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, page) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: page!,
      ),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  // InstallAgentAccessChoice / MarketplaceInstallConfirm (W45-10-09).
  group('choosing who can use an App while adding it', () {
    Future<(IntegAdapter, List<Object?>)> openListing(
      WidgetTester t,
      Map<String, dynamic> listing, {
      Size size = const Size(1280, 2400),
      double textScale = 1,
    }) async {
      final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
      addTearDown(w.dispose);
      var installed = false;
      final sent = <Object?>[];
      a.routes['GET /integrations/marketplace'] = (_) => [
        {
          ...listing,
          'installedAt': installed ? '2026-12-01T00:00:00.000Z' : null,
          if (installed) 'installationId': 'inst1',
          if (installed)
            'agentAccess': {
              'allAgents': false,
              'mode': 'selected',
              'agentIds': <String>[],
              'exceptAgentIds': <String>[],
            },
        },
      ];
      a.routes['GET /integrations/clients'] = (_) => <dynamic>[];
      a.routes['GET /integrations/overview'] = (_) => <dynamic>[];
      a.routes['POST /integrations/marketplace/app1/install'] =
          (RequestOptions request) {
            sent.add(request.data);
            installed = true;
            return {};
          };
      a.routes['GET /integrations/marketplace/app1/install/app-notifications'] =
          (_) => _notifications;
      await _pump(
        t,
        IntegrationsView(controller: w),
        size: size,
        textScale: textScale,
      );
      // A narrow page picks the scope from a menu.
      final discover = find.byKey(
        const ValueKey('connected-apps-tab-discover'),
      );
      if (discover.evaluate().isEmpty) {
        await t.tap(find.byKey(const ValueKey('connected-apps-scope-select')));
        await t.pumpAndSettle();
      }
      await t.tap(discover.last);
      await t.pumpAndSettle();
      await t.tap(
        find.byKey(const ValueKey('apps-marketplace-row-app1')),
        warnIfMissed: false,
      );
      await t.pumpAndSettle();
      return (a, sent);
    }

    // The ring each option draws: filled for the one chosen.
    bool chosen(WidgetTester t, String mode) => t
        .widget<RaftRadioMark>(
          find.descendant(
            of: find.byKey(ValueKey('apps-install-agent-access-$mode')),
            matching: find.byType(RaftRadioMark),
          ),
        )
        .checked;

    Future<void> install(WidgetTester t) async {
      await t.ensureVisible(
        find.byKey(const ValueKey('connected-app-install')),
      );
      await t.tap(find.byKey(const ValueKey('connected-app-install')));
      await t.pumpAndSettle();
    }

    testWidgets('as the App suggests: All agents, sent with Add', (t) async {
      final (_, sent) = await openListing(t, _listing());
      expect(find.text('Who can use it'), findsOne);
      expect(find.text('Every agent in this server, new ones too.'), findsOne);
      expect(find.text('Acme suggests Selected agents.'), findsNothing);
      expect(chosen(t, 'all'), isTrue);
      await install(t);
      expect(sent, hasLength(1));
      expect((sent.single! as Map)['agentAccess'], 'all');
    });

    testWidgets('an App that suggests Selected agents says so, and the admin '
        'may open it to all of them instead', (t) async {
      final (_, sent) = await openListing(
        t,
        _listing(agentAccessDefault: 'selected'),
      );
      expect(find.text('Acme suggests Selected agents.'), findsOne);
      expect(chosen(t, 'selected'), isTrue);
      await t.tap(find.byKey(const ValueKey('apps-install-agent-access-all')));
      await t.pumpAndSettle();
      expect(chosen(t, 'all'), isTrue);
      await install(t);
      expect((sent.single! as Map)['agentAccess'], 'all');
    });

    testWidgets('added for selected agents, its details open on who can use '
        'it', (t) async {
      final (_, sent) = await openListing(t, _listing());
      await t.tap(
        find.byKey(const ValueKey('apps-install-agent-access-selected')),
      );
      await t.pumpAndSettle();
      await install(t);
      expect((sent.single! as Map)['agentAccess'], 'selected');
      expect(find.byKey(const ValueKey('connected-app-detail')), findsNothing);
      expect(
        find.byKey(const ValueKey('connected-app-installed-detail')),
        findsOne,
      );
      expect(find.byKey(const ValueKey('connected-app-usage')), findsOne);
      expect(
        find.text('Selected agents. An owner or admin chooses.'),
        findsNothing,
        reason: 'an owner changes the range',
      );
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('fits a phone at text scale $scale', (t) async {
        await openListing(
          t,
          _listing(agentAccessDefault: 'selected'),
          size: const Size(360, 800),
          textScale: scale,
        );
        await t.ensureVisible(
          find.byKey(const ValueKey('apps-install-agent-access-selected')),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'nothing overflows');
        expect(find.text('Acme suggests Selected agents.'), findsOne);
      });
    }
  });

  // InstalledAppAgentAccess / AgentAccessChangeConfirm (W45-10-08): the range
  // of an App added from another Server, changed after a preview of the
  // agents it changes.
  group('who can use an installed App', () {
    const agents = [
      {'id': 'a1', 'name': 'nova', 'displayName': 'Nova'},
      {'id': 'a2', 'name': 'zed'},
      {'id': 'a3', 'name': 'iris', 'displayName': 'Iris'},
    ];
    Map<String, dynamic> record({
      String mode = 'all',
      List<String> on = const ['a1', 'a2', 'a3'],
      List<String> off = const [],
    }) => {
      'id': 'app1',
      'appType': 'third_party_global',
      'installationId': 'inst1',
      'agentAccess': {
        'allAgents': mode == 'all',
        'mode': mode,
        'agentIds': on,
        'exceptAgentIds': off,
      },
    };

    Future<(WorkspaceController, IntegAdapter, List<int>)> open(
      WidgetTester t,
      Map<String, dynamic> app, {
      String role = 'owner',
      Size size = const Size(1280, 2400),
      double textScale = 1,
      bool agentsRead = true,
    }) async {
      final (w, a) = (await t.runAsync(() => integFixture(role)))!;
      addTearDown(w.dispose);
      a.routes['GET /agents'] = (_) => agents;
      if (agentsRead) {
        await t.runAsync(
          () => w.entityDirectory.refresh(WorkspaceEntityKind.agents),
        );
      }
      final reloads = <int>[];
      await _pump(
        t,
        InstalledAppAgentAccess(
          workspace: w,
          appId: 'app1',
          appName: 'Acme',
          record: app,
          serverName: 'Test workspace',
          onChanged: () async => reloads.add(reloads.length),
        ),
        size: size,
        textScale: textScale,
      );
      return (w, a, reloads);
    }

    Finder inDialog(Finder matching) => find.descendant(
      of: find.byKey(const ValueKey('agent-access-change-confirm')),
      matching: matching,
    );

    Future<void> pick(WidgetTester t, String mode) async {
      await t.tap(find.byKey(ValueKey('agent-access-scope-$mode')));
      await t.pumpAndSettle();
    }

    testWidgets('to Selected agents: the preview names who turns off and who '
        'stays on, and the change is sent with those lists', (t) async {
      final (_, a, reloads) = await open(t, record());
      expect(find.text('Who can use it'), findsOne);
      expect(
        find.text('Each signs in as itself, never with anyone’s account.'),
        findsOne,
      );
      expect(find.text('Available to'), findsOne);
      final previews = <Map<String, dynamic>>[];
      a.routes['GET /integrations/installs/inst1/agent-access'] = (request) {
        previews.add(request.queryParameters);
        return {
          'installationId': 'inst1',
          'clientId': 'app1',
          'currentMode': 'all',
          'mode': 'selected',
          'turningOff': ['a1', 'a2'],
          'stayingOn': ['a3'],
          'turningOn': <String>[],
          'stayingOff': <String>[],
        };
      };
      final sent = <Object?>[];
      a.routes['PUT /integrations/installs/inst1/agent-access'] = (request) {
        sent.add(request.data);
        return {'ok': true};
      };
      await pick(t, 'selected');
      expect(previews, [
        {'mode': 'selected'},
      ]);
      expect(sent, isEmpty, reason: 'nothing changes before the confirm');
      expect(find.text('Turn off Acme for 2 agents?'), findsOne);
      expect(
        find.text(
          'Only selected agents will be able to use it. New agents start off.',
        ),
        findsOne,
      );
      expect(inDialog(find.text('Turns off · 2')), findsOne);
      expect(inDialog(find.text('Stays on · 1')), findsOne);
      for (final name in ['Nova', 'zed', 'Iris']) {
        expect(inDialog(find.text(name)), findsOne);
      }
      await t.tap(
        find.byKey(const ValueKey('agent-access-change-confirm-button')),
      );
      await t.pumpAndSettle();
      expect(sent, [
        {
          'mode': 'selected',
          'expected': {
            'turningOff': ['a1', 'a2'],
            'stayingOn': ['a3'],
          },
        },
      ]);
      expect(reloads, isNotEmpty, reason: 'the record is read again');
      expect(
        find.byKey(const ValueKey('agent-access-change-confirm')),
        findsNothing,
      );
    });

    testWidgets('agents nobody read yet: the detail reads them, so the '
        'preview names each one', (t) async {
      final (_, a, _) = await open(t, record(), agentsRead: false);
      expect(a.calls.where((call) => call.path == '/agents'), isNotEmpty);
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'selected',
        'turningOff': ['a1', 'a2'],
        'stayingOn': ['a3'],
        'turningOn': <String>[],
        'stayingOff': <String>[],
      };
      await pick(t, 'selected');
      expect(inDialog(find.text('Turns off · 2')), findsOne);
      for (final name in ['Nova', 'zed', 'Iris']) {
        expect(inDialog(find.text(name)), findsOne);
      }
    });

    testWidgets('an agent this app can\'t name still has its row, so the '
        'count and the list agree', (t) async {
      final (_, a, _) = await open(t, record());
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'selected',
        'turningOff': ['a1', 'a9'],
        'stayingOn': ['a8'],
        'turningOn': <String>[],
        'stayingOff': <String>[],
      };
      await pick(t, 'selected');
      expect(find.text('Turn off Acme for 2 agents?'), findsOne);
      Finder rows(String list) => find.descendant(
        of: find.byKey(ValueKey('agent-access-change-$list')),
        matching: find.byType(RaftListRow),
      );
      expect(rows('changing'), findsNWidgets(2));
      expect(rows('staying'), findsOne);
      expect(inDialog(find.text('Nova')), findsOne);
      expect(inDialog(find.text('Unknown agent')), findsNWidgets(2));
    });

    testWidgets('Cancel sends nothing', (t) async {
      final (_, a, reloads) = await open(t, record());
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'selected',
        'turningOff': ['a1'],
        'stayingOn': <String>[],
        'turningOn': <String>[],
        'stayingOff': <String>[],
      };
      await pick(t, 'selected');
      await t.tap(find.text('Cancel'));
      await t.pumpAndSettle();
      expect(a.calls.where((call) => call.method == 'PUT'), isEmpty);
      expect(reloads, isEmpty);
    });

    testWidgets('agents that moved since the preview: the dialog shows the '
        'fresh lists and says so, and the next confirm sends those', (t) async {
      final (_, a, _) = await open(t, record());
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'selected',
        'turningOff': ['a1', 'a2'],
        'stayingOn': ['a3'],
        'turningOn': <String>[],
        'stayingOff': <String>[],
      };
      final sent = <Object?>[];
      a.routes['PUT /integrations/installs/inst1/agent-access'] = (request) {
        sent.add(request.data);
        return sent.length == 1
            ? const IntegReply(409, {
                'code': 'install_agent_access_changed',
                'error': 'The agents this change affects changed',
                'preview': {
                  'installationId': 'inst1',
                  'mode': 'selected',
                  'currentMode': 'all',
                  'turningOff': ['a1'],
                  'stayingOn': ['a2', 'a3'],
                  'turningOn': <String>[],
                  'stayingOff': <String>[],
                },
              })
            : {'ok': true};
      };
      await pick(t, 'selected');
      await t.tap(
        find.byKey(const ValueKey('agent-access-change-confirm-button')),
      );
      await t.pumpAndSettle();
      expect(
        find.text(
          'The agents this changes are different now. Check the lists again.',
        ),
        findsOne,
      );
      expect(find.text('Turn off Acme for 1 agent?'), findsOne);
      expect(inDialog(find.text('Stays on · 2')), findsOne);
      expect(find.text('Turn off for 1 agent'), findsOne);
      await t.tap(
        find.byKey(const ValueKey('agent-access-change-confirm-button')),
      );
      await t.pumpAndSettle();
      expect(sent.last, {
        'mode': 'selected',
        'expected': {
          'turningOff': ['a1'],
          'stayingOn': ['a2', 'a3'],
        },
      });
      expect(
        find.byKey(const ValueKey('agent-access-change-confirm')),
        findsNothing,
      );
    });

    testWidgets('to All agents: who turns on, and who stays off because '
        'someone turned them off', (t) async {
      final (_, a, _) = await open(
        t,
        record(mode: 'selected', on: ['a3'], off: ['a1', 'a2']),
      );
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'all',
        'currentMode': 'selected',
        'turningOff': <String>[],
        'stayingOn': <String>[],
        'turningOn': ['a1'],
        'stayingOff': ['a2'],
      };
      final sent = <Object?>[];
      a.routes['PUT /integrations/installs/inst1/agent-access'] = (request) {
        sent.add(request.data);
        return {'ok': true};
      };
      await pick(t, 'all');
      expect(find.text('Turn on Acme for 1 agent?'), findsOne);
      expect(find.text('New agents will be able to use it too.'), findsOne);
      expect(inDialog(find.text('Turns on · 1')), findsOne);
      expect(inDialog(find.text('Stays off · 1')), findsOne);
      await t.tap(
        find.byKey(const ValueKey('agent-access-change-confirm-button')),
      );
      await t.pumpAndSettle();
      expect(sent, [
        {
          'mode': 'all',
          'expected': {
            'turningOn': ['a1'],
            'stayingOff': ['a2'],
          },
        },
      ]);
    });

    testWidgets('a change that names no agent asks to switch', (t) async {
      final (_, a, _) = await open(t, record(on: [], off: []));
      expect(find.text('No agents in Test workspace yet.'), findsOne);
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
        'mode': 'selected',
        'turningOff': <String>[],
        'stayingOn': <String>[],
        'turningOn': <String>[],
        'stayingOff': <String>[],
      };
      await pick(t, 'selected');
      expect(find.text('Switch Acme to selected agents?'), findsOne);
      expect(find.text('Switch'), findsOne);
      expect(find.textContaining('Turns off'), findsNothing);
    });

    testWidgets('a preview that fails says so and opens nothing', (t) async {
      final (_, a, _) = await open(t, record());
      a.routes['GET /integrations/installs/inst1/agent-access'] = (_) =>
          const IntegReply(500, {'error': 'boom'});
      await pick(t, 'selected');
      expect(
        find.text('Couldn’t read which agents this changes. Try again.'),
        findsOne,
      );
      expect(
        find.byKey(const ValueKey('agent-access-change-confirm')),
        findsNothing,
      );
      expect(a.calls.where((call) => call.method == 'PUT'), isEmpty);
    });

    testWidgets('anyone but an owner or admin reads the range', (t) async {
      await open(t, record(mode: 'selected'), role: 'member');
      expect(
        find.text('Selected agents. An owner or admin chooses.'),
        findsOne,
      );
      expect(
        find.byKey(const ValueKey('agent-access-scope-all')),
        findsNothing,
      );
    });

    testWidgets('an older server that sends no access: nothing', (t) async {
      await open(t, {'id': 'app1', 'installationId': 'inst1'});
      expect(find.text('Who can use it'), findsNothing);
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('the card and its confirmation fit a phone at text scale '
          '$scale', (t) async {
        final (_, a, _) = await open(
          t,
          record(),
          size: const Size(360, 800),
          textScale: scale,
        );
        expect(t.takeException(), isNull, reason: 'the card fits');
        a.routes['GET /integrations/installs/inst1/agent-access'] = (_) => {
          'mode': 'selected',
          'turningOff': ['a1', 'a2'],
          'stayingOn': ['a3'],
          'turningOn': <String>[],
          'stayingOff': <String>[],
        };
        await t.ensureVisible(
          find.byKey(const ValueKey('agent-access-scope-selected')),
        );
        await pick(t, 'selected');
        expect(t.takeException(), isNull, reason: 'the dialog fits');
        final confirm = find.byKey(
          const ValueKey('agent-access-change-confirm-button'),
        );
        await t.ensureVisible(confirm);
        await t.pumpAndSettle();
        expect(confirm.hitTestable(), findsOne);
      });
    }
  });

  // AgentAccessVouchRow / AgentAccessChangeConfirm `vouchBody` (W45-10-07):
  // an App built on this Server has the server vouch in place of the range.
  group('the server vouch on an App built here', () {
    Map<String, dynamic> builtHere({bool vouched = false}) => {
      'id': 'app1',
      'appType': 'server_local',
      'installationId': 'inst1',
      'serverVouched': vouched,
      'agentAccess': {
        'allAgents': vouched,
        'mode': vouched ? 'all' : 'selected',
        'agentIds': ['a3'],
        'exceptAgentIds': ['a1', 'a2'],
        'turnedOff': [
          {'agentId': 'a2', 'at': '2026-12-01T00:00:00.000Z', 'byAdmin': true},
        ],
      },
    };

    Future<(IntegAdapter, List<int>)> open(
      WidgetTester t,
      Map<String, dynamic> app, {
      String role = 'owner',
      Size size = const Size(1280, 2400),
      double textScale = 1,
    }) async {
      final (w, a) = (await t.runAsync(() => integFixture(role)))!;
      addTearDown(w.dispose);
      a.routes['GET /agents'] = (_) => [
        {'id': 'a1', 'name': 'nova', 'displayName': 'Nova'},
        {'id': 'a2', 'name': 'zed'},
        {'id': 'a3', 'name': 'iris'},
      ];
      await t.runAsync(
        () => w.entityDirectory.refresh(WorkspaceEntityKind.agents),
      );
      final reloads = <int>[];
      await _pump(
        t,
        InstalledAppAgentAccess(
          workspace: w,
          appId: 'app1',
          appName: 'Acme',
          record: app,
          serverName: 'Test workspace',
          onChanged: () async => reloads.add(reloads.length),
        ),
        size: size,
        textScale: textScale,
      );
      return (a, reloads);
    }

    const vouchSwitch = ValueKey('connected-app-server-vouch-switch');

    testWidgets('on asks first, as All agents: who turns on and who a person '
        'turned off, then sends the vouch', (t) async {
      final (a, reloads) = await open(t, builtHere());
      expect(find.text('All agents on this server can use it'), findsOne);
      expect(find.text('No approval needed for each agent.'), findsOne);
      expect(find.text('Available to'), findsNothing);
      final sent = <Object?>[];
      a.routes['PUT /integrations/clients/app1/server-vouch'] = (request) {
        sent.add(request.data);
        return {'id': 'app1'};
      };
      await t.tap(find.byKey(vouchSwitch));
      await t.pumpAndSettle();
      expect(sent, isEmpty, reason: 'nothing changes before the confirm');
      expect(find.text('Turn on Acme for 1 agent?'), findsOne);
      expect(
        find.text(
          'New agents will be able to use it too. It keeps working if whoever made it leaves or stops being an admin. Turning it off later only stops new access.',
        ),
        findsOne,
      );
      expect(find.text('Turns on · 1'), findsOne);
      expect(find.text('Nova'), findsOne);
      expect(find.text('Stays off · 1'), findsOne);
      expect(find.text('zed'), findsOne);
      await t.tap(
        find.byKey(const ValueKey('agent-access-change-confirm-button')),
      );
      await t.pumpAndSettle();
      expect(sent, [
        {'vouched': true},
      ]);
      expect(reloads, isNotEmpty);
    });

    testWidgets('off is sent at once', (t) async {
      final (a, reloads) = await open(t, builtHere(vouched: true));
      final sent = <Object?>[];
      a.routes['PUT /integrations/clients/app1/server-vouch'] = (request) {
        sent.add(request.data);
        return {'id': 'app1'};
      };
      await t.tap(find.byKey(vouchSwitch));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('agent-access-change-confirm')),
        findsNothing,
      );
      expect(sent, [
        {'vouched': false},
      ]);
      expect(reloads, isNotEmpty);
    });

    testWidgets('a refused change says why on the card', (t) async {
      final (a, _) = await open(t, builtHere(vouched: true));
      a.routes['PUT /integrations/clients/app1/server-vouch'] = (_) =>
          const IntegReply(403, {
            'code': 'SERVER_VOUCH_PERSON_ONLY',
            'error': 'Only a server owner or admin, signed in themselves, can vouch for an App.',
          });
      await t.tap(find.byKey(vouchSwitch));
      await t.pumpAndSettle();
      expect(
        find.text(
          'Only a server owner or admin, signed in themselves, can vouch for an App.',
        ),
        findsOne,
      );
    });

    testWidgets('anyone but an owner or admin reads it', (t) async {
      await open(t, builtHere(vouched: true), role: 'member');
      expect(
        find.text(
          'No approval needed for each agent. An owner or admin chooses.',
        ),
        findsOne,
      );
      expect(t.widget<RaftSwitch>(find.byKey(vouchSwitch)).value, isTrue);
      await t.tap(find.byKey(vouchSwitch));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('agent-access-change-confirm')),
        findsNothing,
      );
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('the vouch and its confirmation fit a phone at text scale '
          '$scale', (t) async {
        await open(
          t,
          builtHere(),
          size: const Size(360, 800),
          textScale: scale,
        );
        expect(t.takeException(), isNull, reason: 'the row fits');
        await t.ensureVisible(find.byKey(vouchSwitch));
        await t.tap(find.byKey(vouchSwitch));
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: 'the dialog fits');
        final confirm = find.byKey(
          const ValueKey('agent-access-change-confirm-button'),
        );
        await t.ensureVisible(confirm);
        await t.pumpAndSettle();
        expect(confirm.hitTestable(), findsOne);
      });
    }
  });
}
