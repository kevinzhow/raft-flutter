// Official Web v1.45 Apps page cases (checklist W45-15-13):
//   components.apps.app-card.{states,narrow}[.dark]
//   screens.apps.yours.{admin,member,no-match}[.narrow][.dark]
//   screens.apps.discover.{admin,member-no-discover,detail,service-detail}…
//
// React mounts the real IntegrationsSection (variant "page") in the whole
// window with no app shell around it, over the fixture answers of
// packages/web/visual-testing/AppsYoursCases.tsx and AppsDiscoverCases.tsx
// (their `fixtureAnswers`), and the App card sheet of AppCardCases.tsx
// (APP_CARD_STATES). Flutter mounts the real Apps page (AppsRoute, the
// standalone IntegrationsView) on a fixture client answering the same reads
// with the same records, and draws the card sheet from the same AppViews with
// the cards the page itself uses (app_cards.dart). The cases' interactions
// (search, Source filter, opening a card) are done by tapping and typing.
//
// screens.apps.discover.install-confirm(.narrow) stay unmapped: see
// [officialAppsUncovered].
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_client/raft_client.dart' show RaftRecord;
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/raft_navigation_history.dart';
import 'package:raft_flutter/data/workspace_entity_directory.dart'
    show WorkspaceEntityKind;
import 'package:raft_flutter/data/workspace_controller.dart';
import 'package:raft_flutter/features/app_cards.dart';
import 'package:raft_flutter/features/app_view.dart';
import 'package:raft_flutter/features/apps_route.dart';
import 'package:raft_flutter/features/yours_apps.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:raft_ui/recipes.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../parity_harness.dart';
import 'members_settings/fixture_client.dart';

const _at = '2026-10-01T00:00:00.000Z';

// --- AppCardCases.tsx ------------------------------------------------------

const _base = AppView(
  id: 'visual-app',
  kind: AppKind.raftApp,
  appId: 'visual-app',
  name: 'Linear',
  description: 'Plan work, track issues and keep the roadmap in one place.',
  logoUrl: null,
  logoSeed: 'linear',
  official: false,
  origin: AppOrigin.marketplace,
  publisherName: 'Linear',
  listedByRaft: false,
  endpointHost: null,
  createdByUserId: null,
  reach: null,
  added: true,
  state: AppCardState.normal,
);

AppView _card({
  String? id,
  AppKind? kind,
  String? name,
  String? description,
  bool noDescription = false,
  bool? official,
  AppOrigin? origin,
  String? publisherName,
  bool noPublisher = false,
  bool? listedByRaft,
  String? createdByUserId,
  AppReach? reach,
  bool? added,
  AppCardState? state,
}) => AppView(
  id: id ?? _base.id,
  kind: kind ?? _base.kind,
  appId: id ?? _base.appId,
  name: name ?? _base.name,
  description: noDescription ? null : description ?? _base.description,
  logoUrl: null,
  logoSeed: id ?? _base.logoSeed,
  official: official ?? _base.official,
  origin: origin ?? _base.origin,
  publisherName: noPublisher ? null : publisherName ?? _base.publisherName,
  listedByRaft: listedByRaft ?? _base.listedByRaft,
  endpointHost: null,
  createdByUserId: createdByUserId,
  reach: reach,
  added: added ?? _base.added,
  state: state ?? _base.state,
);

