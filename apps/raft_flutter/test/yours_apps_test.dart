// Web 1.45 features/apps/yoursApps.ts and appsScope.ts: Yours merges the
// Raft Apps installed here, the connected services and the Raft Apps built
// here that aren't installed, those that need someone first.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/app_view.dart';
import 'package:raft_flutter/features/yours_apps.dart';
import 'package:raft_ui/raft_ui.dart' show RaftConnectedAppsTab;

const _manager = AppViewContext(
  serverId: 'here',
  canManage: true,
  promptTextConsent: false,
);

InstalledConnectedApp _installed(
  Map<String, dynamic> source, {
  bool editable = false,
  String developer = 'Garden Labs',
}) => InstalledConnectedApp(
  id: source['id'] as String,
  source: source,
  name: source['name'] as String,
  developer: developer,
  category: null,
  editable: editable,
  privateShared: source['privateShared'] == true,
  grantedScopes: const [],
);

final _market = {
  'id': 'market',
  'clientId': 'market-client',
  'serverId': 'elsewhere',
  'appType': 'third_party_global',
  'name': 'Market App',
  'description': 'From the Marketplace',
  'privateShared': false,
  'installedAt': '2026-11-01T00:00:00Z',
};
final _waiting = {
  ..._market,
  'id': 'waiting',
  'clientId': 'waiting-client',
  'name': 'Waiting App',
  'permissionApprovalRequired': true,
};
final _builtInstalled = {
  'id': 'built-installed',
  'clientId': 'built-installed-client',
  'serverId': 'here',
  'appType': 'server_local',
  'name': 'Built and installed',
  'installationId': 'installation',
  'createdByUserId': 'ada',
};
final _built = {
  'id': 'built',
  'clientId': 'built-client',
  'serverId': 'here',
  'appType': 'server_local',
  'name': 'Built only',
  'description': 'Made here',
  'publishStatus': 'private',
};
final _urlService = {
  'id': 'feishu',
  'name': 'Feishu',
  'description': null,
  'source': {'kind': 'url', 'maintainedByRaft': false},
  'endpointHost': 'mcp.feishu.cn',
  'status': {'defaultConnectionStatus': null},
};
final _signedOut = {
  'id': 'notion',
  'name': 'Notion',
  'description': 'Docs',
  'source': {
    'kind': 'template',
    'templateKey': 'notion',
    'maintainedByRaft': true,
  },
  'status': {'defaultConnectionStatus': 'expired'},
};

List<YoursApp> _apps({AppViewContext context = _manager}) {
  final market = _installed(_market);
  final waiting = _installed(_waiting);
  final builtInstalled = _installed(
    _builtInstalled,
    editable: true,
    developer: 'This server',
  );
  final built = _installed(_built, editable: true, developer: 'This server');
  return buildYoursApps(
    installed: [market, waiting, builtInstalled],
    entries: [market, waiting, builtInstalled, built],
    services: [_urlService, _signedOut],
    clients: [_builtInstalled, _built],
    marketplace: [_market, _waiting],
    context: context,
  );
}

void main() {
  test('Yours lists each App once: installed, services, then built here', () {
    final apps = _apps(
      context: const AppViewContext(
        serverId: 'here',
        canManage: false,
        promptTextConsent: false,
      ),
    );
    expect(apps.map((app) => app.key), [
      'marketplace-market',
      'marketplace-waiting',
      'private-built-installed',
      'mcp-feishu',
      'mcp-notion',
      'built-built',
    ]);
    expect(apps.map((app) => app.runtimeType), [
      YoursInstalledApp,
      YoursInstalledApp,
      YoursInstalledApp,
      YoursServiceApp,
      YoursServiceApp,
      YoursBuiltApp,
    ]);
  });

  test("a manager's Yours puts the Apps that need someone first", () {
    final apps = _apps();
    expect(apps.map((app) => app.view.appId), [
      'waiting',
      'notion',
      'market',
      'built-installed',
      'feishu',
      'built',
    ]);
    expect(apps.first.view.state, AppCardState.updateNeedsApproval);
    expect(apps[1].view.state, AppCardState.signInExpired);
  });

  test(
    "an App built here reads the waiting update of its marketplace twin",
    () {
      final apps = buildYoursApps(
        installed: const [],
        entries: [_installed(_built, editable: true)],
        services: const [],
        clients: [_built],
        marketplace: [
          {..._built, 'privateShared': false, 'needsAdminReview': true},
        ],
        context: _manager,
      );
      expect(apps.single, isA<YoursBuiltApp>());
      expect(apps.single.view.state, AppCardState.updateNeedsApproval);
    },
  );

  test('Yours searches name, description, maker and client id', () {
    final apps = _apps();
    List<String?> ids(String search) => [
      for (final app in filterYoursApps(apps, search, null)) app.view.appId,
    ];
    expect(ids(' market app '), ['market']);
    expect(ids('MADE HERE'), ['built']);
    expect(ids('waiting-client'), ['waiting']);
    expect(ids('garden labs'), ['waiting', 'market']);
    expect(ids(''), hasLength(6));
  });

  test('Yours narrows by where the App came from', () {
    final apps = _apps();
    List<String?> ids(AppOrigin origin) => [
      for (final app in filterYoursApps(apps, '', origin)) app.view.appId,
    ];
    expect(ids(AppOrigin.internal), ['built-installed', 'built']);
    expect(ids(AppOrigin.url), ['feishu']);
    expect(ids(AppOrigin.marketplace), ['waiting', 'notion', 'market']);
    expect(ids(AppOrigin.shared), isEmpty);
  });

  test("a link's ?tab= names a scope, the old tab names included", () {
    for (final value in ['yours', 'installed', ' MyApps ']) {
      expect(appsScopeFromTab(value), RaftConnectedAppsTab.yours);
    }
    for (final value in ['discover', 'Marketplace']) {
      expect(appsScopeFromTab(value), RaftConnectedAppsTab.discover);
    }
    for (final value in ['constructor', '', null]) {
      expect(appsScopeFromTab(value), isNull);
    }
  });
}
