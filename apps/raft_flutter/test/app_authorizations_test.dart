// W45-10-03: Settings › App authorizations lists the accounts connected for
// agents (Web 1.45 AuthorizedAccountsSections), each can be disconnected or
// signed out after a confirmation, and Edit agents chooses who uses it.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/app_authorizations.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

Map<String, Object?> account(
  String id, {
  String app = 'Notion',
  String appId = 'app-notion',
  String kind = 'personal',
  String? label,
  String status = 'ready',
  String authKind = 'oauth',
  bool allAgents = false,
  Map<String, Object?>? owner,
  List<String> agents = const [],
}) => {
  'connectionId': id,
  'app': {'id': appId, 'name': app, 'logoUrl': null},
  'name': null,
  'label': label,
  'kind': kind,
  'authKind': authKind,
  'owner': owner,
  'signedInBy': owner,
  'status': status,
  'allAgents': allAgents,
  'agents': [
    for (final agent in agents) {'agentId': agent, 'inExternalChannels': false},
  ],
  'createdAt': '2026-11-01T00:00:00.000Z',
};

Map<String, Object?> adminAccounts() => {
  'personalAccounts': true,
  'mine': [
    account('c-mine', label: 'me@acme.com', agents: ['agent-ada']),
  ],
  'shared': [
    account(
      'c-team',
      app: 'Linear',
      appId: 'app-linear',
      kind: 'shared',
      label: 'ops@acme.com',
      allAgents: true,
    ),
  ],
  'members': [
    account(
      'c-bob',
      label: 'bob@acme.com',
      owner: {'userId': 'bob', 'departed': false, 'displayName': 'Bob'},
      agents: ['agent-bea'],
    ),
  ],
};

class _Server extends ScreenFixtureClient {
  _Server(super.route) : super(user: const {'id': 'owner'}, server: 'server');

  final writes = <List<Object?>>[];
  var flagReads = 0, accountReads = 0;

  @override
  Future<dynamic> request(
    String method,
    String path, {
    dynamic data,
    Map<String, dynamic>? query,
    bool authorized = true,
    bool retried = false,
    UploadCancellation? cancellation,
    void Function(int, int)? onSendProgress,
    Map<String, dynamic>? headers,
    bool acceptServerExit = false,
    Duration? receiveTimeout,
  }) {
    if (path == flagPath) flagReads++;
    if (path == '/mcp/accounts') accountReads++;
    if (method != 'GET' && path != flagPath) writes.add([method, path, data]);
    return super.request(method, path, data: data, query: query);
  }
}

const flagPath = '/feature-flags/evaluate';

Map<String, Object?> flag({required bool on}) => {
  'evaluations': [
    {'key': 'mcp_personal_accounts', 'enabled': on},
  ],
};

/// What every page reads besides the accounts: the Server's accounts flag
/// (on) and the viewer's link previews.
Object? consents(String method, String path) => switch (path) {
  flagPath => flag(on: true),
  '/integrations/link-preview-consents' => {
    'allowed': <Object>[],
    'declined': <Object>[],
  },
  _ => null,
};

Future<WorkspaceController> mount(
  WidgetTester tester,
  ScreenFixtureClient client, {
  bool settle = true,
  Size size = const Size(1280, 900),
  double textScale = 1,
}) async {
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({
      'id': 'server',
      'name': 'Garden',
      'role': 'owner',
      'slug': 'garden',
    });
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: RaftToastHost(
        child: Scaffold(
          body: SingleChildScrollView(
            child: AppAuthorizationsView(controller: workspace),
          ),
        ),
      ),
    ),
  );
  settle ? await tester.pumpAndSettle() : await tester.pump();
  return workspace;
}