/// APP_CARD_STATES: (state, view, Discover variant, maker's name).
final _cardStates = <(String, AppView, bool, String?)>[
  ('normal', _card(reach: AppReach.hundredPlus), false, null),
  (
    'official',
    _card(
      id: 'stamp',
      name: 'Stamp',
      description:
          'Connect GitHub: agents push code and open pull requests; you '
          'review and merge.',
      official: true,
      publisherName: 'Raft',
      reach: AppReach.thousandPlus,
    ),
    false,
    null,
  ),
  (
    'internal',
    _card(
      id: 'deploys',
      name: 'Deploy bot',
      description: 'Posts each deploy to #releases.',
      origin: AppOrigin.internal,
      noPublisher: true,
      createdByUserId: 'visual-alice',
    ),
    false,
    'Alice',
  ),
  (
    'shared',
    _card(
      id: 'ledger',
      name: 'Ledger',
      description: 'Expense reports for the finance team.',
      origin: AppOrigin.shared,
      publisherName: 'Acme Finance',
    ),
    false,
    null,
  ),
  (
    'long-name-long-description',
    _card(
      id: 'long',
      name:
          'Customer Relationship and Revenue Operations Workbench for '
          'Enterprise Teams',
      description:
          'Find any account, contact or opportunity, read its whole history, '
          'draft the follow-up and log the call, without leaving the '
          'conversation you are in. Works across every pipeline and region '
          'your team has set up, and keeps each record in step with the '
          'source.',
      official: true,
      publisherName:
          'Customer Relationship and Revenue Operations Software Incorporated',
      reach: AppReach.tenPlus,
    ),
    false,
    null,
  ),
  (
    'updateNeedsApproval',
    _card(
      id: 'figma',
      name: 'Figma',
      description: 'Read files and comments, and post design updates.',
      publisherName: 'Figma',
      state: AppCardState.updateNeedsApproval,
    ),
    false,
    null,
  ),
  (
    'signInExpired',
    _card(
      id: 'notion',
      kind: AppKind.connectedService,
      name: 'Notion',
      description: "Search and edit your team's pages.",
      publisherName: 'Notion',
      listedByRaft: true,
      state: AppCardState.signInExpired,
    ),
    false,
    null,
  ),
  (
    'cannotConnect',
    _card(
      id: 'wiki',
      kind: AppKind.connectedService,
      name: 'Team wiki',
      noDescription: true,
      origin: AppOrigin.internal,
      noPublisher: true,
      state: AppCardState.cannotConnect,
    ),
    false,
    null,
  ),
  (
    'discover-add',
    _card(
      id: 'sentry',
      name: 'Sentry',
      description: 'See errors and releases, and triage issues.',
      publisherName: 'Sentry',
      reach: AppReach.hundredPlus,
      added: false,
    ),
    true,
    null,
  ),
  ('discover-added', _card(reach: AppReach.hundredPlus), true, null),
];

Widget _cardCell(BuildContext context, String state, Widget card) {
  final t = RaftTokens.of(context);
  final label = RaftMonoRecipe.resolve(
    size: RaftMonoRecipeSize.meta,
    states: t.recipeStates(),
    tokens: t.recipeTokens,
  ).base.text(t.recipeTokens);
  return Column(
    key: ValueKey('app-card-case-$state'),
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 4,
    children: [
      Text(state, style: label),
      card,
    ],
  );
}

Widget _cardSheet(ParityContext ctx) {
  final narrow = ctx.id.contains('.narrow');
  return Builder(
    builder: (context) {
      void noop() {}
      final cells = [
        for (final (state, view, discover, creator) in _cardStates)
          _cardCell(
            context,
            state,
            discover
                ? discoverAppCard(
                    context,
                    view,
                    key: ValueKey('app-card-${view.id}-$state'),
                    onOpen: noop,
                    onAdd: noop,
                  )
                : yoursAppCard(
                    context,
                    // Only the view is drawn; the entry kind says what the
                    // card opens, which the sheet does not use.
                    YoursServiceApp(key: state, view: view, app: const {}),
                    onOpen: noop,
                    onAction: noop,
                    creatorName: creator,
                  ),
          ),
        _cardCell(context, 'skeleton', const RaftAppCardSkeleton()),
      ];
      // `grid w-[360px] grid-cols-1 gap-3 p-4` / `w-[960px] grid-cols-2 gap-3 p-6`.
      final grid = narrow
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: cells,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                for (var i = 0; i < cells.length; i += 2)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 12,
                    children: [
                      Expanded(child: cells[i]),
                      Expanded(
                        child: i + 1 < cells.length
                            ? cells[i + 1]
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
              ],
            );
      // `<main className="bg-layer-canvas text-foreground">`.
      return Material(
        color: RaftTokens.of(context).canvas,
        child: Align(
          alignment: Alignment.topLeft,
          child: ctx.target(
            SizedBox(
              width: narrow ? 360 : 960,
              child: Padding(
                padding: EdgeInsets.all(narrow ? 16 : 24),
                child: grid,
              ),
            ),
          ),
        ),
      );
    },
  );
}

final ParityCase _appCardSheet = ParityCase(
  widgets: const ['raft_ui:RaftAppCard', 'raft_ui:RaftAppCardSkeleton'],
  notes:
      'AppCardCases.tsx APP_CARD_STATES: each AppView under its state, drawn '
      'with the Apps page cards (yoursAppCard / discoverAppCard), plus the '
      'skeleton; two columns in 960px, or one in 360px.',
  build: _cardSheet,
);

