import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/managed_mcp_apps.dart';
import 'package:raft_flutter/data/mcp_account_model.dart';
import 'package:raft_flutter/data/mcp_account_model_view.dart';

class _RecordingAdapter implements HttpClientAdapter {
  _RecordingAdapter(this.handler);

  final (int, Object?) Function(RequestOptions options) handler;
  final requests =
      <
        (String method, String path, Map<String, dynamic> query, Object? data)
      >[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? stream,
    Future<void>? cancel,
  ) async {
    requests.add((
      options.method,
      options.path,
      Map<String, dynamic>.from(options.queryParameters),
      options.data,
    ));
    final (status, body) = handler(options);
    if (body == null || body == '') {
      return ResponseBody.fromString('', status);
    }
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Future<RaftClient> _client(_RecordingAdapter adapter) async {
  const origin = 'https://raft.example.invalid';
  final store = MemorySessionStore();
  await store.write(origin, Session(accessToken: 'tok', refreshToken: 'ref'));
  final client = RaftClient(
    origin: origin,
    transport: Dio()..httpClientAdapter = adapter,
    sessionStore: store,
  );
  await client.restore();
  client.selectServer('s1');
  return client;
}

McpModelSharedAccount _shared({
  required String accountId,
  bool isDefault = false,
  String? label,
  String createdAt = '2026-12-01T00:00:00.000Z',
  List<McpModelSharedAgent> agents = const [],
  int hiddenAgentCount = 0,
}) => McpModelSharedAccount(
  accountId: accountId,
  isDefault: isDefault,
  status: McpModelAccountStatus.ready,
  label: label,
  signedInBy: null,
  createdAt: createdAt,
  canSignIn: false,
  canRemove: false,
  agents: agents,
  hiddenAgentCount: hiddenAgentCount,
  canEditAgents: false,
  canMakeDefault: false,
  removalLeavesWithoutAccount: const [],
);

McpModelSharedAgent _active(String id) =>
    McpModelSharedAgent(agentId: id, canTakeOff: false, status: 'active');

McpSharedAccountChange _change({
  int changed = 0,
  List<String> changedIds = const [],
  int lost = 0,
  List<String> lostIds = const [],
  McpExcludedNamedDropped? dropped,
}) => McpSharedAccountChange(
  accountId: 'acc-1',
  dryRun: true,
  excludedNamedDropped: dropped,
  impact: McpSharedAccountImpact(
    changedAccount: changed,
    changedAccountAgentIds: changedIds,
    lostAccess: lost,
    lostAccessAgentIds: lostIds,
  ),
);

McpModelAccountsView _accountsView({
  McpAuthKind authMode = McpAuthKind.oauth,
  McpModelCan can = (
    connectShared: true,
    connectPersonal: false,
    manageExclusions: true,
    addShared: false,
  ),
  McpModelSharedAccount? shared,
  List<McpModelSharedAccount>? sharedAccounts,
  List<McpModelPersonalAccount> personal = const [],
  List<String> excludedAgentIds = const [],
  List<McpModelExclusion> exclusions = const [],
}) => McpModelAccountsView(
  appId: 'app-1',
  authMode: authMode,
  membersCanConnect: true,
  can: can,
  tools: const McpModelToolsUnknown(),
  excludedAgentIds: excludedAgentIds,
  exclusions: exclusions,
  shared: shared,
  sharedAccounts: sharedAccounts,
  personal: personal,
  agents: const [],
);

void main() {
  group('refusal classifiers & path parsing', () {
    test('extracts appId from all three legacy MCP path patterns', () {
      expect(mcpLegacyWriteAppId('/mcp/apps/notion-1/connections'), 'notion-1');
      expect(mcpLegacyWriteAppId('/mcp/servers/srv%202/default'), 'srv 2');
      expect(
        mcpLegacyWriteAppId('/mcp/agents/a1/assignments/linear-app'),
        'linear-app',
      );
      expect(mcpLegacyWriteAppId('/mcp/connections/c1/agents'), isNull);
      expect(mcpLegacyWriteAppId(null), isNull);
      expect(mcpLegacyWriteAppId(''), isNull);
    });

    test('classifies account-model off, legacy retired, shared conflict, and stale exclusion', () {
      final modelOff = RaftApiException.response(
        'Off',
        status: 404,
        body: {'error': 'Off', 'code': mcpAccountModelOffCode},
      );
      expect(isMcpAccountModelOff(modelOff), isTrue);
      expect(isMcpLegacyWriteRetired(modelOff), isFalse);

      final retired = RaftApiException.response(
        'Moved',
        status: 409,
        body: {'error': 'Moved', 'code': mcpLegacyWriteRetiredCode},
      );
      final retiredOldShape = RaftApiException.response(
        mcpLegacyWriteRetiredCode,
        status: 409,
        body: {'error': mcpLegacyWriteRetiredCode},
      );
      expect(isMcpLegacyWriteRetired(retired), isTrue);
      expect(isMcpLegacyWriteRetired(retiredOldShape), isTrue);
      expect(isMcpSharedAccountConflict(retired), isFalse);
      expect(mcpAppError(retired), '');
      expect(mcpAppErrorOrNull(retired), isNull);

      final race = RaftApiException.response(
        'Exists',
        status: 409,
        body: {'error': 'Exists', 'code': 'managed_mcp_account_exists'},
      );
      expect(isMcpSharedAccountConflict(race), isTrue);

      final desktopUnavailable = RaftApiException.response(
        'Unavailable',
        status: 409,
        body: {
          'error': 'Unavailable',
          'code': 'managed_mcp_app_completion_unavailable',
        },
      );
      expect(isMcpSharedAccountConflict(desktopUnavailable), isFalse);

      expect(
        isMcpExclusionStale(
          RaftApiException.response(
            'Gone',
            status: 404,
            body: {'error': 'Gone', 'code': 'managed_mcp_agent_not_found'},
          ),
        ),
        isTrue,
      );
      expect(
        isMcpExclusionStale(
          RaftApiException.response(
            'Gone',
            status: 404,
            body: {'error': 'Gone', 'code': 'managed_mcp_exclusion_not_found'},
          ),
        ),
        isTrue,
      );
      expect(
        isMcpExclusionStale(
          RaftApiException.response(
            'Forbidden',
            status: 403,
            body: {
              'error': 'Forbidden',
              'code': 'managed_mcp_exclusion_forbidden',
            },
          ),
        ),
        isTrue,
      );
    });

    test('ManagedMcpAppsApi.request rethrows RaftApiException on 409 legacy retired', () async {
      final adapter = _RecordingAdapter((options) {
        if (options.path == '/auth/me') {
          return (
            200,
            {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'},
          );
        }
        return (409, {'error': 'Retired', 'code': mcpLegacyWriteRetiredCode});
      });
      final client = await _client(adapter);
      addTearDown(client.dispose);
      final api = ManagedMcpAppsApi(client);
      await expectLater(
        api.request(
          'PUT',
          '/mcp/agents/a1/assignments/app-1',
          data: {'enabled': true},
        ),
        throwsA(
          isA<RaftApiException>().having(
            isMcpLegacyWriteRetired,
            'retired',
            isTrue,
          ),
        ),
      );
    });
  });

  group('McpAccountModelApi routes & parsing', () {
    test(
      'exercises all 13 account-model routes and parses wire shapes cleanly',
      () async {
        final adapter = _RecordingAdapter((options) {
          if (options.path == '/auth/me') {
            return (
              200,
              {'id': 'u1', 'name': 'Ada', 'email': 'ada@example.test'},
            );
          }
          return switch ((options.method, options.path)) {
            ('GET', '/mcp/apps/app-1/accounts') => (
              200,
              {
                'appId': 'app-1',
                'authMode': 'oauth',
                'membersCanConnect': true,
                'can': {
                  'connectShared': true,
                  'connectPersonal': true,
                  'manageExclusions': true,
                  'addShared': true,
                },
                'tools': {
                  'known': true,
                  'source': 'own_account',
                  'items': [
                    {'name': 'search', 'description': 'Search pages'},
                  ],
                },
                'excludedAgentIds': ['scout'],
                'exclusions': [
                  {
                    'agentId': 'scout',
                    'setBy': 'admin',
                    'adminExcluded': true,
                    'creatorOff': false,
                  },
                ],
                'shared': {
                  'accountId': 'team',
                  'isDefault': true,
                  'status': 'ready',
                  'label': 'team@acme.com',
                  'signedInBy': {'userId': 'u1', 'displayName': 'Ada'},
                  'createdAt': '2026-12-01T00:00:00.000Z',
                  'canSignIn': true,
                  'canRemove': true,
                  'agents': [],
                  'hiddenAgentCount': 0,
                  'canEditAgents': false,
                  'canMakeDefault': false,
                  'removalLeavesWithoutAccount': ['rex'],
                },
                'sharedAccounts': [
                  {
                    'accountId': 'ops',
                    'isDefault': false,
                    'status': 'needs_sign_in',
                    'label': 'ops@acme.com',
                    'createdAt': '2026-11-15T00:00:00.000Z',
                    'canSignIn': true,
                    'canRemove': true,
                    'agents': [
                      {
                        'agentId': 'rex',
                        'canTakeOff': true,
                        'status': 'active',
                      },
                      {
                        'agentId': 'iris',
                        'canTakeOff': false,
                        'status': 'uses_personal',
                      },
                      {
                        'agentId': 'juno',
                        'canTakeOff': false,
                        'status': 'disabled_by_creator',
                      },
                      {
                        'agentId': 'mira',
                        'canTakeOff': false,
                        'status': 'future_reason',
                      },
                    ],
                    'hiddenAgentCount': 2,
                    'canEditAgents': true,
                    'canMakeDefault': true,
                    'removalLeavesWithoutAccount': [],
                  },
                ],
                'personal': [
                  {
                    'accountId': 'p-mine',
                    'isMine': true,
                    'owner': {'userId': 'u1', 'displayName': 'Ada'},
                    'label': 'ada@acme.com',
                    'status': 'ready',
                    'agents': [
                      {
                        'agentId': 'iris',
                        'canTakeBack': true,
                        'status': 'active',
                      },
                      {
                        'agentId': 'scout',
                        'canTakeBack': true,
                        'status': 'disabled_by_admin',
                      },
                      {
                        'agentId': 'mira',
                        'canTakeBack': false,
                        'status': 'disabled_by_creator',
                      },
                      {
                        'agentId': 'juno',
                        'canTakeBack': false,
                        'status': 'unknown_future',
                      },
                    ],
                    'canEdit': true,
                    'canSignIn': true,
                    'canRemove': true,
                  },
                ],
                'agents': [
                  {
                    'agentId': 'rex',
                    'excluded': false,
                    'uses': {
                      'kind': 'shared',
                      'accountId': 'ops',
                      'isDefault': false,
                      'label': 'ops@acme.com',
                    },
                    'status': 'ready',
                  },
                  {
                    'agentId': 'future',
                    'excluded': false,
                    'uses': {'kind': 'future_kind'},
                    'status': 'none',
                  },
                ],
              },
            ),
            ('PUT', '/mcp/apps/app-1/exclusions') => (
              200,
              {
                'excludedAgentIds': ['scout', 'juno'],
              },
            ),
            ('POST', '/mcp/apps/app-1/accounts') =>
              (options.data as Map)['kind'] == 'personal'
                  ? (
                      201,
                      {
                        'attemptId': 'att-1',
                        'authorizationUrl': 'https://auth.example/go',
                      },
                    )
                  : (201, {'accountId': 'acc-key'}),
            ('PUT', '/mcp/accounts/p-mine/agents') => (
              200,
              {
                'given': ['iris'],
                'notGiven': [
                  {'agentId': 'rex', 'reason': 'uses_another_shared_account'},
                ],
                'removed': ['scout'],
              },
            ),
            ('PUT', '/mcp/apps/app-1/exclusions/scout') => (204, ''),
            ('DELETE', '/mcp/apps/app-1/exclusions/scout') => (204, ''),
            ('DELETE', '/mcp/accounts/p-mine/agents/iris') => (204, ''),
            ('DELETE', '/mcp/accounts/p-mine') => (204, ''),
            ('DELETE', '/mcp/accounts/ops') => (
              200,
              {
                'accountId': 'ops',
                'dryRun': true,
                'impact': {
                  'changedAccount': 2,
                  'changedAccountAgentIds': ['rex'],
                  'lostAccess': 1,
                  'lostAccessAgentIds': ['scout'],
                },
              },
            ),
            ('PUT', '/mcp/accounts/ops/default') => (
              200,
              {
                'accountId': 'ops',
                'dryRun': true,
                'previousDefaultAccountId': 'team',
                'excludedNamedDropped': {
                  'count': 1,
                  'agentIds': ['scout'],
                },
                'impact': {
                  'changedAccount': 3,
                  'changedAccountAgentIds': ['atlas', 'penny'],
                  'lostAccess': 1,
                  'lostAccessAgentIds': ['scout'],
                },
              },
            ),
            ('POST', '/mcp/accounts/ops/sign-in') => (
              200,
              {'attemptId': 'att-2', 'launchUrl': 'https://desktop.example/go'},
            ),
            ('GET', '/mcp/me/accounts') => (
              200,
              [
                {
                  'app': {'id': 'app-1', 'name': 'Notion', 'logoUrl': null},
                  'accountId': 'p-mine',
                  'label': 'ada@acme.com',
                  'status': 'ready',
                  'agentIds': ['iris'],
                },
              ],
            ),
            ('GET', '/mcp/agents/rex/apps') => (
              200,
              [
                {
                  'appId': 'app-1',
                  'app': {
                    'id': 'app-1',
                    'name': 'Notion',
                    'logoUrl': 'https://img/n.png',
                  },
                  'uses': {
                    'kind': 'shared',
                    'accountId': 'ops',
                    'isDefault': false,
                    'label': 'ops@acme.com',
                  },
                  'status': 'ready',
                  'canExclude': true,
                  'canUnexclude': false,
                  'excluded': false,
                  'setBy': null,
                  'creatorOff': false,
                  'adminExcluded': false,
                },
              ],
            ),
            ('PUT', '/mcp/apps/app-1/members-can-connect') => (
              200,
              {'ok': true},
            ),
            _ => (404, {'error': 'Not found'}),
          };
        });

        final client = await _client(adapter);
        addTearDown(client.dispose);
        final api = McpAccountModelApi(client);

        final view = await api.fetchAccounts('app-1');
        expect(view.appId, 'app-1');
        expect(view.authMode, McpAuthKind.oauth);
        expect(view.can.addShared, isTrue);
        expect(view.tools, isA<McpModelToolsKnown>());
        expect(
          (view.tools as McpModelToolsKnown).source,
          McpModelToolsSource.ownAccount,
        );
        expect(view.sharedAccounts!.single.agents[0].block, isNull);
        expect(
          view.sharedAccounts!.single.agents[1].block,
          McpModelSharedAgentBlock.personal,
        );
        expect(
          view.sharedAccounts!.single.agents[2].block,
          McpModelSharedAgentBlock.creator,
        );
        expect(
          view.sharedAccounts!.single.agents[3].block,
          McpModelSharedAgentBlock.other,
        );
        expect(view.personal.single.agents[0].block, isNull);
        expect(
          view.personal.single.agents[1].block,
          McpModelGivenAgentBlock.admin,
        );
        expect(
          view.personal.single.agents[2].block,
          McpModelGivenAgentBlock.creator,
        );
        expect(
          view.personal.single.agents[3].block,
          McpModelGivenAgentBlock.other,
        );
        expect(view.agents[1].uses, isA<McpModelAgentUsesUnknown>());
        expect(view.agents[1].status, isNull);

        expect(await api.putExclusions('app-1', ['scout', 'juno']), [
          'scout',
          'juno',
        ]);

        final signIn = await api.createAccount(
          'app-1',
          kind: 'personal',
          agentIds: ['iris'],
        );
        expect(signIn, isA<McpModelCreateSignIn>());
        expect((signIn as McpModelCreateSignIn).start.attemptId, 'att-1');

        final ready = await api.createAccount(
          'app-1',
          kind: 'shared',
          headers: {'Authorization': 'Bearer x'},
          add: true,
        );
        expect(ready, isA<McpModelCreateReady>());
        expect((ready as McpModelCreateReady).accountId, 'acc-key');

        final gave = await api.putAccountAgents('p-mine', ['iris', 'rex']);
        expect(gave.outcome.given, ['iris']);
        expect(
          gave.outcome.notGiven.single.reason,
          'uses_another_shared_account',
        );
        expect(gave.removed, ['scout']);

        await api.putAgentExclusion('app-1', 'scout');
        await api.deleteAgentExclusion('app-1', 'scout');
        await api.deleteAccountAgent('p-mine', 'iris');

        expect(await api.deleteAccount('p-mine'), isNull);

        final removeDry = await api.deleteAccount('ops', dryRun: true);
        expect(removeDry!.dryRun, isTrue);
        expect(removeDry.impact.changedAccount, 2);
        expect(removeDry.impact.changedAccountAgentIds, ['rex']);
        expect(adapter.requests.last.$3, {'dryRun': '1'});

        final defaultDry = await api.putDefaultAccount('ops', dryRun: true);
        expect(defaultDry.previousDefaultAccountId, 'team');
        expect(defaultDry.excludedNamedDropped!.count, 1);

        final signInAgain = await api.startSignIn('ops');
        expect(signInAgain.launchUrl, 'https://desktop.example/go');

        final mine = await api.fetchMyAccounts();
        expect(mine.single.app.name, 'Notion');

        final agentApps = await api.fetchAgentApps('rex');
        expect(agentApps.single.canExclude, isTrue);
        expect(mcpModelUsesNamedShared(agentApps.single.uses), isTrue);

        await api.putMembersCanConnect('app-1', false);
        expect(adapter.requests.last.$4, {'enabled': false});
      },
    );
  });

  group('mcp_account_model_view pure logic (mirrors Web mcpAccountModelView.test.ts)', () {
    test('orders shared accounts: default first, then named oldest first, and supports older single-shared answers', () {
      final def = _shared(
        accountId: 'team',
        isDefault: true,
        createdAt: '2026-12-03T00:00:00.000Z',
      );
      final ops = _shared(
        accountId: 'ops',
        createdAt: '2026-11-01T00:00:00.000Z',
      );
      final lab = _shared(
        accountId: 'lab',
        createdAt: '2026-11-20T00:00:00.000Z',
      );
      final ordered = mcpModelSharedAccounts(
        _accountsView(shared: def, sharedAccounts: [lab, def, ops]),
      );
      expect(ordered.map((a) => a.accountId), ['team', 'ops', 'lab']);

      final older = McpModelAccountsView.fromJson({
        'appId': 'app-1',
        'authMode': 'oauth',
        'membersCanConnect': false,
        'can': {
          'connectShared': false,
          'connectPersonal': false,
          'manageExclusions': false,
        },
        'tools': {'known': false},
        'excludedAgentIds': <String>[],
        'shared': {'accountId': 'team', 'status': 'ready'},
        'personal': <Object>[],
        'agents': <Object>[],
      });
      final legacyList = mcpModelSharedAccounts(older);
      expect(legacyList, hasLength(1));
      expect(legacyList.single.isDefault, isTrue);
      expect(legacyList.single.agents, isEmpty);
      expect(mcpModelSharedAccounts(_accountsView()), isEmpty);
    });

    test('connect kinds: first shared via connectShared, additional only via addShared, personal hidden on headers or if mine exists', () {
      expect(mcpModelConnectKinds(_accountsView()), (
        shared: true,
        addShared: false,
        personal: false,
      ));

      final def = _shared(accountId: 'team', isDefault: true);
      expect(
        mcpModelConnectKinds(_accountsView(shared: def, sharedAccounts: [def])),
        (shared: false, addShared: false, personal: false),
      );

      final canAdd = (
        connectShared: true,
        connectPersonal: true,
        manageExclusions: true,
        addShared: true,
      );
      expect(
        mcpModelConnectKinds(
          _accountsView(can: canAdd, shared: def, sharedAccounts: [def]),
        ),
        (shared: true, addShared: true, personal: true),
      );

      // Headers mode never allows personal account connect.
      expect(
        mcpModelConnectKinds(
          _accountsView(authMode: McpAuthKind.headers, can: canAdd),
        ),
        (shared: true, addShared: false, personal: false),
      );
    });

    test('afterRemoval: named shared beats default exclusion; creatorOff goes to none', () {
      final def = _shared(accountId: 'team', isDefault: true);
      final ops = _shared(
        accountId: 'ops',
        agents: [_active('rex'), _active('scout')],
      );
      final view = _accountsView(
        shared: def,
        sharedAccounts: [def, ops],
        excludedAgentIds: ['scout', 'juno', 'mira'],
        exclusions: const [
          McpModelExclusion(
            agentId: 'scout',
            setBy: McpExclusionSetBy.admin,
            adminExcluded: true,
          ),
          McpModelExclusion(
            agentId: 'juno',
            setBy: McpExclusionSetBy.admin,
            adminExcluded: true,
          ),
          McpModelExclusion(
            agentId: 'mira',
            setBy: McpExclusionSetBy.creator,
            creatorOff: true,
          ),
        ],
      );
      final r1 = mcpModelAfterRemoval(view, ['atlas', 'scout', 'juno', 'mira']);
      expect(r1.toShared, ['atlas', 'scout']);
      expect(r1.toNone, ['juno', 'mira']);

      final r2 = mcpModelAfterRemoval(view, ['rex', 'scout'], leaving: 'ops');
      expect(r2.toShared, ['rex']);
      expect(r2.toNone, ['scout']);

      final noDefault = _accountsView(
        shared: null,
        sharedAccounts: [ops],
        excludedAgentIds: view.excludedAgentIds,
        exclusions: view.exclusions,
      );
      final r3 = mcpModelAfterRemoval(noDefault, ['atlas', 'rex']);
      expect(r3.toShared, ['rex']);
      expect(r3.toNone, ['atlas']);
    });

    test('shared account identity uses unique OAuth label, else structural description', () {
      final def = _shared(
        accountId: 'team',
        isDefault: true,
        label: 'team@acme.com',
      );
      final ops = _shared(
        accountId: 'ops',
        label: 'ops@acme.com',
        agents: [_active('rex')],
      );
      final twin = _shared(
        accountId: 'twin',
        label: 'ops@acme.com',
        agents: [_active('scout')],
        hiddenAgentCount: 2,
      );
      final all = [def, ops, twin];

      expect(
        mcpModelSharedAccountIdentity(def, all, McpAuthKind.oauth),
        isA<McpModelSharedIdentityLabel>().having(
          (i) => i.label,
          'label',
          'team@acme.com',
        ),
      );
      expect(
        mcpModelSharedAccountIdentity(ops, all, McpAuthKind.oauth),
        isA<McpModelSharedIdentityNamed>().having((i) => i.agentIds, 'ids', [
          'rex',
        ]),
      );
      expect(
        mcpModelSharedAccountIdentity(def, all, McpAuthKind.headers),
        isA<McpModelSharedIdentityDefault>(),
      );
    });

    test('impact plan matches Web make-default, remove-named, and remove-default cases', () {
      // Every lost agent was dropped for being excluded -> single lostDropped line.
      final makeDefaultOnlyDropped = mcpModelImpactPlan(
        kind: McpModelSharedChangeKind.makeDefault,
        change: _change(
          changed: 4,
          changedIds: ['atlas', 'penny', 'mira'],
          lost: 1,
          lostIds: ['scout'],
          dropped: const McpExcludedNamedDropped(count: 1, agentIds: ['scout']),
        ),
        hasDefault: true,
        othersRemain: true,
      );
      expect(makeDefaultOnlyDropped.map((l) => l.kind), [
        McpModelImpactLineKind.toThis,
        McpModelImpactLineKind.lostDropped,
      ]);
      expect(makeDefaultOnlyDropped.first.hiddenCount, 1);

      // Mix of dropped + other lost -> separate lost and droppedNamed lines.
      final makeDefaultMix = mcpModelImpactPlan(
        kind: McpModelSharedChangeKind.makeDefault,
        change: _change(
          lost: 2,
          lostIds: ['scout', 'rex'],
          dropped: const McpExcludedNamedDropped(count: 1, agentIds: ['scout']),
        ),
        hasDefault: true,
        othersRemain: true,
      );
      expect(makeDefaultMix.map((l) => l.kind), [
        McpModelImpactLineKind.lost,
        McpModelImpactLineKind.droppedNamed,
      ]);

      // Remove default with others left falls back to leavesWithoutAccount when dry-run names none.
      final removeDefault = mcpModelImpactPlan(
        kind: McpModelSharedChangeKind.removeDefault,
        change: _change(),
        hasDefault: true,
        othersRemain: true,
        leavesWithoutAccount: const ['juno'],
      );
      expect(removeDefault.single.kind, McpModelImpactLineKind.noDefault);
      expect(removeDefault.single.agentIds, ['juno']);
      expect(removeDefault.single.count, 1);

      // Remove default with others left and zero affected -> noDefaultNone.
      final removeDefaultNone = mcpModelImpactPlan(
        kind: McpModelSharedChangeKind.removeDefault,
        change: _change(),
        hasDefault: true,
        othersRemain: true,
      );
      expect(
        removeDefaultNone.single.kind,
        McpModelImpactLineKind.noDefaultNone,
      );

      // Remove named with default -> toDefault + lost.
      final removeNamed = mcpModelImpactPlan(
        kind: McpModelSharedChangeKind.removeNamed,
        change: _change(
          changed: 2,
          changedIds: ['rex', 'iris'],
          lost: 1,
          lostIds: ['scout'],
        ),
        hasDefault: true,
        othersRemain: true,
      );
      expect(removeNamed.map((l) => l.kind), [
        McpModelImpactLineKind.toDefault,
        McpModelImpactLineKind.lost,
      ]);
    });

    test('personal order puts viewer first, then alphabetical, former members last', () {
      McpModelPersonalAccount p(String id, {bool mine = false, String? name}) =>
          McpModelPersonalAccount(
            accountId: id,
            isMine: mine,
            owner: McpModelUserRef(userId: id, displayName: name),
            label: null,
            status: McpModelAccountStatus.ready,
            agents: const [],
            canEdit: false,
            canSignIn: false,
            canRemove: false,
          );
      final ordered = mcpModelPersonalOrder([
        p('former', name: null),
        p('zoe', name: 'Zoe'),
        p('mine', mine: true, name: 'Mei'),
        p('bob', name: 'Bob'),
      ]);
      expect(ordered.map((a) => a.accountId), ['mine', 'bob', 'zoe', 'former']);
    });

    test('builds accounts location and shared uses display', () {
      expect(
        mcpModelAccountsLocation('acme', appId: 'app-1').toString(),
        '/s/acme/apps?mcp_app=app-1',
      );
      expect(mcpModelAccountsLocation('acme').toString(), '/s/acme/apps');
      expect(
        mcpModelAccountsLocation(
          null,
          appId: 'app-1',
          account: 'shared',
        ).toString(),
        '/apps?mcp_app=app-1&mcp_account=shared',
      );
      expect(
        mcpModelSharedUsesDisplay(
          const McpModelAgentUsesShared(
            accountId: 'ops',
            isDefault: false,
            label: 'ops@acme.com',
          ),
        ),
        (kind: McpModelSharedUsesKind.namedLabeled, label: 'ops@acme.com'),
      );
      expect(
        mcpModelSharedUsesDisplay(
          const McpModelAgentUsesShared(accountId: 'ops', isDefault: false),
        ),
        (kind: McpModelSharedUsesKind.namedUnlabeled, label: null),
      );
      expect(
        mcpModelSharedUsesDisplay(
          const McpModelAgentUsesShared(
            accountId: 'team',
            isDefault: true,
            label: 'team@acme.com',
          ),
        ),
        (kind: McpModelSharedUsesKind.defaultAccount, label: null),
      );
      expect(
        McpNotGivenKind.parse('uses_another_shared_account'),
        McpNotGivenKind.usesAnotherSharedAccount,
      );
      expect(McpNotGivenKind.parse('future_unknown'), McpNotGivenKind.other);
    });
  });

  group('mcp_account_model_view text/structure helpers (Web mcpAccountModelView.ts)', () {
    test('sign-in-again ids: default shared, named shared, personal', () {
      expect(
        mcpModelSharedSignInAgainId(
          _shared(accountId: 'team', isDefault: true),
        ),
        'mcp-model-shared-sign-in',
      );
      expect(
        mcpModelSharedSignInAgainId(_shared(accountId: 'ops')),
        'mcp-model-shared-sign-in-ops',
      );
      const personal = McpModelPersonalAccount(
        accountId: 'p-mine',
        isMine: true,
        owner: McpModelUserRef(userId: 'u1', displayName: 'Ada'),
        label: 'ada@acme.com',
        status: McpModelAccountStatus.ready,
        agents: [],
        canEdit: true,
        canSignIn: true,
        canRemove: true,
      );
      expect(
        mcpModelPersonalSignInAgainId(personal),
        'mcp-model-personal-sign-in-p-mine',
      );
    });

    test('agent lookup: display name, else name, else the id start; appBot from managedByAppInstallId', () {
      final lookup = mcpModelAgentLookup(const [
        McpModelStoreAgent(id: 'a1', name: 'rex', displayName: 'Rex D'),
        McpModelStoreAgent(id: 'a2', name: 'scout'),
        McpModelStoreAgent(
          id: 'a3',
          name: 'bot',
          managedByAppInstallId: 'install-1',
          avatarUrl: 'https://img/a3',
        ),
      ]);
      expect(lookup('a1').name, 'Rex D');
      expect(lookup('a2').name, 'scout');
      expect(lookup('a3').appBot, isTrue);
      expect(lookup('a3').avatarUrl, 'https://img/a3');
      expect(lookup('abcdefgh-1234').name, 'abcdefgh');
      expect(lookup('short').name, 'short');
      expect(lookup('unknown').appBot, isFalse);
      expect(lookup('a1').appBot, isFalse);
    });

    test('person name trims; null or blank means former member', () {
      expect(mcpModelPersonName('  Ada  '), 'Ada');
      expect(mcpModelPersonName(null), isNull);
      expect(mcpModelPersonName('   '), isNull);
      expect(mcpModelPersonName(''), isNull);
    });

    test('reach: everyone, or everyone except the excluded', () {
      expect(mcpModelReach(const []), isA<McpModelReachAll>());
      final except = mcpModelReach(const ['rex', 'iris']);
      expect(except, isA<McpModelReachAllExcept>());
      expect((except as McpModelReachAllExcept).agentIds, ['rex', 'iris']);
    });

    test('shared row description: default reach, named with hidden counts', () {
      final def = mcpModelSharedRowDescription(
        _shared(accountId: 'team', isDefault: true),
        const [],
      );
      expect(def.kind, McpModelSharedRowLineKind.reachAll);
      final defEx = mcpModelSharedRowDescription(
        _shared(accountId: 'team', isDefault: true),
        const ['scout'],
      );
      expect(defEx.kind, McpModelSharedRowLineKind.reachAllExcept);
      expect(defEx.agentIds, ['scout']);

      expect(
        mcpModelSharedRowDescription(_shared(accountId: 'ops'), const []).kind,
        McpModelSharedRowLineKind.namedNone,
      );
      final hiddenOnly = mcpModelSharedRowDescription(
        _shared(accountId: 'ops', hiddenAgentCount: 3),
        const [],
      );
      expect(hiddenOnly.kind, McpModelSharedRowLineKind.namedHiddenOnly);
      expect(hiddenOnly.count, 3);

      final named = mcpModelSharedRowDescription(
        _shared(accountId: 'ops', agents: [_active('rex'), _active('iris')]),
        const [],
      );
      expect(named.kind, McpModelSharedRowLineKind.namedOnly);
      expect(named.agentIds, ['rex', 'iris']);

      final namedHidden = mcpModelSharedRowDescription(
        _shared(
          accountId: 'ops',
          agents: [_active('rex')],
          hiddenAgentCount: 2,
        ),
        const [],
      );
      expect(namedHidden.kind, McpModelSharedRowLineKind.namedOnlyHidden);
      expect(namedHidden.agentIds, ['rex']);
      expect(namedHidden.count, 2);
      // A negative hidden count reads as none.
      expect(
        mcpModelSharedRowDescription(
          _shared(accountId: 'ops', hiddenAgentCount: -1),
          const [],
        ).kind,
        McpModelSharedRowLineKind.namedNone,
      );
    });

    test('impact names: none, listed (with hidden), folded past five', () {
      expect(mcpModelImpactNames(const [], 0), isNull);
      final listed =
          mcpModelImpactNames(const ['a', 'b'], 5) as McpModelImpactNamesListed;
      expect(listed.agentIds, ['a', 'b']);
      expect(listed.hiddenCount, 3);
      final folded = mcpModelImpactNames(const [
        'a',
        'b',
        'c',
        'd',
        'e',
        'f',
        'g',
      ], 9) as McpModelImpactNamesFolded;
      expect(folded.first, 'a');
      expect(folded.second, 'b');
      expect(folded.count, 7);
      expect(folded.rest, 5);
      expect(folded.hiddenCount, 2);
      // No hidden agents when the total equals the listed ones.
      expect(
        (mcpModelImpactNames(const [
          'a',
        ], 1) as McpModelImpactNamesListed).hiddenCount,
        0,
      );
    });

    test('give outcome lines: given list, each not-given with its kind, warning when refused', () {
      final outcome = McpGiveOutcome.parse({
        'given': ['rex'],
        'notGiven': [
          {'agentId': 'iris', 'reason': 'uses_another_shared_account'},
          {'agentId': 'scout', 'reason': 'some_future_reason'},
        ],
      });
      final lines = mcpGiveOutcomeLines(outcome);
      expect(lines.warning, isTrue);
      expect(lines.lines, hasLength(3));
      expect((lines.lines[0] as McpGiveOutcomeGiven).agentIds, ['rex']);
      final first = lines.lines[1] as McpGiveOutcomeNotGiven;
      expect(first.agentId, 'iris');
      expect(first.kind, McpNotGivenKind.usesAnotherSharedAccount);
      final second = lines.lines[2] as McpGiveOutcomeNotGiven;
      expect(second.reason, 'some_future_reason');
      expect(second.kind, McpNotGivenKind.other);

      final empty = mcpGiveOutcomeLines(
        McpGiveOutcome.parse({'given': [], 'notGiven': []}),
      );
      expect(empty.lines, isEmpty);
      expect(empty.warning, isFalse);
    });

    test(
      'shared change done lines: headline, moved and lost counts when non-zero',
      () {
        final full = mcpModelSharedChangeDoneLines(
          McpModelSharedChangeKind.makeDefault,
          _change(
            changed: 2,
            changedIds: const ['a', 'b'],
            lost: 1,
            lostIds: const ['c'],
          ),
        );
        expect(full, hasLength(3));
        expect(
          (full[0] as McpModelSharedChangeDoneHeadline).madeDefault,
          isTrue,
        );
        expect((full[1] as McpModelSharedChangeDoneMoved).count, 2);
        expect((full[2] as McpModelSharedChangeDoneLost).count, 1);

        final bare = mcpModelSharedChangeDoneLines(
          McpModelSharedChangeKind.removeNamed,
          _change(),
        );
        expect(bare, hasLength(1));
        expect(
          (bare.single as McpModelSharedChangeDoneHeadline).madeDefault,
          isFalse,
        );
      },
    );
  });
}
