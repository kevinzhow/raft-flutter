// Web 1.45 McpAppDetail, McpAppMemberAccounts, McpAppServerInformation and
// mcpAppTabs.ts: while the Server's MCP App accounts are on
// (`mcp_personal_accounts`), a member's connected-service card opens the App's
// details read-only: Overview alone (no tab row), the accounts their agents
// use and their own accounts to manage, its tools and its basic information.
// An App manager still gets the editor.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/mcp_app_editor.dart';
import 'package:raft_ui/raft_ui.dart';

import 'parity/cases/screens/screen_fixture.dart';

final _listItem = {
  'id': 'notion-app',
  'name': 'Notion',
  'description': 'Docs and wikis',
  'source': {'kind': 'template', 'templateKey': 'notion'},
  'status': {'defaultConnectionStatus': 'connected'},
};

/// One `myAgents` entry: the Agent and the account it uses now.
Map<String, Object?> _uses(String agentId, [Map<String, Object?>? account]) => {
  'agentId': agentId,
  'account': account,
};

/// A member's own account on the App view (`connections`, which for a member
/// holds only their own).
Map<String, Object?> _mine(
  String id, {
  String label = 'me@acme.com',
  String status = 'ready',
  List<String> agents = const [],
  String? owner = 'ada',
}) => {
  'id': id,
  'name': null,
  'accountLabel': label,
  'authKind': 'oauth',
  'isServerDefault': false,
  'status': status,
  'headerNames': <String>[],
  'lastCheckedAt': null,
  'lastError': null,
  'ownerKind': 'personal',
  'owner': owner == null
      ? null
      : {'userId': owner, 'departed': false, 'displayName': 'Ada'},
  'agents': [
    for (final agent in agents) {'agentId': agent, 'inExternalChannels': false},
  ],
  'createdAt': '2026-11-01T00:00:00.000Z',
};

Map<String, Object?> _view({
  String authKind = 'oauth',
  bool membersCanConnect = true,
  List<Object?> myAgents = const [],
  List<Object?> connections = const [],
}) => {
  'id': 'notion-app',
  'kind': 'mcp',
  'profile': {
    'name': 'Notion',
    'description': 'Docs and wikis',
    'homepageUrl': 'https://notion.so',
    'logoUrl': null,
    'category': 'Productivity & Collaboration',
    'whenToUse': 'Find and update team docs.',
  },
  'source': {
    'kind': 'template',
    'templateKey': 'notion',
    'maintainedByRaft': true,
    'publisherName': 'Notion Labs',
  },
  'server': {
    'endpointUrl': 'https://mcp.notion.com/mcp',
    'authKind': authKind,
    'requiredHeaderNames': <String>[],
    'health': {'status': 'reachable', 'latencyMs': 80, 'checkedAt': null},
    'toolCount': 3,
    'tools': [
      {
        'name': 'search',
        'description': 'Search pages\nLong text for the model.',
        'annotations': {'readOnlyHint': true},
      },
      {
        'name': 'update_page',
        'description': 'Update a page',
        'annotations': {'readOnlyHint': false},
      },
      {'name': 'misc'},
    ],
  },
  'connections': connections,
  'myAgents': myAgents,
  'membersCanConnect': membersCanConnect,
  'personalAccounts': true,
  'viewer': {'canManage': false},
};

/// The agents the viewer can find, for their display names.
final _agents = [
  {'id': 'agent-ada', 'name': 'ada', 'displayName': 'Ada'},
  {'id': 'agent-bea', 'name': 'bea', 'displayName': 'Bea'},
  {'id': 'agent-cal', 'name': 'cal', 'displayName': 'Cal'},
];

Map<String, Object?> _accounts(bool on) => {
  'evaluations': [
    {'key': 'mcp_personal_accounts', 'enabled': on},
  ],
};

/// Records every write and the addresses opened in Raft Web.
class _Member extends ScreenFixtureClient {
  _Member(super.route) : super(user: const {'id': 'ada'}, server: 'workspace');

  final writes = <List<Object?>>[];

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
    if (method != 'GET' && path != '/feature-flags/evaluate') {
      writes.add([method, path, data]);
    }
    return super.request(method, path, data: data, query: query);
  }
}