Finder key(String value) => find.byKey(ValueKey(value));

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an admin sees their, the team and members accounts', (
    tester,
  ) async {
    final client = _Server(
      (method, path, _) =>
          consents(method, path) ??
          (path == '/mcp/accounts' ? adminAccounts() : const <Object>[]),
    );
    await mount(tester, client);

    expect(find.text('Accounts you connected'), findsOneWidget);
    expect(find.text('Team accounts'), findsOneWidget);
    expect(find.text("Members' accounts"), findsOneWidget);
    expect(find.text('me@acme.com'), findsOneWidget);
    expect(find.text('bob@acme.com · Signed in by Bob'), findsOneWidget);
    expect(
      find.text('All agents · New agents get it too'),
      findsOneWidget,
      reason: 'the team default is used by every agent',
    );
    // An admin only disconnects another member's account; never edits it.
    expect(key('authorized-account-disconnect-c-bob'), findsOneWidget);
    expect(key('authorized-account-edit-c-bob'), findsNothing);
    expect(key('authorized-account-edit-c-team'), findsOneWidget);
    expect(key('authorized-account-disconnect-c-team'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets(
      'a 360px phone at ${scale}x stacks the actions under the account',
      (tester) async {
        final view = adminAccounts();
        view['mine'] = [
          account('c-old', label: 'old@acme.com', status: 'needs_auth'),
          account('c-mine', label: 'me@acme.com', agents: ['agent-ada']),
        ];
        (view['shared']! as List)
          ..clear()
          ..add(
            account(
              'c-team',
              app: 'Linear',
              appId: 'app-linear',
              kind: 'shared',
              label: 'ops@acme.com',
              status: 'needs_auth',
              allAgents: true,
            ),
          );
        final client = _Server(
          (method, path, _) =>
              consents(method, path) ??
              (path == '/mcp/accounts' ? view : const <Object>[]),
        );
        await mount(
          tester,
          client,
          size: const Size(360, 800),
          textScale: scale,
        );

        expect(tester.takeException(), isNull, reason: 'nothing overflows');
        final line = tester.getRect(find.text('old@acme.com'));
        final signIn = tester.getRect(key('authorized-account-sign-in-c-old'));
        expect(
          signIn.top,
          greaterThanOrEqualTo(line.bottom),
          reason: 'the actions sit under the account, not beside it',
        );
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }

  testWidgets('disconnecting a member account deletes it only once confirmed', (
    tester,
  ) async {
    var deleted = false;
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      if ((method, path) == ('DELETE', '/mcp/connections/c-bob')) {
        deleted = true;
        return null;
      }
      if (path == '/mcp/accounts') {
        final view = adminAccounts();
        if (deleted) view['members'] = <Object>[];
        return view;
      }
      return const <Object>[];
    });
    await mount(tester, client);

    await tap(tester, key('authorized-account-disconnect-c-bob'));
    expect(find.text("Disconnect Bob's Notion account?"), findsOneWidget);
    expect(client.writes, isEmpty, reason: 'nothing is sent before confirming');

    await tap(tester, find.widgetWithText(RaftButton, 'Cancel').last);
    expect(client.writes, isEmpty);

    await tap(tester, key('authorized-account-disconnect-c-bob'));
    await tap(tester, find.widgetWithText(RaftButton, 'Disconnect').last);
    expect(client.writes, [
      ['DELETE', '/mcp/connections/c-bob', null],
    ]);
    expect(find.text("Members' accounts"), findsNothing);
    expect(find.text('bob@acme.com · Signed in by Bob'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Edit agents replaces the agents of the account', (tester) async {
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      return switch ((method, path)) {
        ('GET', '/mcp/accounts') => adminAccounts(),
        ('GET', '/mcp/apps/app-notion/account-agents') => {
          'appId': 'app-notion',
          'personalAccounts': true,
          'agents': [
            {
              'agentId': 'agent-ada',
              'inExternalChannels': false,
              'appExplicitlyOff': false,
              'appEnabled': true,
              'personalAccount': {
                'isViewer': true,
                'ownerUserId': 'owner',
                'ownerDisplayName': 'Owner',
                'connectionId': 'c-mine',
              },
            },
            {
              'agentId': 'agent-bea',
              'inExternalChannels': true,
              'appExplicitlyOff': false,
              'appEnabled': true,
              'personalAccount': {
                'isViewer': false,
                'ownerUserId': 'bob',
                'ownerDisplayName': 'Bob',
                'connectionId': 'c-bob',
              },
            },
            {
              'agentId': 'agent-cal',
              'inExternalChannels': false,
              'appExplicitlyOff': true,
              'appEnabled': false,
              'personalAccount': null,
            },
          ],
        },
        ('PUT', '/mcp/connections/c-mine/agents') => {
          'connectionId': 'c-mine',
          'kind': 'personal',
          'allAgents': false,
          'agentIds': ['agent-ada', 'agent-bea'],
          'added': ['agent-bea'],
          'removed': <String>[],
          'moved': <Object>[],
        },
        _ => const <Object>[],
      };
    });
    await mount(tester, client);

    await tap(tester, key('authorized-account-edit-c-mine'));
    expect(find.text('Who uses your account'), findsOneWidget);
    expect(find.text('Notion · me@acme.com'), findsOneWidget);
    expect(find.text("Uses Bob's account"), findsOneWidget);
    expect(find.text('In external channels'), findsOneWidget);
    expect(find.text('The App is turned off for this agent'), findsOneWidget);

    // The App is off for this agent: a personal account can't turn it on.
    await tap(tester, key('mcp-account-picker-check-agent-cal'));
    await tap(tester, key('mcp-account-picker-check-agent-bea'));
    expect(find.text('agent-be will move to this account.'), findsOneWidget);
    expect(client.writes, isEmpty);

    await tap(tester, key('mcp-account-edit-save'));
    expect(client.writes, [
      [
        'PUT',
        '/mcp/connections/c-mine/agents',
        {
          'agentIds': ['agent-ada', 'agent-bea'],
        },
      ],
    ]);
    expect(key('mcp-account-edit-dialog'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a team account turns the App on for chosen agents without it', (
    tester,
  ) async {
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      return switch ((method, path)) {
        ('GET', '/mcp/accounts') => adminAccounts(),
        ('GET', '/mcp/apps/app-linear/account-agents') => {
          'appId': 'app-linear',
          'personalAccounts': true,
          'agents': [
            {
              'agentId': 'agent-dan',
              'inExternalChannels': false,
              'appExplicitlyOff': false,
              'appEnabled': false,
              'personalAccount': null,
              'sharedPin': null,
            },
          ],
        },
        _ => <String, Object?>{},
      };
    });
    await mount(tester, client);

    await tap(tester, key('authorized-account-edit-c-team'));
    expect(find.text('Who uses the team account'), findsOneWidget);
    expect(
      find.text(
        'This is the default: agents without an account picked use it.',
      ),
      findsOneWidget,
    );
    await tap(tester, key('mcp-account-picker-check-agent-dan'));
    expect(find.text('Also turns Linear on for agent-da.'), findsOneWidget);
    await tap(tester, key('mcp-account-edit-save'));
    expect(client.writes, [
      [
        'PUT',
        '/mcp/connections/c-team/agents',
        {
          'agentIds': ['agent-dan'],
        },
      ],
      [
        'PUT',
        '/mcp/agents/agent-dan/assignments/app-linear',
        {'enabled': true},
      ],
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('turning the App on stops when the server changes', (
    tester,
  ) async {
    final first = Completer<Object?>();
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      Map<String, Object?> off(String id) => {
        'agentId': id,
        'inExternalChannels': false,
        'appExplicitlyOff': false,
        'appEnabled': false,
        'personalAccount': null,
        'sharedPin': null,
      };
      return switch ((method, path)) {
        ('GET', '/mcp/accounts') => adminAccounts(),
        ('GET', '/mcp/apps/app-linear/account-agents') => {
          'appId': 'app-linear',
          'personalAccounts': true,
          'agents': [off('agent-dan'), off('agent-eve')],
        },
        ('PUT', '/mcp/agents/agent-dan/assignments/app-linear') => first.future,
        _ => <String, Object?>{},
      };
    });
    final workspace = await mount(tester, client);

    await tap(tester, key('authorized-account-edit-c-team'));
    await tap(tester, key('mcp-account-picker-check-agent-dan'));
    await tap(tester, key('mcp-account-picker-check-agent-eve'));
    await tester.tap(key('mcp-account-edit-save'));
    await tester.pump();
    await tester.pump();
    expect(client.writes.last, [
      'PUT',
      '/mcp/agents/agent-dan/assignments/app-linear',
      {'enabled': true},
    ]);

    workspace
      ..server = RaftRecord({'id': 'other', 'name': 'Other', 'role': 'owner'})
      ..notifyListeners();
    await tester.pump();
    first.complete(<String, Object?>{});
    await tester.pumpAndSettle();
    expect(
      client.writes.map((write) => write[1]),
      isNot(contains('/mcp/agents/agent-eve/assignments/app-linear')),
      reason: 'no write goes out after the server changed',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a team OAuth account signs out after a confirmation', (
    tester,
  ) async {
    final client = _Server(
      (method, path, _) =>
          consents(method, path) ??
          (path == '/mcp/accounts' ? adminAccounts() : null),
    );
    await mount(tester, client);

    await tap(tester, key('authorized-account-actions-c-team'));
    await tap(tester, find.text('Sign out').last);
    expect(find.text('Sign out of ops@acme.com?'), findsOneWidget);
    expect(client.writes, isEmpty);
    await tap(tester, find.widgetWithText(RaftButton, 'Sign out').last);
    expect(client.writes, [
      ['DELETE', '/mcp/apps/app-linear/connections/c-team/oauth', null],
    ]);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('accounts stay hidden while the server has them off', (
    tester,
  ) async {
    final client = _Server(
      (method, path, _) =>
          consents(method, path) ??
          (path == '/mcp/accounts'
              ? {'mine': <Object>[], 'personalAccounts': false}
              : null),
    );
    await mount(tester, client);
    expect(find.text('Accounts you connected'), findsNothing);
    expect(find.text('No link previews yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a member with no account is told where to connect one', (
    tester,
  ) async {
    final client = _Server(
      (method, path, _) =>
          consents(method, path) ??
          (path == '/mcp/accounts'
              ? {'mine': <Object>[], 'personalAccounts': true}
              : null),
    );
    await mount(tester, client);
    expect(find.text('Accounts you connected'), findsOneWidget);
    expect(find.text('Team accounts'), findsNothing);
    expect(
      find.textContaining("You haven't connected an account of your own"),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('with the accounts flag off nothing is read or waited on', (
    tester,
  ) async {
    final answer = Completer<Object?>();
    final client = _Server((method, path, _) {
      if (path == flagPath) return answer.future;
      return consents(method, path) ?? adminAccounts();
    });
    await mount(tester, client, settle: false);
    await tester.pump();
    expect(client.flagReads, 1);
    expect(
      find.byType(RaftSpinner),
      findsNothing,
      reason: 'no spinner while the flag is read',
    );
    answer.complete(flag(on: false));
    await tester.pumpAndSettle();
    expect(client.accountReads, 0, reason: 'GET /mcp/accounts is never sent');
    expect(find.byType(RaftSpinner), findsNothing);
    expect(find.text('Accounts you connected'), findsNothing);
    expect(find.text('No link previews yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a server without accounts (404) shows only link previews', (
    tester,
  ) async {
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      if (path == '/mcp/accounts') {
        throw const RaftApiException('Not found', status: 404);
      }
      return null;
    });
    await mount(tester, client);
    expect(find.text("Couldn't load the accounts."), findsNothing);
    expect(find.text('Accounts you connected'), findsNothing);
    expect(find.text('No link previews yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a failed read offers Retry', (tester) async {
    var fail = true;
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      if (path == '/mcp/accounts') {
        if (fail) throw const RaftApiException('down', status: 500);
        return adminAccounts();
      }
      return null;
    });
    await mount(tester, client);
    expect(find.text("Couldn't load the accounts."), findsOneWidget);
    fail = false;
    await tap(tester, find.text('Retry'));
    expect(find.text('me@acme.com'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('an answer for the previous server is dropped', (tester) async {
    final first = Completer<Object?>();
    var reads = 0;
    final client = _Server((method, path, _) {
      if (consents(method, path) case final answer?) return answer;
      if (path == '/mcp/accounts') {
        return ++reads == 1 ? first.future : ScreenFixtureClient.pending;
      }
      return null;
    });
    final workspace = await mount(tester, client, settle: false);
    workspace
      ..server = RaftRecord({'id': 'other', 'name': 'Other', 'role': 'owner'})
      ..notifyListeners();
    await tester.pump();
    first.complete(adminAccounts());
    await tester.pump();
    await tester.pump();
    expect(reads, 2, reason: 'the new server is read again');
    expect(find.text('me@acme.com'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'link previews render above connected accounts, toggle inline, and open multi-domain popover',
    (tester) async {
      var alphaAllowed = true;
      var failBeta = false;
      final client = _Server((method, path, _) {
        if (path == flagPath) return flag(on: true);
        if (path == '/mcp/accounts') return adminAccounts();
        if ((method, path) == ('GET', '/integrations/link-preview-consents')) {
          return {
            'allowed': [
              if (alphaAllowed)
                {
                  'app': {'id': 'app-alpha', 'name': 'Hands', 'icon': null},
                  'origin': 'https://hands.build',
                  'additional_origins': [
                    'https://docs.hands.build',
                    'https://hands.build',
                    'not-a-url',
                    'https://status.hands.build',
                  ],
                  'granted_at': '2026-12-01T10:00:00.000Z',
                },
            ],
            'declined': [
              if (!alphaAllowed)
                {
                  'app': {'id': 'app-alpha', 'name': 'Hands', 'icon': null},
                  'origin': 'https://hands.build',
                  'additional_origins': [
                    'https://docs.hands.build',
                    'https://status.hands.build',
                  ],
                  'declined_at': '2026-12-01T10:00:00.000Z',
                },
              {
                'app': {'id': 'app-beta', 'name': 'Acme', 'icon': null},
                'origin': 'https://acme.test',
                'declined_at': '2026-12-02T10:00:00.000Z',
              },
            ],
          };
        }
        if ((method, path) ==
            ('POST', '/integrations/clients/app-alpha/link-preview-decline')) {
          alphaAllowed = false;
          return {'ok': true};
        }
        if ((method, path) ==
            ('POST', '/integrations/clients/app-beta/link-preview-consent')) {
          if (failBeta) {
            throw const RaftApiException('gone', status: 409);
          }
          return {'ok': true};
        }
        return const <Object>[];
      });

      await mount(tester, client);

      // Link previews sit above Connected accounts.
      final previewsRect = tester.getRect(key('link-previews'));
      final accountsRect = tester.getRect(key('app-authorizations-accounts'));
      expect(previewsRect.bottom, lessThanOrEqualTo(accountsRect.top));

      // Rows are sorted alphabetically: Acme before Hands.
      expect(
        tester.getTopLeft(find.text('Acme')).dy,
        lessThan(tester.getTopLeft(find.text('Hands')).dy),
      );
      expect(
        find.text('acme.test links show only the address'),
        findsOneWidget,
      );

      // Multi-origin trigger opens popover listing primary + additional hosts.
      expect(find.text('2 more domains'), findsOneWidget);
      await tap(tester, key('link-preview-more-sites-app-alpha'));
      expect(key('link-preview-sites-app-alpha'), findsOneWidget);
      expect(find.text('hands.build'), findsOneWidget);
      expect(find.text('docs.hands.build'), findsOneWidget);
      expect(find.text('status.hands.build'), findsOneWidget);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      // Turning Hands off sends decline and keeps Hands below Acme.
      await tap(tester, key('link-preview-switch-app-alpha'));
      expect(
        client.writes.any(
          (w) =>
              w[0] == 'POST' &&
              w[1] == '/integrations/clients/app-alpha/link-preview-decline',
        ),
        isTrue,
      );
      expect(
        tester.getTopLeft(find.text('Acme')).dy,
        lessThan(tester.getTopLeft(find.text('Hands')).dy),
      );

      // A 409 unavailable refusal reverts the switch and shows the status line.
      failBeta = true;
      await tap(tester, key('link-preview-switch-app-beta'));
      expect(key('link-preview-switch-status-app-beta'), findsOneWidget);
      expect(
        find.text('Acme can’t show link previews on this server.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