// --- AppsYoursCases.tsx / AppsDiscoverCases.tsx ----------------------------

Map<String, dynamic> _record(
  String id,
  String name,
  String description, [
  Map<String, dynamic> fields = const {},
]) => {
  'id': id,
  'serverId': 'visual-publisher-server',
  'clientId': id,
  'appType': 'third_party_global',
  'publishStatus': 'published',
  'category': 'Developer Tools',
  'dataAccessSummary': null,
  'publishRejectionReason': null,
  'name': name,
  'description': description,
  'whenToUse': null,
  'homepageUrl': 'https://$id.example.com',
  'returnUrl': 'https://$id.example.com/callback',
  'agentManifestUrl': null,
  'allowedScopes': ['openid', 'profile'],
  'logoUrl': null,
  'humanMarketplaceVisible': true,
  'enableBot': false,
  'createdByUserId': 'visual-publisher',
  'createdAt': _at,
  'updatedAt': _at,
  ...fields,
};

/// The MarketplaceOAuthClientRecord fields over a record.
Map<String, dynamic> _marketplaceRecord(
  String id,
  String name,
  String description,
  String publisher, {
  bool installed = true,
  Map<String, dynamic> fields = const {},
}) => {
  ..._record(id, name, description),
  'official': false,
  'purpose': '',
  'installationId': installed ? '$id-install' : null,
  'installStatus': installed ? 'active' : null,
  'botGrant': null,
  'installedAt': installed ? _at : null,
  'marketplaceInstallBadge': {'kind': 'none'},
  'publisherName': null,
  'publisherServerName': publisher,
  'privateShared': false,
  'appNotificationGroups': const [],
  'appNotificationEvents': const [],
  'appNotificationReviewPending': false,
  'appNotificationPendingRevisionId': null,
  'appNotificationPendingGroups': const [],
  'appNotificationPendingEvents': const [],
  ...fields,
};

Map<String, dynamic> _badge(String bucket) => {
  'kind': 'bucket',
  'bucket': bucket,
};

Map<String, dynamic> _service(
  String id,
  String name,
  String description,
  String kind, {
  String? templateKey,
  String? publisherName,
}) => {
  'kind': 'mcp',
  'id': id,
  'name': name,
  'description': description,
  'logoUrl': null,
  'homepageUrl': null,
  'category': 'Productivity & Collaboration',
  'distribution': 'server_local',
  'source': {
    'kind': kind,
    'templateKey': kind == 'template' ? templateKey ?? id : null,
    'maintainedByRaft': kind == 'template',
    'publisherName': publisherName,
  },
  // No default account to read: the card's normal state.
  'status': {
    'health': 'reachable',
    'toolCount': 12,
    'connectionCount': 1,
    'actionNeeded': 0,
    'defaultConnectionStatus': null,
  },
};