/// The addresses `managementLaunch` opened (Raft Web's sign-in hop).
List<String> _launched(WidgetTester tester) {
  final opened = <String>[];
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
    call,
  ) async {
    if (call.method == 'launch') {
      opened.add((call.arguments as Map)['url'] as String);
    }
    return true;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      null,
    ),
  );
  return opened;
}

/// [flags] answers the feature flag reads (else MCP App accounts are
/// [accounts]); [view] is what `GET /mcp/apps/notion-app` answers. [writes]
/// answers a write ahead of everything else: a `Future` that never completes
/// holds it in flight, a throw fails it.
Future<(_Member, WorkspaceController)> _mount(
  WidgetTester tester, {
  String role = 'member',
  bool accounts = true,
  Object? Function()? flags,
  Object? Function()? view,
  Object? Function(String method, String path)? writes,
  Size size = const Size(1280, 900),
  double textScale = 1,
}) async {
  final client = _Member((method, route, query) {
    if (method != 'GET' && route != '/feature-flags/evaluate') {
      if (writes?.call(method, route) case final answer?) return answer;
    }
    return switch ((method, route)) {
      ('POST', '/feature-flags/evaluate') =>
        flags?.call() ?? _accounts(accounts),
      (_, '/mcp/apps') => {
        'apps': [_listItem],
      },
      (_, '/mcp/apps/notion-app') => view?.call() ?? _view(),
      (_, '/agents') => _agents,
      (_, '/integrations/marketplace/listings') => {'items': [], 'total': 0},
      _ => const <Object?>[],
    };
  });
  final workspace = WorkspaceController(client)
    ..server = RaftRecord({
      'id': 'workspace',
      'slug': 'garden',
      'name': 'Garden',
      'role': role,
    });
  addTearDown(workspace.dispose);
  addTearDown(client.dispose);
  await tester.runAsync(
    () => workspace.entityDirectory.refresh(WorkspaceEntityKind.agents),
  );
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: raftTheme().copyWith(platform: TargetPlatform.linux),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: RaftToastHost(
        child: Scaffold(body: AppsRoute(workspace: workspace)),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return (client, workspace);
}

/// The member moves to another Server while the page stays.
void _switchServer(
  ScreenFixtureClient client,
  WorkspaceController workspace,
  String id,
) {
  client.selectServer(id);
  workspace
    ..server = RaftRecord({'id': id, 'slug': id, 'name': id, 'role': 'member'})
    ..notifyListeners();
}

final _card = find.byKey(const ValueKey('connected-app-item-notion-app'));
final _detail = find.byKey(const ValueKey('mcp-app-detail'));

Finder _inDetail(Finder matching) =>
    find.descendant(of: _detail, matching: matching);

Finder _key(String value) => find.byKey(ValueKey(value));

/// Opens the App's details from its card.
Future<void> _open(WidgetTester tester) async {
  // With larger text on a phone the card can start below the fold.
  await tester.ensureVisible(_card);
  await tester.pumpAndSettle();
  await tester.tap(_card, warnIfMissed: false);
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// 90 characters: an account label is the server's data, not a fixture, and
/// a confirmation that names it must hold any length.
const _longLabel =
    'ada.lovelace+notion-production-worker'
    '@an-exceedingly-long-corporate-subdomains.example.com';

/// A button of the open confirmation, by its label.
Finder _confirmButton(String label) => find.descendant(
  of: find.byType(RaftFormDialog),
  matching: find.widgetWithText(RaftButton, label),
);

/// Both of a confirmation's buttons stay on the screen and take a tap, at
/// every text size: a member who cannot reach Disconnect cannot disconnect.
void _confirmationFits(WidgetTester tester, String submit, Size window) {
  expect(tester.takeException(), isNull, reason: 'nothing overflows');
  for (final label in ['Cancel', submit]) {
    final button = _confirmButton(label);
    expect(button, findsOneWidget, reason: '$label is built');
    final rect = tester.getRect(button);
    expect(
      rect.top >= 0 &&
          rect.left >= 0 &&
          rect.bottom <= window.height &&
          rect.right <= window.width,
      isTrue,
      reason:
          '$label at $rect is outside the ${window.width}x'
          '${window.height} window',
    );
    expect(
      button.hitTestable(),
      findsOneWidget,
      reason: '$label is not hit-testable',
    );
  }
}

void main() {
  testWidgets("a member reads a connected service's details", (tester) async {
    await _mount(tester);
    await _open(tester);

    expect(_detail, findsOneWidget);
    // Beside the list, as every App's details on the Apps page.
    expect(find.byKey(const ValueKey('app-detail-panel')), findsOneWidget);
    expect(tester.widget<RaftAppCard>(_card).selected, isTrue);
    // The head: when to use it and who makes it.
    expect(_inDetail(find.text('Find and update team docs.')), findsOneWidget);
    expect(_inDetail(find.text('Notion Labs')), findsOneWidget);
    expect(_inDetail(find.text('Docs and wikis')), findsOneWidget);
    // Its tools, grouped by what the server says they do.
    expect(_inDetail(find.text('Tools')), findsOneWidget);
    expect(_inDetail(find.text('Reachable')), findsOneWidget);
    expect(_inDetail(find.text('3 tools')), findsOneWidget);
    expect(_inDetail(find.text('Read-only')), findsOneWidget);
    expect(_inDetail(find.text('Makes changes')), findsOneWidget);
    expect(_inDetail(find.text('Not marked by the server')), findsOneWidget);
    expect(_inDetail(find.text('search')), findsOneWidget);
    expect(_inDetail(find.text('Search pages')), findsOneWidget);
    // Basic information: where it connects and how it signs in.
    expect(_inDetail(find.text('Basic information')), findsOneWidget);
    expect(_inDetail(find.text('https://mcp.notion.com/mcp')), findsOneWidget);
    expect(_inDetail(find.text('Maintained by Raft')), findsOneWidget);
    expect(_inDetail(find.text('OAuth sign-in')), findsOneWidget);
    // A member has Overview alone: no tab row, nothing to edit.
    expect(_inDetail(find.text('Sharing')), findsNothing);
    expect(_inDetail(find.byType(EditableText)), findsNothing);
    expect(_inDetail(find.text('Delete')), findsNothing);
    expect(_inDetail(find.text('Refresh tools')), findsNothing);
    expect(find.byType(McpAppEditor), findsNothing);

    await tester.tap(find.byKey(const ValueKey('app-detail-panel-close')));
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
  });

  testWidgets('with MCP App accounts off a member\'s card opens nothing', (
    tester,
  ) async {
    final (client, _) = await _mount(tester, accounts: false);
    await _open(tester);
    expect(_detail, findsNothing);
    expect(client.requests.where((r) => r.contains('/mcp/apps/')), isEmpty);
  });

  testWidgets('an App manager still opens the editor', (tester) async {
    await _mount(tester, role: 'owner');
    await _open(tester);
    expect(find.byType(McpAppEditor), findsOneWidget);
    expect(_detail, findsNothing);
  });

  testWidgets(
    "another Server's late MCP App accounts answer doesn't open details here",
    (tester) async {
      final slow = Completer<Object?>();
      var server = 'workspace';
      final (client, workspace) = await _mount(
        tester,
        flags: () => server == 'workspace' ? slow.future : _accounts(false),
      );
      server = 'other';
      _switchServer(client, workspace, 'other');
      await tester.pumpAndSettle();
      // The first Server's answer (accounts on there) lands only now.
      slow.complete(_accounts(true));
      await tester.pumpAndSettle();
      await _open(tester);
      expect(_detail, findsNothing);
      expect(client.requests.where((r) => r.contains('/mcp/apps/')), isEmpty);
    },
  );

  testWidgets('a Server switch closes the details it had open', (tester) async {
    final (client, workspace) = await _mount(tester);
    await _open(tester);
    expect(_detail, findsOneWidget);
    _switchServer(client, workspace, 'other');
    await tester.pumpAndSettle();
    expect(_detail, findsNothing);
    // Nor is the other Server asked for this one's App.
    expect(
      client.requests.where((r) => r == 'GET /mcp/apps/notion-app'),
      hasLength(1),
    );
  });

  testWidgets('each of the member\'s agents says which account it uses', (
    tester,
  ) async {
    await _mount(
      tester,
      view: () => _view(
        myAgents: [
          _uses('agent-ada', {
            'kind': 'personal',
            'connectionId': 'c-mine',
            'name': null,
            'label': 'me@acme.com',
            'ownerUserId': 'ada',
            'ownerDisplayName': 'Ada',
          }),
          _uses('agent-bea', {
            'kind': 'shared',
            'name': 'Team Notion',
            'label': 'ops@acme.com',
          }),
          _uses('agent-cal', {
            'kind': 'personal',
            'name': null,
            'label': 'bob@acme.com',
            'ownerUserId': 'bob',
            'ownerDisplayName': 'Bob',
          }),
          _uses('agent-dee'),
        ],
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
    );
    await _open(tester);

    expect(_inDetail(find.text('Accounts')), findsOneWidget);
    expect(
      _inDetail(
        find.text(
          'An agent you give your own account uses it. Below, each of your '
          'agents shows the account it uses.',
        ),
      ),
      findsOneWidget,
    );
    expect(_inDetail(find.text('Your agents')), findsOneWidget);
    // The agent's display name comes from the directory; an agent it does not
    // know is named by its id.
    void says(String agentId, String name, String account) {
      final row = _key('mcp-member-agent-$agentId');
      expect(row, findsOneWidget, reason: agentId);
      expect(
        find.descendant(of: row, matching: find.text(name)),
        findsOneWidget,
        reason: agentId,
      );
      expect(
        find.descendant(of: row, matching: find.text(account)),
        findsOneWidget,
        reason: agentId,
      );
    }

    says('agent-ada', 'Ada', 'Your account · me@acme.com');
    says('agent-bea', 'Bea', 'Team account · ops@acme.com');
    says('agent-cal', 'Cal', "Bob's account · bob@acme.com");
    says('agent-dee', 'agent-de', 'No account it can use');

    // Their own account, with who uses it and what they can do to it.
    expect(_inDetail(find.text('Your accounts')), findsOneWidget);
    expect(_inDetail(find.text('me@acme.com')), findsOneWidget);
    expect(_inDetail(find.text('Your account')), findsOneWidget);
    expect(_key('mcp-account-edit-c-mine'), findsOneWidget);
    expect(_key('mcp-member-account-connect'), findsOneWidget);
  });

  testWidgets('a member with no agents of their own is told so', (
    tester,
  ) async {
    await _mount(tester, view: () => _view());
    await _open(tester);
    expect(
      _inDetail(find.text("You don't have agents of your own yet.")),
      findsOneWidget,
    );
    // No accounts of their own: no second list, nothing to manage.
    expect(_inDetail(find.text('Your accounts')), findsNothing);
    expect(_key('mcp-account-edit-c-mine'), findsNothing);
  });

  testWidgets('an app the members cannot connect says so and offers nothing', (
    tester,
  ) async {
    await _mount(tester, view: () => _view(membersCanConnect: false));
    await _open(tester);
    expect(
      _inDetail(find.text('Only admins connect accounts for this app.')),
      findsOneWidget,
    );
    expect(_key('mcp-member-account-connect'), findsNothing);
  });

  testWidgets('an app that needs no sign-in has no accounts at all', (
    tester,
  ) async {
    await _mount(
      tester,
      view: () => _view(
        authKind: 'none',
        myAgents: [_uses('agent-ada')],
        connections: [_mine('c-mine')],
      ),
    );
    await _open(tester);
    expect(_inDetail(find.text('Basic information')), findsOneWidget);
    expect(_inDetail(find.text('Accounts')), findsNothing);
    expect(_inDetail(find.text('Your agents')), findsNothing);
    expect(_key('mcp-member-account-connect'), findsNothing);
  });

  testWidgets('an expired sign-in says so and offers Sign in again', (
    tester,
  ) async {
    await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', status: 'needs_auth', agents: ['agent-ada']),
        ],
      ),
    );
    final opened = _launched(tester);
    await _open(tester);

    expect(_inDetail(find.text('Sign-in expired')), findsOneWidget);
    expect(_inDetail(find.text('You can sign in again')), findsOneWidget);
    expect(_key('mcp-account-edit-c-mine'), findsNothing);
    await _tap(tester, _key('mcp-account-sign-in-c-mine'));
    expect(opened, ['https://parity-fixture.invalid/s/garden/apps']);
  });

  testWidgets('Use my account opens the sign-in in Raft Web', (tester) async {
    await _mount(tester);
    final opened = _launched(tester);
    await _open(tester);
    await _tap(tester, _key('mcp-member-account-connect'));
    expect(opened, ['https://parity-fixture.invalid/s/garden/apps']);
  });

  testWidgets('Edit opens who uses the account', (tester) async {
    await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-edit-c-mine'));
    expect(find.text('Who uses your account'), findsOneWidget);
    expect(find.text('Notion · me@acme.com'), findsOneWidget);
  });

  testWidgets('Disconnect deletes the account only once confirmed', (
    tester,
  ) async {
    var gone = false;
    final (client, _) = await _mount(
      tester,
      view: () => _view(
        myAgents: [_uses('agent-ada')],
        connections: gone
            ? const []
            : [
                _mine('c-mine', agents: ['agent-ada']),
              ],
      ),
    );
    await _open(tester);

    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);
    expect(find.text('Disconnect your Notion account'), findsOneWidget);
    expect(client.writes, isEmpty, reason: 'nothing is sent before confirming');

    await _tap(tester, find.widgetWithText(RaftButton, 'Cancel').last);
    expect(client.writes, isEmpty);

    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);
    gone = true;
    await _tap(tester, find.widgetWithText(RaftButton, 'Disconnect').last);
    expect(client.writes, [
      ['DELETE', '/mcp/connections/c-mine', null],
    ]);
    // Web names the account that went, not the App: `settings.mcpApp
    // .connections.deleted` is "{name} was deleted."
    expect(find.text('me@acme.com was deleted.'), findsOneWidget);
    expect(_inDetail(find.text('Your accounts')), findsNothing);
  });

  testWidgets('Sign out keeps the account and removes its sign-in', (
    tester,
  ) async {
    final (client, _) = await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
    );
    await _open(tester);

    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Sign out').last);
    expect(find.text('Sign out of me@acme.com?'), findsOneWidget);
    expect(
      find.textContaining('The account stays, but its sign-in is removed.'),
      findsOneWidget,
    );
    expect(client.writes, isEmpty);
    await _tap(tester, find.widgetWithText(RaftButton, 'Sign out').last);
    expect(client.writes, [
      ['DELETE', '/mcp/apps/notion-app/connections/c-mine/oauth', null],
    ]);
  });

  testWidgets('a failed Disconnect keeps its error in the dialog', (
    tester,
  ) async {
    final (client, _) = await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
      writes: (method, path) => throw RaftApiException.response(
        'This account is busy.',
        status: 409,
        body: const {'error': 'This account is busy.'},
      ),
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);
    await _tap(tester, find.widgetWithText(RaftButton, 'Disconnect').last);

    expect(client.writes, hasLength(1));
    expect(
      find.text('Disconnect your Notion account'),
      findsOneWidget,
      reason: 'the confirmation stays open',
    );
    expect(find.text('This account is busy.'), findsOneWidget);
    expect(_inDetail(find.text('me@acme.com')), findsOneWidget);
  });

  testWidgets('a second Disconnect while the first is in flight sends one', (
    tester,
  ) async {
    final pending = Completer<Object?>();
    final (client, _) = await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
      writes: (method, path) => pending.future,
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);

    final confirm = find.widgetWithText(RaftButton, 'Disconnect').last;
    await tester.tap(confirm);
    await tester.pump();
    await tester.tap(confirm, warnIfMissed: false);
    await tester.pump();
    expect(client.writes, hasLength(1));
    pending.complete(null);
    await tester.pumpAndSettle();
    expect(client.writes, hasLength(1));
  });

  testWidgets('a Server switch closes the confirmation and sends nothing', (
    tester,
  ) async {
    final (client, workspace) = await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);
    expect(find.text('Disconnect your Notion account'), findsOneWidget);

    _switchServer(client, workspace, 'other');
    await tester.pumpAndSettle();
    expect(find.text('Disconnect your Notion account'), findsNothing);
    expect(client.writes, isEmpty);
    expect(_detail, findsNothing);
  });

  testWidgets('a Disconnect the server accepts after the member moved to '
      'another Server says nothing about the App they left', (tester) async {
    final pending = Completer<Object?>();
    final (client, workspace) = await _mount(
      tester,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
      writes: (method, path) => pending.future,
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);
    await tester.tap(find.widgetWithText(RaftButton, 'Disconnect').last);
    await tester.pump();
    expect(client.writes, hasLength(1), reason: 'the DELETE is in flight');

    _switchServer(client, workspace, 'other');
    // The server accepts it only now, for the Server the member has left.
    pending.complete(null);
    await tester.pumpAndSettle();

    expect(
      find.text('me@acme.com was deleted.'),
      findsNothing,
      reason: 'it was not this Server\'s account',
    );
    expect(find.text('Disconnect your Notion account'), findsNothing);
    expect(_detail, findsNothing);
  });

  for (final scale in [1.0, 3.1]) {
    testWidgets('the accounts fit a 360px phone at ${scale}x', (tester) async {
      await _mount(
        tester,
        size: const Size(360, 800),
        textScale: scale,
        view: () => _view(
          myAgents: [
            _uses('agent-ada', {
              'kind': 'personal',
              'connectionId': 'c-mine',
              'label': 'me@acme.com',
              'ownerUserId': 'ada',
            }),
            _uses('agent-bea'),
          ],
          connections: [
            _mine('c-mine', status: 'needs_auth', agents: ['agent-ada']),
          ],
        ),
      );
      await _open(tester);

      expect(_detail, findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'nothing overflows');
      await tester.ensureVisible(_key('mcp-account-sign-in-c-mine'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the empty accounts fit a 360px phone at ${scale}x', (
      tester,
    ) async {
      await _mount(tester, size: const Size(360, 800), textScale: scale);
      await _open(tester);
      expect(_detail, findsOneWidget);
      await tester.ensureVisible(
        find.text("You don't have agents of your own yet."),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'nothing overflows');
    });
  }

  for (final scale in [1.0, 3.1]) {
    testWidgets('the Disconnect confirmation fits a 360px phone at ${scale}x', (
      tester,
    ) async {
      final (client, _) = await _mount(
        tester,
        size: const Size(360, 800),
        textScale: scale,
        view: () => _view(
          connections: [
            _mine('c-mine', agents: ['agent-ada']),
          ],
        ),
      );
      await _open(tester);
      await _tap(tester, _key('mcp-account-actions-c-mine'));
      await _tap(tester, find.text('Disconnect').last);

      expect(find.text('Disconnect your Notion account'), findsOneWidget);
      _confirmationFits(tester, 'Disconnect', const Size(360, 800));
      // The member can actually finish: the confirm takes a real tap.
      await tester.tap(_confirmButton('Disconnect'));
      await tester.pumpAndSettle();
      expect(client.writes, hasLength(1));
      expect(tester.takeException(), isNull);
    });
  }

  // The label is the account's, which the server sends: any length fits.
  for (final scale in [1.0, 2.0, 3.1]) {
    testWidgets(
      'the Sign out confirmation fits a 360px phone with a long account '
      'label at ${scale}x',
      (tester) async {
        final (client, _) = await _mount(
          tester,
          size: const Size(360, 800),
          textScale: scale,
          view: () => _view(
            connections: [
              _mine('c-mine', label: _longLabel, agents: ['agent-ada']),
            ],
          ),
        );
        await _open(tester);
        await _tap(tester, _key('mcp-account-actions-c-mine'));
        await _tap(tester, find.text('Sign out').last);

        _confirmationFits(tester, 'Sign out', const Size(360, 800));
        await tester.tap(_confirmButton('Sign out'));
        await tester.pumpAndSettle();
        expect(client.writes, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  // 280px wide is covered where the card itself lives, in raft_ui's
  // text_scale_dialogs_test: the Apps list never builds this card that far
  // below the fold of a 280px test viewport.

  testWidgets('Enter never fires the Disconnect confirmation at 3.1x', (
    tester,
  ) async {
    final (client, _) = await _mount(
      tester,
      size: const Size(360, 800),
      textScale: 3.1,
      view: () => _view(
        connections: [
          _mine('c-mine', agents: ['agent-ada']),
        ],
      ),
    );
    await _open(tester);
    await _tap(tester, _key('mcp-account-actions-c-mine'));
    await _tap(tester, find.text('Disconnect').last);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(
      client.writes,
      isEmpty,
      reason: 'the destructive action needs a tap',
    );
    expect(find.text('Disconnect your Notion account'), findsOneWidget);
  });
}
