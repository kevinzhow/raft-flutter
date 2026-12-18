// What an installed App can see and what it keeps (Web 1.45 features/apps:
// InstalledAppPrivacy.tsx, appPrivacyLines.ts, App detail v6). The installed
// detail is driven over a fake HTTP transport, so the lines come from the
// installation as the server reads it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/app_install_expectation.dart';
import 'package:raft_flutter/features/app_notifications_catalog.dart';
import 'package:raft_flutter/features/connected_app_consent.dart';
import 'package:raft_flutter/features/connected_app_editor.dart'
    show toggleNotificationGroup;
import 'package:raft_flutter/features/installed_app_privacy.dart';
import 'package:raft_flutter/features/management_support.dart'
    show pageIdentity, writePageSnapshot;
import 'package:raft_flutter/features/integrations_views.dart';
import 'package:raft_ui/raft_ui.dart';

import 'support/integ_fixture.dart';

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
  group('the lines it can see', () {
    test('login scopes: name first, one line for agent messaging, none for '
        'openid, an unknown one by its name, an update\'s additions '
        'marked', () {
      final lines = appPrivacySeesLines(
        [
          'agent:notification:write',
          'openid',
          'identity',
          'profile',
          'agent:event:write',
          'future:scope',
        ],
        pending: ['email', 'profile', 'app:read'],
      );
      expect(
        [for (final line in lines) line.text],
        [
          'Your name and avatar',
          'Which server you’re on',
          'Send messages to the agent you authorize',
          'Another permission: {name}',
          'Your email address',
          'Which Apps this server has',
        ],
      );
      expect(lines[3].name, 'future:scope');
      expect(
        [for (final line in lines) line.awaitingApproval],
        [false, false, false, false, true, true],
      );
    });

    test('data groups in their order, an update\'s additions marked', () {
      final lines = appPrivacyReadsLines(
        ['channel', 'server', 'mystery'],
        pending: ['agent_reminder_write', 'server'],
      );
      expect(
        [for (final line in lines) line.text],
        [
          'The server and members’ roles',
          'The channel list',
          'Another permission: {name}',
          'Agent reminders (it can set them)',
        ],
      );
      expect(
        [for (final line in lines) line.awaitingApproval],
        [false, false, false, true],
      );
    });

    test('v1.71.2 data groups server_admins and bot_tasks render privacy lines and write-group labels', () {
      final lines = appPrivacyReadsLines(
        ['server_admins'],
        pending: ['bot_tasks'],
      );
      expect(
        [for (final line in lines) line.text],
        [
          'Which people are the server’s owners and admins',
          'Tasks (it can create them in channels it has joined, and assign and update the ones it created)',
        ],
      );
      expect([for (final line in lines) line.awaitingApproval], [false, true]);
      expect(isAppWriteGroup('agent_reminder_write'), isTrue);
      expect(isAppWriteGroup('bot_tasks'), isTrue);
      expect(isAppWriteGroup('server_admins'), isFalse);
      expect(appNotificationEventGroups['agent.removed'], ['agent']);
      expect(appNotificationEventLabels['agent.removed'], 'Agent removed');

      final cleared = toggleNotificationGroup(
        ['agent', 'agent_runtime_control', 'server_admins'],
        ['agent.removed', 'agent.status_changed'],
        'agent',
        false,
      );
      expect(cleared.groups, ['server_admins']);
      expect(cleared.events, isEmpty);
    });

    testWidgets(
      'ConnectedAppPermissionSet formats server_admins as read and bot_tasks as write without · read',
      (t) async {
        await _pump(
          t,
          const ConnectedAppPermissionSet(
            permissions: AppInstallExpectation(
              scopes: [],
              groups: ['server_admins', 'bot_tasks'],
            ),
          ),
        );
        expect(find.text('Owners and admins · read'), findsOneWidget);
        expect(
          find.text('See which people are owners and admins of this server'),
          findsOneWidget,
        );
        expect(find.text('Tasks'), findsOneWidget);
        expect(find.text('Tasks · read'), findsNothing);
        expect(
          find.text(
            'Create tasks as the App in channels it has joined, and assign and update the ones it created',
          ),
          findsOneWidget,
        );
      },
    );

    test('an update waiting is read only while approval is required', () {
      final waiting = InstalledAppAccess.of({
        'approved_scopes': ['profile'],
        'approved_groups': ['server'],
        'requested_scopes': ['email'],
        'requested_groups': ['channel'],
        'approval_required': true,
      });
      expect(waiting.pendingScopes, ['email']);
      expect(waiting.pendingGroups, ['channel']);
      final settled = InstalledAppAccess.of({
        'approved_scopes': ['profile'],
        'requested_scopes': ['email'],
        'approval_required': false,
      });
      expect(settled.pendingScopes, isNull);
      expect(settled.approvedGroups, isEmpty);
    });
  });

  group('the privacy cards', () {
    final access = InstalledAppAccess.of({
      'approved_scopes': ['openid', 'profile'],
      'approved_groups': <String>[],
      'requested_scopes': ['profile', 'email'],
      'requested_groups': ['channel'],
      'approval_required': true,
    });

    testWidgets('a manager reads what it can see, with messages and files '
        'out of reach and what an update adds marked', (t) async {
      await _pump(
        t,
        InstalledAppPrivacy(
          canManage: true,
          access: access,
          developer: 'Labs',
          dataAccessSummary: 'We keep your name for 30 days.',
          privacyPolicyUrl: 'https://example.com/privacy',
        ),
      );
      expect(find.text('Privacy and permissions'), findsOne);
      expect(find.text('What it can see in Raft'), findsOne);
      expect(find.text('Raft checks it against what was approved'), findsOne);
      expect(find.text('Your name and avatar'), findsOne);
      expect(find.text('Your email address'), findsOne);
      expect(find.text('Awaiting approval'), findsNWidgets(2));
      expect(find.text('Can’t see'), findsNWidgets(2));
      expect(
        find.text('Without anyone signing in, it can also read:'),
        findsOne,
      );
      expect(find.text('The channel list'), findsOne);
      expect(find.text('What it keeps itself'), findsOne);
      expect(find.text('Stated by Labs'), findsOne);
      expect(find.text('We keep your name for 30 days.'), findsOne);
      expect(
        find.byKey(const ValueKey('connected-app-privacy-policy-link')),
        findsOne,
      );
    });

    testWidgets('an App that posts as an account here reads where that '
        'account is', (t) async {
      await _pump(
        t,
        InstalledAppPrivacy(
          canManage: true,
          access: InstalledAppAccess.of({
            'approved_scopes': ['profile'],
          }),
          developer: 'Labs',
          dataAccessSummary: null,
          senderHandle: 'acme',
        ),
      );
      expect(
        find.text('Only in channels @acme is invited to, and DMs sent to it'),
        findsNWidgets(2),
      );
      expect(find.text('Can’t see'), findsNothing);
      expect(
        find.text('Without anyone signing in, it reads nothing here.'),
        findsOne,
      );
      expect(find.text('The developer hasn’t said.'), findsOne);
      expect(
        find.byKey(const ValueKey('connected-app-privacy-policy-link')),
        findsNothing,
      );
    });

    testWidgets('anyone else reads only what it keeps', (t) async {
      await _pump(
        t,
        InstalledAppPrivacy(
          canManage: false,
          access: access,
          developer: 'Labs',
          dataAccessSummary: 'Nothing kept.',
        ),
      );
      expect(find.text('What it can see in Raft'), findsNothing);
      expect(find.text('Nothing kept.'), findsOne);
    });

    testWidgets('until the installation is read, only what it keeps', (
      t,
    ) async {
      await _pump(
        t,
        const InstalledAppPrivacy(
          canManage: true,
          access: null,
          developer: 'Labs',
          dataAccessSummary: null,
        ),
      );
      expect(find.text('What it can see in Raft'), findsNothing);
      expect(find.text('What it keeps itself'), findsOne);
    });

    for (final scale in [1.0, 3.1]) {
      testWidgets('fits a phone at text scale $scale', (t) async {
        await _pump(
          t,
          InstalledAppPrivacy(
            canManage: true,
            access: access,
            developer: 'A developer with a long name, Incorporated',
            dataAccessSummary: 'We keep your name for 30 days.',
            privacyPolicyUrl: 'https://example.com/privacy',
            senderHandle: 'a-rather-long-bot-handle',
          ),
          size: const Size(360, 800),
          textScale: scale,
        );
        expect(t.takeException(), isNull, reason: 'nothing overflows');
      });
    }
  });

  testWidgets('the installed detail shows it, from the installation as the '
      'server reads it', (t) async {
    await _openInstalled(t);
    expect(find.text('What it can see in Raft'), findsOne);
    expect(find.text('Your name and avatar'), findsOne);
    expect(find.text('The server and members’ roles'), findsOne);
    expect(find.text('Keeps nothing.'), findsOne);
  });

  testWidgets('a revisit shows it from the installation last read, on the '
      'first frame and when reading it again fails', (t) async {
    final read = Completer<Object?>();
    await _openInstalled(
      t,
      cached: true,
      installation: () => read.future,
      settle: false,
    );
    expect(find.text('What it can see in Raft'), findsOne);
    expect(find.text('Your name and avatar'), findsOne);
    read.complete(const IntegReply(500, {'error': 'boom'}));
    await t.pumpAndSettle();
    expect(find.text('What it can see in Raft'), findsOne);
    expect(find.text('The server and members’ roles'), findsOne);
  });
}