/// AppsYoursCases.tsx fixtureAnswers: what waits (`needsAdminReview`) is
/// marked for App managers only.
MsRoutes _yoursRoutes(ParityContext ctx, {required bool manager}) {
  final fx = ctx.fixtureData;
  final here = fx['server']['id'] as String;
  final owner = fx['humans']['owner'] as Map;
  const long =
      'Customer Relationship and Revenue Operations Workbench for Enterprise '
      'Teams';
  final marketplace = [
    _marketplaceRecord(
      'visual-stamp',
      'Stamp',
      'Connect GitHub: agents push code and open pull requests; you review '
          'and merge.',
      'Raft',
      fields: {'official': true, 'marketplaceInstallBadge': _badge('1k_plus')},
    ),
    _marketplaceRecord(
      'visual-linear',
      'Linear',
      'Plan work, track issues and keep the roadmap in one place.',
      'Linear',
      fields: {'marketplaceInstallBadge': _badge('100_plus')},
    ),
    _marketplaceRecord(
      'visual-figma',
      'Figma',
      'Read files and comments, and post design updates.',
      'Figma',
      fields: {
        'permissionApprovalRequired': true,
        if (manager) 'needsAdminReview': true,
      },
    ),
    _marketplaceRecord(
      'visual-ledger',
      'Ledger',
      'Expense reports for the finance team.',
      'Acme Finance',
      fields: {
        'publishStatus': 'private',
        'humanMarketplaceVisible': false,
        'privateShared': true,
      },
    ),
    _marketplaceRecord(
      'visual-workbench',
      long,
      'Find any account, contact or opportunity, read its whole history, '
          'draft the follow-up and log the call, without leaving the '
          'conversation you are in.',
      'Customer Relationship and Revenue Operations Software Incorporated',
      fields: {'marketplaceInstallBadge': _badge('10_plus')},
    ),
  ];
  Map<String, dynamic> builtHere(
    String id,
    String name,
    String description, [
    Map<String, dynamic> fields = const {},
  ]) => _record(id, name, description, {
    'serverId': here,
    'appType': 'server_local',
    'publishStatus': 'private',
    'humanMarketplaceVisible': false,
    'createdByUserId': owner['id'],
    ...fields,
  });
  final clients = [
    builtHere(
      'visual-deploys',
      'Deploy bot',
      'Posts each deploy to #releases.',
      {'installationId': 'visual-deploys-install', 'installStatus': 'active'},
    ),
    // Its maker is no longer among the Server's people.
    builtHere(
      'visual-draft',
      'Draft tool',
      'A tool this server is still building.',
      {'createdByUserId': 'visual-human-left'},
    ),
  ];
  final services = [
    _service(
      'visual-notion',
      'Notion',
      "Search and edit your team's pages.",
      'template',
    ),
    _service(
      'visual-wiki',
      'Team wiki',
      "The team's own wiki, connected by its address.",
      'url',
    ),
  ];
  return {
    'GET /integrations/marketplace': (_) => marketplace,
    'GET /integrations/clients': (_) => clients,
    'GET /integrations/overview': (_) => const <Object>[],
    'GET /mcp/apps': (_) => {'apps': services},
    // Discover's count in the scope.
    'GET /integrations/marketplace/listings': (_) => {
      'items': const <Object>[],
      'total': 24,
      'nextCursor': null,
    },
    'GET /integrations/link-preview-consents': (_) => {
      'allowed': const <Object>[],
      'declined': const <Object>[],
    },
    // The Server's people, as the app shell has read them: the owner alone.
    'GET /servers/$here/members': (_) => [
      {
        'userId': owner['id'],
        'serverId': here,
        'email': owner['email'],
        'name': owner['name'],
        'displayName': owner['displayName'],
        'description': owner['description'],
        'avatarUrl': null,
        'role': 'owner',
        'joinedAt': _at,
        'membershipStatus': 'active',
      },
    ],
  };
}

Map<String, dynamic> _appListing(Map<String, dynamic> record, String? bucket) =>
    {
      'id': 'app:${record['id']}',
      'kind': 'app',
      'name': record['name'],
      'description': record['description'],
      'logoUrl': record['logoUrl'],
      'category': record['category'],
      'installBucket': bucket,
      'publishedAt': _at,
      'installed': record['installedAt'] != null,
      'publisherName': record['publisherServerName'],
      'app': record,
    };

Map<String, dynamic> _serviceListing(
  String templateKey,
  String name,
  String description,
  String? publisherName,
  bool installed,
  String? bucket,
) => {
  'id': 'mcp:$templateKey',
  'kind': 'mcp',
  'templateKey': templateKey,
  'name': name,
  'description': description,
  'logoUrl': null,
  'category': 'Productivity & Collaboration',
  'homepageUrl': 'https://$templateKey.example.com',
  'publisherName': publisherName,
  'installBucket': bucket,
  'publishedAt': _at,
  'installed': installed,
};

