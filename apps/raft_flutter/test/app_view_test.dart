// Web 1.45 features/apps/appView.ts: one App as the Apps page's card and
// detail read it, whichever endpoint it came from.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/features/app_view.dart';

const _manager = AppViewContext(
  serverId: 'here',
  canManage: true,
  promptTextConsent: true,
);
const _member = AppViewContext(
  serverId: 'here',
  canManage: false,
  promptTextConsent: true,
);

Map<String, dynamic> _marketplaceRecord([
  Map<String, dynamic> extra = const {},
]) => {
  'id': 'garden',
  'clientId': 'garden-client',
  'serverId': 'elsewhere',
  'appType': 'third_party_global',
  'name': 'Garden Notes',
  'description': 'Notes for the garden',
  'logoUrl': null,
  'privateShared': false,
  'publisherServerName': 'Garden Labs',
  'publisherName': 'Ada',
  'installedAt': '2026-11-01T00:00:00Z',
  ...extra,
};

Map<String, dynamic> _service([Map<String, dynamic> extra = const {}]) => {
  'id': 'notion-here',
  'name': 'Notion',
  'description': 'Docs',
  'logoUrl': null,
  'source': {
    'kind': 'template',
    'templateKey': 'notion',
    'maintainedByRaft': true,
    'publisherName': null,
  },
  'status': {'defaultConnectionStatus': null},
  ...extra,
};