const _installation = {
  'requested_groups': <String>[],
  'approved_groups': ['server'],
  'approved_scopes': ['openid', 'profile'],
  'subscribed_events': <String>[],
  'effective_groups': ['server'],
  'effective_events': <String>[],
  'app_review_pending': false,
  'approval_required': false,
};

/// Opens app1's installed detail; [cached]: the installation was read on an
/// earlier visit. [installation] answers each read of it now.
Future<void> _openInstalled(
  WidgetTester t, {
  bool cached = false,
  FutureOr<Object?> Function()? installation,
  bool settle = true,
}) async {
  t.view.physicalSize = const Size(1280, 2400);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final (w, a) = (await t.runAsync(() => integFixture('owner')))!;
  addTearDown(w.dispose);
  a.routes['GET /integrations/marketplace'] = (_) => [
    {
      'id': 'app1',
      'clientId': 'client_app1',
      'name': 'Acme',
      'description': 'desc',
      'category': 'Developer Tools',
      'publisherName': 'Labs',
      'homepageUrl': 'https://example.com',
      'returnUrl': 'https://example.com/cb',
      'allowedScopes': ['openid', 'profile'],
      'installedAt': '2026-12-01T00:00:00.000Z',
      'installationId': 'inst1',
      'privateShared': false,
      'publishStatus': 'published',
      'appNotificationGroups': <String>[],
      'appNotificationEvents': <String>[],
      'dataAccessSummary': 'Keeps nothing.',
    },
  ];
  a.routes['GET /integrations/clients'] = (_) => <dynamic>[];
  a.routes['GET /integrations/overview'] = (_) => <dynamic>[];
  a.routes['GET /integrations/marketplace/app1/install/app-notifications'] = (
    _,
  ) => installation?.call() ?? _installation;
  if (cached) {
    writePageSnapshot(w, 'integrations:installed:app1', pageIdentity(w), {
      'state': _installation,
      'textConsent': false,
    });
  }
  await t.pumpWidget(integHost(IntegrationsView(controller: w)));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('connected-apps-tab-yours')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('connected-app-item-app1')));
  if (settle) {
    await t.pumpAndSettle();
  } else {
    // The detail's first frame, and its dialog's way in.
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }
  expect(
    find.byKey(const ValueKey('connected-app-installed-detail')),
    findsOne,
  );
}