/// AppsDiscoverCases.tsx fixtureAnswers: Tracker and Notion added, the rest
/// not; Stamp (Raft's, not added) is recommended.
MsRoutes _discoverRoutes() {
  Map<String, dynamic> raftApp(
    String id,
    String name,
    String description,
    String publisher, [
    Map<String, dynamic> fields = const {},
  ]) => _marketplaceRecord(
    id,
    name,
    description,
    publisher,
    installed: false,
    fields: {'category': 'Productivity & Collaboration', ...fields},
  );
  final stamp = raftApp(
    'visual-stamp',
    'Stamp',
    'Connect GitHub: agents push code and open pull requests; you review and '
        'merge.',
    'Raft',
    {
      // The recommendation is by this client ID, in the official registry.
      'clientId': 'stamp',
      'official': true,
      'serverId': 'raft-official',
      'category': 'Developer Tools',
      'marketplaceInstallBadge': _badge('1k_plus'),
    },
  );
  final tracker = raftApp(
    'visual-tracker',
    'Tracker',
    'Track bugs and feature requests from chat.',
    'Acme',
    {
      'installationId': 'visual-tracker-install',
      'installStatus': 'active',
      'installedAt': _at,
    },
  );
  final retro = raftApp(
    'visual-retro',
    'Retro Board',
    'Runs team retros: collects notes, groups them, and posts a summary card.',
    'Acme Studio',
  );
  final workbench = raftApp(
    'visual-workbench',
    'Customer Relationship and Revenue Operations Workbench for Enterprise '
        'Teams',
    'Find any account, contact or opportunity, read its whole history, draft '
        'the follow-up and log the call, without leaving the conversation you '
        'are in.',
    'Customer Relationship and Revenue Operations Software Incorporated',
  );
  final listings = [
    _appListing(stamp, '1k_plus'),
    _appListing(tracker, '10_plus'),
    _serviceListing(
      'visual-notion',
      'Notion',
      "Search and edit your team's pages.",
      'Notion',
      true,
      '100_plus',
    ),
    _serviceListing(
      'visual-linear',
      'Linear',
      'Create issues, update their status and organize cycles.',
      'Linear',
      false,
      '100_plus',
    ),
    _appListing(retro, '10_plus'),
    _serviceListing(
      'visual-postgres',
      'Postgres',
      'Run read-only queries on your database.',
      null,
      false,
      null,
    ),
    _appListing(workbench, null),
  ];
  final notion = _service(
    'visual-notion-app',
    'Notion',
    "Search and edit your team's pages.",
    'template',
    templateKey: 'visual-notion',
    publisherName: 'Notion',
  );
  return {
    'GET /integrations/marketplace': (_) => [stamp, tracker, retro, workbench],
    'GET /integrations/marketplace/listings': (_) => {
      'items': listings,
      'total': listings.length,
      'nextCursor': null,
    },
    'GET /integrations/clients': (_) => const <Object>[],
    'GET /integrations/overview': (_) => const <Object>[],
    'GET /mcp/apps': (_) => {
      'apps': [notion],
    },
    'GET /integrations/link-preview-consents': (_) => {
      'allowed': const <Object>[],
      'declined': const <Object>[],
    },
  };
}

/// The page over [routes], as the fixture owner or, for a `.member` case, a
/// member; Discover cases open from the page's address with `?tab=discover`.
WorkspaceController _appsWorkspace(ParityContext ctx, MsRoutes routes) {
  SharedPreferences.setMockInitialValues({});
  final fixture = MsFixture(ctx);
  final member = ctx.id.contains('.member');
  final (w, _) = fixture.workspace(
    routes,
    // Every other read answers `{ data: [] }`, and the agent-text consent
    // flag (a POST) reads as off.
    fallback: (method, path, data) =>
        method == 'POST' ? {'enabled': false} : const <Object>[],
  );
  if (member) {
    final server = RaftRecord({...fixture.server, 'role': 'member'});
    w
      ..server = server
      ..servers = [server];
  }
  final slug = fixture.server['slug'] as String;
  w.bindNavigation();
  w.navigation.navigate(
    RaftLocation.parse(
      ctx.id.startsWith('screens.apps.discover.')
          ? '/s/$slug/apps?tab=discover'
          : '/s/$slug/apps',
    ),
    kind: RaftNavigationKind.replace,
  );
  // AppsYoursCases.tsx primes the Server's people as the app shell has read
  // them (who made an App built here); the page reads no list of its own.
  if (!ctx.id.startsWith('screens.apps.discover.')) {
    w.entityDirectory.ensure(const [WorkspaceEntityKind.members]);
  }
  return w;
}