void main() {
  group('raftAppView', () {
    test("another Server's App is from the Marketplace, by its publisher", () {
      final view = raftAppView(_marketplaceRecord(), _manager);
      expect(view.kind, AppKind.raftApp);
      expect(view.appId, 'garden');
      expect(view.origin, AppOrigin.marketplace);
      expect(view.publisherName, 'Garden Labs');
      expect(view.logoSeed, 'garden-client');
      expect(view.added, isTrue);
      expect(view.state, AppCardState.normal);
      expect(view.needsAttention, isFalse);
    });

    test('an App built on this Server is internal with its maker', () {
      final view = raftAppView(
        _marketplaceRecord({'serverId': 'here', 'createdByUserId': 'ada'}),
        _manager,
      );
      expect(view.origin, AppOrigin.internal);
      expect(view.publisherName, isNull);
      expect(view.createdByUserId, 'ada');
    });

    test("another Server's private share is shared", () {
      final view = raftAppView(
        _marketplaceRecord({'privateShared': true}),
        _manager,
      );
      expect(view.origin, AppOrigin.shared);
    });

    test('a server-local clients row seen without a Server is internal', () {
      final view = raftAppView(
        {
          'id': 'local',
          'clientId': 'local',
          'appType': 'server_local',
          'name': 'Local',
          'installationId': 'install',
        },
        const AppViewContext(
          serverId: null,
          canManage: true,
          promptTextConsent: false,
        ),
      );
      expect(view.origin, AppOrigin.internal);
      expect(view.added, isTrue);
    });

    test('a waiting update needs a manager, not a member', () {
      final record = _marketplaceRecord({'permissionApprovalRequired': true});
      expect(
        raftAppView(record, _manager).state,
        AppCardState.updateNeedsApproval,
      );
      expect(raftAppView(record, _manager).needsAttention, isTrue);
      expect(raftAppView(record, _member).state, AppCardState.normal);
    });

    test('agent text to confirm counts only while its flag is on', () {
      final record = _marketplaceRecord({
        'promptTextConfirmationRequired': true,
      });
      expect(
        raftAppView(record, _manager).state,
        AppCardState.updateNeedsApproval,
      );
      expect(
        raftAppView(
          record,
          const AppViewContext(
            serverId: 'here',
            canManage: true,
            promptTextConsent: false,
          ),
        ).state,
        AppCardState.normal,
      );
    });

    test("the install badge's bucket is its reach, never a count", () {
      final view = raftAppView(
        _marketplaceRecord({
          'marketplaceInstallBadge': {'kind': 'bucket', 'bucket': '100_plus'},
        }),
        _manager,
      );
      expect(view.reach, AppReach.hundredPlus);
      expect(
        raftAppView(
          _marketplaceRecord({
            'marketplaceInstallBadge': {'kind': 'new'},
          }),
          _manager,
        ).reach,
        isNull,
      );
    });
  });

  group('connectedServiceView', () {
    test("one of Raft's listings is from the Marketplace, listed by Raft", () {
      final view = connectedServiceView(_service(), canManage: true);
      expect(view.kind, AppKind.connectedService);
      expect(view.origin, AppOrigin.marketplace);
      expect(view.listedByRaft, isTrue);
      expect(view.endpointHost, isNull);
      expect(view.added, isTrue);
      expect(view.official, isFalse);
    });

    test('one added by its MCP URL carries its host only', () {
      final view = connectedServiceView(
        _service({
          'source': {
            'kind': 'url',
            'templateKey': null,
            'maintainedByRaft': false,
          },
          'endpointHost': 'mcp.feishu.cn',
        }),
        canManage: true,
      );
      expect(view.origin, AppOrigin.url);
      expect(view.endpointHost, 'mcp.feishu.cn');
    });

    test("the shared account's state is a manager's only", () {
      Map<String, dynamic> status(String value) => _service({
        'status': {'defaultConnectionStatus': value},
      });
      expect(
        connectedServiceView(status('error'), canManage: true).state,
        AppCardState.cannotConnect,
      );
      expect(
        connectedServiceView(status('expired'), canManage: true).state,
        AppCardState.signInExpired,
      );
      expect(
        connectedServiceView(status('needs_auth'), canManage: true).state,
        AppCardState.signInExpired,
      );
      expect(
        connectedServiceView(status('pending'), canManage: true).state,
        AppCardState.normal,
      );
      expect(
        connectedServiceView(status('error'), canManage: false).state,
        AppCardState.normal,
      );
      // Today's servers send no status at all.
      expect(
        connectedServiceView({
          ..._service(),
          'status': null,
        }, canManage: true).state,
        AppCardState.normal,
      );
    });
  });

  group('listingView', () {
    test('an App listing reads as its record, with the listing facts', () {
      final view = listingView({
        'id': 'app:garden',
        'kind': 'app',
        'publisherName': 'Listing publisher',
        'installBucket': '10_plus',
        'installed': false,
        'app': _marketplaceRecord({
          'publisherServerName': null,
          'publisherName': null,
          'installedAt': null,
        }),
      }, _manager);
      expect(view.id, 'app:garden');
      expect(view.appId, 'garden');
      expect(view.kind, AppKind.raftApp);
      expect(view.publisherName, 'Listing publisher');
      expect(view.reach, AppReach.tenPlus);
      expect(view.added, isFalse);
    });

    test("a service listing is Raft's, made by adding it", () {
      final view = listingView({
        'id': 'mcp:notion',
        'kind': 'mcp',
        'templateKey': 'notion',
        'name': 'Notion',
        'description': 'Docs',
        'logoUrl': null,
        'publisherName': 'Notion Labs',
        'installBucket': '1k_plus',
        'installed': true,
      }, _manager);
      expect(view.kind, AppKind.connectedService);
      expect(view.appId, isNull);
      expect(view.logoSeed, 'notion');
      expect(view.origin, AppOrigin.marketplace);
      expect(view.listedByRaft, isTrue);
      expect(view.publisherName, 'Notion Labs');
      expect(view.reach, AppReach.thousandPlus);
      expect(view.added, isTrue);
      expect(view.state, AppCardState.normal);
    });
  });

  test('the strongest state wins a tie, normal when none applies', () {
    expect(strongestAppCardState(const []), AppCardState.normal);
    expect(
      strongestAppCardState(const [
        AppCardState.updateNeedsApproval,
        AppCardState.cannotConnect,
      ]),
      AppCardState.cannotConnect,
    );
  });

  test(
    'sortAppViews puts needs-attention first and keeps the rest in order',
    () {
      final views = [
        for (final (id, waits) in [
          ('a', false),
          ('b', true),
          ('c', false),
          ('d', true),
          for (var i = 0; i < 40; i++) ('n$i', false),
        ])
          raftAppView(
            _marketplaceRecord({'id': id, 'permissionApprovalRequired': waits}),
            _manager,
          ),
      ];
      expect(
        sortAppViews(views, (view) => view).map((view) => view.id).take(6),
        ['b', 'd', 'a', 'c', 'n0', 'n1'],
      );
      expect(
        sortAppViews(views, (view) => view).map((view) => view.id).last,
        'n39',
      );
    },
  );
}
