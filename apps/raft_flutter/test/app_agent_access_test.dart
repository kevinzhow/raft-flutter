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
}