Widget _appsPage(ParityContext ctx, MsRoutes routes) {
  final w = _appsWorkspace(ctx, routes);
  return Scaffold(
    body: AppsRoute(
      workspace: w,
      // On a phone the page is pushed, with Back.
      onBack: ctx.width < 768 ? () {} : null,
    ),
  );
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

final ParityCase _appsYours = ParityCase(
  widgets: const [
    'raft_flutter:AppsRoute',
    'raft_flutter:IntegrationsView',
    'raft_ui:RaftConnectedAppsSection',
    'raft_ui:RaftAppCard',
  ],
  notes:
      'AppsYoursCases.tsx: the real Apps page on Yours over the fixture '
      'answers (five Apps from other Servers, two built here, two connected '
      'services); `.member` reads it as a member; `no-match` types '
      '"calendar" and picks Shared in the Source filter.',
  settle: const Duration(milliseconds: 600),
  build: (ctx) =>
      _appsPage(ctx, _yoursRoutes(ctx, manager: !ctx.id.contains('.member'))),
  interact: (t, ctx) async {
    await _settle(t);
    if (!ctx.id.contains('.no-match')) return;
    await t.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('connected-apps-search')),
        matching: find.byType(EditableText),
      ),
      'calendar',
    );
    await _settle(t);
    // At 1280px the toolbar's Clear all, shown once the search narrows the
    // list, lies over the Source filter's end (the search keeps its width):
    // press the part of the filter that shows, as a person would.
    final filter = find.byKey(const ValueKey('apps-filter-origin'));
    await t.tapAt(
      t.getTopLeft(filter) + Offset(12, t.getSize(filter).height / 2),
    );
    await _settle(t);
    await t.tap(find.text('Shared').hitTestable().last);
    await _settle(t);
    expect(find.byKey(const ValueKey('apps-no-match-clear-all')), findsOne);
  },
);

final ParityCase _appsDiscover = ParityCase(
  widgets: const [
    'raft_flutter:AppsRoute',
    'raft_flutter:IntegrationsView',
    'raft_ui:RaftConnectedAppsSection',
    'raft_ui:RaftAppCard',
  ],
  notes:
      'AppsDiscoverCases.tsx: the real Apps page opened at ?tab=discover over '
      'the fixture listings (Stamp recommended); `member-no-discover` is a '
      'member on the same link (Yours alone); `detail` opens Retro Board and '
      '`service-detail` Linear by their cards.',
  settle: const Duration(milliseconds: 600),
  build: (ctx) => _appsPage(ctx, _discoverRoutes()),
  interact: (t, ctx) async {
    await _settle(t);
    final open = switch (ctx.id) {
      final id when id.startsWith('screens.apps.discover.service-detail') =>
        'apps-marketplace-row-mcp:visual-linear',
      final id when id.startsWith('screens.apps.discover.detail') =>
        'apps-marketplace-row-app:visual-retro',
      _ => null,
    };
    if (open == null) return;
    final card = find.byKey(ValueKey(open));
    await t.ensureVisible(card);
    await _settle(t);
    // The card's face opens it (not its Add).
    await t.tap(
      find.descendant(of: card, matching: find.byType(RaftCard)).first,
    );
    await _settle(t);
  },
);

final Map<String, ParityCase> officialAppsCases = {
  for (final id in const [
    'components.apps.app-card.narrow',
    'components.apps.app-card.narrow.dark',
    'components.apps.app-card.states',
    'components.apps.app-card.states.dark',
  ])
    id: _appCardSheet,
  for (final view in const ['admin', 'member', 'no-match'])
    for (final size in const ['', '.narrow'])
      for (final theme in const ['', '.dark'])
        'screens.apps.yours.$view$size$theme': _appsYours,
  for (final id in const [
    'screens.apps.discover.admin',
    'screens.apps.discover.admin.dark',
    'screens.apps.discover.admin.narrow',
    'screens.apps.discover.detail',
    'screens.apps.discover.detail.narrow',
    'screens.apps.discover.member-no-discover',
    'screens.apps.discover.member-no-discover.narrow',
    'screens.apps.discover.service-detail',
    'screens.apps.discover.service-detail.dark',
    'screens.apps.discover.service-detail.narrow',
  ])
    id: _appsDiscover,
};

final Map<String, ParityUncovered> officialAppsUncovered = {
  for (final id in const [
    'screens.apps.discover.install-confirm',
    'screens.apps.discover.install-confirm.narrow',
  ])
    id: const ParityUncovered(
      ParityGap.harnessTodo,
      'Web 1.45 opens a Raft App card’s Add as its own install confirmation '
      '(MarketplaceInstallConfirm: what installing approves, which agents can '
      'use it, Cancel / Add). Flutter has no such confirmation: a Raft App '
      'card’s Add opens the listing detail (_addListingRow in '
      'integrations_views.dart), so the confirmation state cannot be reached.',
    ),
};
