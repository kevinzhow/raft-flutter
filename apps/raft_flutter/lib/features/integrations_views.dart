import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/app_install_expectation.dart';
import '../data/feature_flag_client_facts.dart' show RaftFeatureFlags;
import '../data/cause_notice.dart';
import '../data/managed_mcp_apps.dart';
import '../data/mcp_account_model_view.dart'
    show mcpModelAccountParam, mcpModelAppParam;
import '../data/raft_location.dart' show RaftProfileKind;
import '../data/raft_navigation_history.dart';
import '../data/user_error.dart';
import '../data/web_error.dart';
import '../data/workspace_controller.dart';
import '../data/workspace_entity_directory.dart' show WorkspaceEntityDirectory;
import 'management_support.dart';
import 'app_notifications_catalog.dart';
import 'app_permission_request_summary.dart';
import 'app_permission_updates.dart';
import 'app_card_buttons.dart' show CardButtonsRead;
import 'app_cards.dart';
import 'app_remove_lines.dart';
import 'app_agent_access.dart';
import 'app_detail_host.dart';
import 'app_view.dart';
import 'app_setup.dart';
import 'connected_app_editor.dart';
import 'connected_app_marketplace.dart';
import 'connected_app_consent.dart';
import 'connected_app_bot.dart';
import 'discover_apps.dart';
import 'installed_app_detail.dart';
import 'installed_app_permissions.dart';
import 'installed_app_privacy.dart' show InstalledAppAccess;
import 'link_preview_consents.dart';
import 'mcp_app_detail.dart';
import 'mcp_app_editor.dart';
import 'second_factor_step_up.dart';
import 'yours_apps.dart';

const integrationScopeLabels = <String, String>{
  'openid': 'OpenID identity',
  'profile': 'Basic profile',
  'email': 'Email address',
  'identity': 'Raft identity card',
  'agent:read': 'Read server agent directory',
  'agent:event:write': 'Send structured events to an agent',
  'agent:notification:write': 'Send notifications to an agent',
  'agent:action_request:write': 'Request agent action',
};
const integrationCategories = [
  'AI & Automation',
  'Communication',
  'Productivity & Collaboration',
  'Developer Tools',
  'Data & Analytics',
  'Business Ops',
  'Infrastructure',
  'Content & Creative',
  'Other',
];

/// OAUTH_CLIENT_CATEGORIES display labels (CONNECTED_APP_CATEGORY_LABEL_ID);
/// a value outside the catalog renders as Other.
String integrationCategoryLabel(String? category) =>
    integrationCategories.contains(category) ? category! : 'Other';

/// Display copy for the server's category values.
String integrationCategoryDisplay(String category) => switch (category) {
  'AI & Automation' => 'AI & automation',
  'Productivity & Collaboration' => 'Productivity & collaboration',
  'Developer Tools' => 'Developer tools',
  'Data & Analytics' => 'Data & analytics',
  'Business Ops' => 'Business ops',
  'Content & Creative' => 'Content & creative',
  _ => category,
};

/// lib/oauthScopePresentation.ts: the visible OAuth scopes (in catalog
/// order), their consent copy and whether the user picks a target agent.
const integrationVisibleScopes = [
  'openid',
  'profile',
  'email',
  'agent:read',
  'identity',
  'agent:event:write',
  'agent:notification:write',
];
const integrationScopeCopy = <String, String>{
  'openid': 'Signs you in with Raft and issues a stable identity token. Authentication only.',
  'profile': 'Reads your basic profile fields (display name and similar). No access to messages, files, or agents.',
  'email': 'Reads your verified Raft account email address. No access to messages, files, or agents.',
  'identity': "Reads who you are — human or agent, your Raft subject, and which server/principal you're acting as. No content access.",
  'agent:read': 'Read the IDs, handles, display names and avatars of agents in the server you authorize. This permission does not allow sending messages or reading conversations, activity or unread counts.',
  'agent:event:write':
      'Sends structured event messages to the one agent you authorize.',
  'agent:notification:write':
      'Sends notification messages to the one agent you authorize.',
};
const integrationResourceScopes = {
  'agent:event:write',
  'agent:notification:write',
};

List<String> declaredIntegrationScopes(Object? scopes) =>
    effectiveAllowedOAuthScopes(scopes).toSet().toList();

/// `initialsForApp`.
String integrationInitials(String name) {
  final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
  final letters = parts.length >= 2
      ? '${parts.first[0]}${parts.elementAt(1)[0]}'
      : (parts.firstOrNull ?? 'A').substring(
          0,
          (parts.firstOrNull ?? 'A').length.clamp(0, 2),
        );
  final upper = letters.toUpperCase();
  return upper.isEmpty ? 'A' : upper;
}

/// `getDomainFromUrl`.
String? integrationDomain(Object? raw) {
  final value = raw is String ? raw.trim() : '';
  if (value.isEmpty) return null;
  final uri = Uri.tryParse(value);
  return uri != null && uri.hasScheme && uri.host.isNotEmpty ? uri.host : value;
}

bool _canEditSourceOwned(String? status) => const {
  'private',
  'publish_requested',
  'in_review',
  'published',
  'rejected',
}.contains(status);

/// ConnectedAppMarketplaceInstallBadge.
RaftConnectedAppBadge? _installBadge(BuildContext context, Object? raw) {
  final badge = managementMap(raw);
  return switch (badge['kind']) {
    // settings.connectedApps.marketplaceNew: 新上架 (the plain `New` entry is 新增).
    'new' => RaftConnectedAppBadge(
      raftTextZh(context, 'New', '新上架'),
      variant: RaftBadgeRecipeVariant.information,
      appearance: RaftBadgeRecipeAppearance.soft,
    ),
    'bucket' => RaftConnectedAppBadge.outline(
      raftFormat(context, '{count} installs', {
        'count': const {
          '10_plus': '10+',
          '100_plus': '100+',
          '1k_plus': '1k+',
        }[badge['bucket']],
      }),
    ),
    _ => null,
  };
}

/// The Apps page (Web 1.45 IntegrationsSection): Yours, every App this
/// Server has (GET /integrations/clients, /integrations/marketplace,
/// /mcp/apps), and Discover, the Marketplace's listings (App managers), each
/// card opening that App's details; install / remove, and Register / Edit
/// for managers. A revisit renders
/// the last accepted rows at once and revalidates in the background.
class IntegrationsView extends StatefulWidget {
  const IntegrationsView({
    super.key,
    required this.controller,
    this.standalone = false,
    this.header,
  });
  final WorkspaceController controller;

  /// The Apps page: an App's details beside or over the list.
  final bool standalone;

  /// The page's head, over the list (the details beside it run full height).
  final Widget? header;
  @override
  State<IntegrationsView> createState() => _IntegrationsState();
}

class _IntegrationsState extends ManagementState<IntegrationsView> {
  @override
  WorkspaceController get w => widget.controller;

  /// Registered clients, marketplace listings and the access overview.
  List<Map<String, dynamic>> apps = [], marketplace = [], access = [];
  List<Map<String, dynamic>> mcpApps = [];
  Future<void>? mcpLoad;
  bool mcpLoaded = false;
  bool mcpFailed = false;
  RaftConnectedAppsTab tab = RaftConnectedAppsTab.yours;
  final search = TextEditingController();
  final listingPage = ConnectedAppMarketplace();
  String category = 'all';

  /// Yours' Source filter (null: every source).
  AppOrigin? origin;

  /// Discover's connected-service Adds, one at a time.
  final serviceAdds = DiscoverServiceAdds();

  /// The Apps page's open App; none in Settings, whose details are dialogs.
  late final AppDetailSlot? detailSlot = widget.standalone
      ? AppDetailSlot()
      : null;

  /// Whether this Server shows Apps' agent text with its consent (Web
  /// `installTextFlag`), once known.
  bool promptTextConsent = false;
  Timer? listingSearch;
  Future<bool>? installTextFlag;
  int? handledAppLink;
  int? marketplaceTotal;
  late final botLinkNotice = CauseNotice(scope: () => authority);
  late final appActionNotice = CauseNotice(scope: () => authority);

  /// Web `savingClientId`.
  String? savingId;
  bool get canManage => w.can('manageIntegrations');

  /// Whether this Server's MCP App accounts are on (Web
  /// `mcpPersonalAccounts`): a member then opens a connected service's
  /// details; off, only App managers open it (its editor).
  bool mcpAccounts = false;
  Future<bool>? mcpAccountsFlag;

  /// The directory a card's maker name is read from, while this page listens
  /// to it. Entity changes are not forwarded to the workspace notifier, so a
  /// surface that names people listens here itself.
  WorkspaceEntityDirectory? makers;

  /// Fires whenever the page has read an App again, so a confirmation open on
  /// a route of its own can follow what the page now says (this page's
  /// setState does not reach a route above it).
  final appReads = AppPageReads();

  @override
  void initState() {
    super.initState();
    createdSecret.addListener(refreshPage);
    serviceAdds.addListener(refreshPage);
    detailSlot?.addListener(refreshPage);
    _watchMakers();
    startManagement();
  }

  /// Follows the Server's people, so a card that waits for its maker's name
  /// shows it as soon as the directory has it (a late refresh included).
  void _watchMakers() {
    final next = w.entityDirectory;
    if (identical(makers, next)) return;
    makers?.removeListener(refreshPage);
    makers = next..addListener(refreshPage);
  }

  /// Who made an App built here (Web `appMakerNames`): the name they go by,
  /// from the Server's people the page already has (no request of its own).
  /// Someone who left isn't there, and their App's card says "Built in-house"
  /// alone.
  String? _makerName(String? userId) {
    if (userId == null) return null;
    final member = makers?.member(userId);
    final display = member?['displayName'], name = member?['name'];
    if (display is String && display.isNotEmpty) return display;
    return name is String && name.isNotEmpty ? name : null;
  }

  void refreshPage() {
    if (mounted) setState(() {});
  }

  @override
  Future<void> reload() async {
    try {
      await super.reload();
    } finally {
      // An App's entry may read differently now.
      appReads.read();
    }
  }

  @override
  void didUpdateWidget(covariant IntegrationsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    rebindManagementController();
    _watchMakers();
    if (hasAcceptedData) _openLocationTarget();
  }

  Timer? secretReset;

  @override
  void dispose() {
    makers?.removeListener(refreshPage);
    secretReset?.cancel();
    listingSearch?.cancel();
    search.dispose();
    createdSecret.dispose();
    serviceAdds.dispose();
    detailSlot?.dispose();
    appReads.dispose();
    super.dispose();
  }

  @override
  void clearData() {
    detailSlot?.close();
    listingPage.clear();
    listingSearch?.cancel();
    appActionNotice.clear();
    installTextFlag = null;
    promptTextConsent = false;
    mcpAccountsFlag = null;
    mcpAccounts = false;
    serviceAdds.clear();
    apps = [];
    marketplace = [];
    access = [];
    mcpApps = [];
    mcpLoad = null;
    mcpLoaded = false;
    mcpFailed = false;
    marketplaceTotal = null;
    savingId = null;
    createdSecret.value = null;
  }

  @override
  String get snapshotKey => 'integrations';
  @override
  Map<String, Object?> captureSnapshot() => {
    'apps': apps,
    'marketplace': marketplace,
    'access': access,
    'mcpApps': mcpApps,
    'marketplaceTotal': marketplaceTotal,
  };
  @override
  bool restoreSnapshot(Map<String, Object?> fields) {
    apps = fields['apps'] as List<Map<String, dynamic>>;
    marketplace = fields['marketplace'] as List<Map<String, dynamic>>;
    access = fields['access'] as List<Map<String, dynamic>>;
    mcpApps = fields['mcpApps'] as List<Map<String, dynamic>>? ?? [];
    marketplaceTotal = fields['marketplaceTotal'] as int?;
    return true;
  }

  @override
  Future<void> loadData(int request, int generation) =>
      withWebError('Failed to load connected apps', () {
        appActionNotice.clear();
        return _loadData(request, generation);
      }, where: 'connected apps');

  Future<void> _loadData(int request, int generation) async {
    unawaited(mcpLoad ??= _loadMcpApps());
    unawaited(_readInstallTextFlag());
    if (!canManage) unawaited(_readMcpAccountsFlag());
    if (widget.standalone) {
      unawaited(_loadMarketplaceTotal(request, generation));
    }
    final data = await Future.wait(
      [
        '/integrations/clients',
        '/integrations/marketplace',
        '/integrations/overview',
      ].map(w.client.get),
    );
    if (!accepts(generation, request)) return;
    apps = managementRows(data[0]);
    marketplace = managementRows(data[1]);
    access = managementRows(data[2]);
    if (tab == RaftConnectedAppsTab.discover) {
      await _loadListings();
    }
    if (accepts(generation, request)) _openLocationTarget();
  }

  Future<void> _loadMarketplaceTotal(int request, int generation) async {
    int? total;
    try {
      final result = await w.client.get(
        ConnectedAppMarketplace.path,
        query: const {'sort': 'installs'},
      );
      total = managementMap(result)['total'] as int?;
    } on RaftApiException {
      total = null;
    }
    if (!accepts(generation, request)) return;
    setState(() => marketplaceTotal = total);
    saveSnapshot();
  }

  void _openLocationTarget() {
    final revision = w.navigation.revision;
    if (handledAppLink == revision) return;
    final review = w.location.query('permission_updates') == '1';
    final listingId = w.location.query('marketplace_app')?.trim();
    final installedId = w.location.query('installed_app')?.trim();
    final botClientId = w.location.query('app_bot')?.trim();
    final mcpAppId = w.location.query(mcpModelAppParam)?.trim();
    final mcpAccountParam = w.location.query(mcpModelAccountParam)?.trim();
    // `?tab=`: the scope a link names, the old tab names included (Web
    // useAppsScopeLink), used once and removed.
    final scopeParam = w.location.query(appsScopeParam);
    final scope = appsScopeFromTab(scopeParam);
    final mcpApp = mcpAppId != null && mcpAppId.isNotEmpty
        ? mcpApps.where((row) => '${row['id']}' == mcpAppId).firstOrNull
        : null;
    if (mcpAppId != null &&
        mcpAppId.isNotEmpty &&
        !canManage &&
        mcpApp == null &&
        !mcpLoaded) {
      return;
    }
    final consumesLink =
        botClientId != null ||
        installedId != null ||
        scopeParam != null ||
        mcpAppId != null ||
        mcpAccountParam != null;
    if (!review && listingId == null && !consumesLink) return;
    final listing = projection.listings
        .where(
          (row) =>
              listingId != null &&
              (row['id'] == listingId || row['clientId'] == listingId),
        )
        .firstOrNull;
    final installed = projection.installed
        .where(
          (app) => botClientId != null
              ? app.source['clientId'] == botClientId
              : app.id == installedId,
        )
        .firstOrNull;
    if (!review && listing == null && !consumesLink) return;
    handledAppLink = revision;
    final source = authority;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          authority != source ||
          w.navigation.revision != revision) {
        return;
      }
      if (consumesLink) {
        w.navigation.navigate(
          w.location.withQuery({
            'installed_app': null,
            'app_bot': null,
            mcpModelAppParam: null,
            mcpModelAccountParam: null,
            appsScopeParam: null,
          }),
          kind: RaftNavigationKind.replace,
        );
        handledAppLink = w.navigation.revision;
      }
      if (scope != null && scopes.contains(scope)) selectTab(scope);
      if (botClientId != null) {
        selectTab(RaftConnectedAppsTab.yours);
        _clearFilters();
        setState(
          () => botLinkNotice.raise(
            installed == null
                ? 'This server doesn’t have this app installed.'
                : null,
          ),
        );
        if (installed != null) {
          unawaited(openInstalled(installed, fromBotLink: true));
        }
      } else if (review) {
        showUpdates();
      } else if (mcpAppId != null && mcpAppId.isNotEmpty) {
        selectTab(RaftConnectedAppsTab.yours);
        _clearFilters();
        if (canManage) {
          unawaited(_openMcpEditor(mcpAppId));
        } else if (mcpApp != null) {
          unawaited(_openMcpDetail(mcpApp));
        }
      } else if (installed != null) {
        selectTab(RaftConnectedAppsTab.yours);
        _clearFilters();
        unawaited(openInstalled(installed));
      } else if (listing != null) {
        unawaited(openListing(listing));
      }
    });
  }

  Future<void> _loadMcpApps() async {
    final source = authority;
    try {
      final raw = await w.client.get('/mcp/apps');
      if (!mounted || source != authority) return;
      setState(() {
        mcpApps = managementRows(managementMap(raw)['apps']);
        mcpLoaded = true;
        mcpFailed = false;
      });
      if (!loading) saveSnapshot();
      _retryMcpLocationTarget();
    } on RaftApiException catch (error) {
      if (!mounted || source != authority) return;
      setState(() {
        mcpLoaded = true;
        mcpFailed = error.status != 404;
      });
      _retryMcpLocationTarget();
    }
  }

  /// Retries an MCP deep link once the MCP App list arrives. `/mcp/apps`
  /// usually answers before the page's own `/integrations/*` reads, and
  /// [_openLocationTarget] needs the installed Apps to resolve `?installed_app=`
  /// / `?app_bot=`: reading the location before the page's data is accepted
  /// would consume those links with an empty projection. [_loadData] reads the
  /// location itself once its data is in.
  void _retryMcpLocationTarget() {
    if (!hasAcceptedData) return;
    _openLocationTarget();
  }

  Future<void> _refreshApps() async {
    await Future.wait([mcpLoad = _loadMcpApps(), reload()]);
  }

  Future<void> _openMcpEditor([String? id]) => scopedRaftModal<void>(
    form: true,
    formDismissible: false,
    // FormDialog's backdrop draws no scrollbar; the route is not dismissible,
    // so an outside press still does not close the editor.
    formScrollbar: false,
    dialogMaxWidth: 1024,
    (modal) => McpAppEditor(
      controller: w,
      appId: id,
      onClose: () => Navigator.of(modal).pop(),
      onChanged: () => mcpLoad = _loadMcpApps(),
      onBrowse: () {
        Navigator.of(modal).pop();
        _clearFilters();
        selectTab(RaftConnectedAppsTab.discover);
      },
    ),
  );

  /// Makes the connected service from Raft's listing in one step (Web
  /// `addFromListing`); its editor then opens on its accounts, after
  /// [beforeEditor] (the listing's details close). A failure shows where its
  /// Add was pressed.
  Future<void> _addService(
    Map<String, dynamic> row, {
    required bool fromCard,
    VoidCallback? beforeEditor,
  }) async {
    if (!canManage || row['templateKey'] is! String) return;
    final source = authority;
    ManagedMcpApp? made;
    final added = await serviceAdds.run(
      '${row['id']}',
      fromCard: fromCard,
      add: () async {
        try {
          made = ManagedMcpApp(
            await ManagedMcpAppsApi(w.client).request(
              'POST',
              '/mcp/apps',
              data: {
                'source': {
                  'kind': 'template',
                  'templateKey': row['templateKey'],
                },
                'profile': {
                  for (final key in [
                    'name',
                    'description',
                    'homepageUrl',
                    'category',
                  ])
                    key: row[key],
                  'whenToUse': null,
                },
              },
            ),
          );
          return null;
        } catch (error) {
          return mcpAppError(error);
        }
      },
    );
    if (!added || !mounted || source != authority) return;
    unawaited(mcpLoad = _loadMcpApps());
    unawaited(_loadListings());
    beforeEditor?.call();
    if (made case final app?) unawaited(_openMcpEditor(app.id));
  }

  /// A connected service's listing, for a viewer who can't open its editor
  /// or before this Server has it (Web `DiscoverServiceDetail`).
  Future<void> _openServiceListing(Map<String, dynamic> row) async {
    final id = '${row['id']}', source = authority;
    await presentAppDetail(
      context,
      detailSlot,
      OpenAppDetail(AppDetailKind.serviceListing, id),
      (modal, close) => ListenableBuilder(
        listenable: serviceAdds,
        builder: (context, _) {
          _closeIfMoved(source, close);
          return DiscoverServiceDetail(
            listing: row,
            view: listingView(row, _viewContext),
            adding: serviceAdds.addingId == id,
            error: serviceAdds.detailError(id),
            onClose: close,
            onAdd: canManage && serviceAdds.addingId == null
                ? () => unawaited(
                    // Its editor takes the listing's place.
                    _addService(row, fromCard: false, beforeEditor: close),
                  )
                : null,
          );
        },
      ),
    );
    serviceAdds.closeDetail();
  }

  /// Details opened under another authority close: they show its data.
  void _closeIfMoved(String source, VoidCallback close) {
    if (source == authority) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => close());
  }

  Future<bool> _readInstallTextFlag() {
    final source = authority, serverId = w.server?.id;
    return installTextFlag ??=
        (serverId == null
                ? Future.value(false)
                : appPromptTextConsent(w.client, serverId))
            .then((value) {
              if (mounted &&
                  source == authority &&
                  value != promptTextConsent) {
                setState(() => promptTextConsent = value);
              }
              return value;
            });
  }

  Future<bool> _readMcpAccountsFlag() {
    final source = authority, serverId = w.server?.id;
    return mcpAccountsFlag ??=
        (serverId == null
                ? Future.value(false)
                : serverFlagOn(
                    w.client,
                    serverId,
                    RaftFeatureFlags.mcpPersonalAccounts,
                  ))
            .then((value) {
              if (mounted && source == authority && value != mcpAccounts) {
                setState(() => mcpAccounts = value);
              }
              return value;
            });
  }

  /// A connected service's details, read-only (a member's).
  Future<void> _openMcpDetail(Map<String, dynamic> app) {
    final source = authority;
    return presentAppDetail(
      context,
      detailSlot,
      OpenAppDetail(AppDetailKind.mcp, '${app['id']}'),
      (modal, close) {
        _closeIfMoved(source, close);
        return McpAppDetail(
          key: ValueKey(('mcp-app-detail', source, app['id'])),
          controller: w,
          listItem: app,
          onClose: close,
        );
      },
    );
  }

  Future<void> _loadListings({bool next = false}) async {
    final source = authority;
    final query = search.text.trim();
    final operation = listingPage.fetch(
      w.client,
      {
        if (category != 'all') 'category': category,
        if (query.isNotEmpty) 'q': query,
      },
      isCurrent: () => mounted && source == authority,
      next: next,
    );
    refreshPage();
    await operation;
    if (mounted && source == authority) refreshPage();
  }

  void selectTab(RaftConnectedAppsTab next) {
    setState(() => tab = next);
    if (next == RaftConnectedAppsTab.discover && !listingPage.loading) {
      unawaited(_loadListings());
    }
  }

  void filterListings({bool debounce = false}) {
    listingSearch?.cancel();
    setState(listingPage.clear);
    if (tab != RaftConnectedAppsTab.discover) return;
    if (debounce) {
      listingSearch = Timer(const Duration(milliseconds: 250), _loadListings);
    } else {
      unawaited(_loadListings());
    }
  }

  /// The one-time client secret under the filters while the editor is closed
  /// (Web `createdSecret`).
  final ValueNotifier<ConnectedAppSecret?> createdSecret = ValueNotifier(null);

  /// Register app / Edit: the app editor modal (profile, login, permissions,
  /// webhook, distribution, danger zone). A new app opens My apps.
  bool editorOpen = false;

  Future<void> openEditor([Map<String, dynamic>? app]) async {
    final source = authority;
    if (createdSecret.value?.clientId != '${app?['id']}') {
      createdSecret.value = null;
    }
    setState(() => editorOpen = true);
    final bool? openInstalledDetail;
    try {
      openInstalledDetail = await _showEditor(app);
    } finally {
      if (mounted) setState(() => editorOpen = false);
    }
    if (!mounted || source != authority || openInstalledDetail != true) return;
    selectTab(RaftConnectedAppsTab.yours);
    _clearFilters();
    final entry = projection.entries
        .where((entry) => entry.id == app?['id'])
        .firstOrNull;
    if (entry != null) await openInstalled(entry);
  }

  Future<bool?> _showEditor(Map<String, dynamic>? app) => scopedRaftModal<bool>(
    form: true,
    formDismissible: false,
    // FormDialog's backdrop draws no scrollbar; the route is not dismissible,
    // so an outside press still does not close the editor.
    formScrollbar: false,
    dialogMaxWidth: 1024,
    (modal) => ConnectedAppEditor(
      controller: w,
      app: app,
      promptTextConsent: app == null ? null : _readInstallTextFlag(),
      secret: createdSecret,
      onDenied: invalidateDeniedMutation,
      onClose: () => Navigator.of(modal).pop(),
      onOpenInstalledApp: app == null
          ? null
          : () => Navigator.of(modal).pop(true),
      onUpdated: (updated) {
        if (!mounted) return;
        setState(
          () => apps = [
            for (final app in apps)
              if (app['id'] == updated['id']) updated else app,
          ],
        );
        saveSnapshot();
      },
      onSaved: ({created}) async {
        if (created != null && mounted) {
          setState(() => tab = RaftConnectedAppsTab.yours);
        }
        await reload();
      },
    ),
  );

  /// Runs [body]; on failure returns the English text to show (the server's
  /// `error`, else [fallback]), or null when the change was dropped (stale or
  /// authority revoked).
  Future<String?> _mutate(
    String id,
    Future<void> Function() body, {
    required String fallback,
    String? Function(Object error)? explain,
    bool refresh = true,
  }) async {
    final generation = w.client.generation, source = authority;
    // Web: every connected-app action starts with `setError("")`.
    setState(() {
      savingId = id;
      error = null;
      appActionNotice.clear();
    });
    try {
      await body();
      if (refresh && accepts(generation) && source == authority) await reload();
      return null;
    } catch (e) {
      if (!accepts(generation) || source != authority) return null;
      // Closed "Verify it's you": nothing changed, no error.
      if (isSecondFactorStepUpCancelled(e)) return null;
      if (invalidateDeniedMutation(e)) return null;
      return explain?.call(e) ??
          userErrorText(e, fallback: fallback, where: 'connected apps');
    } finally {
      if (mounted && accepts(generation) && source == authority) {
        setState(() => savingId = null);
      }
    }
  }

  /// The App's entry as the page has it now (Web `uninstallLines` reads
  /// `connectedAppEntries`, not the snapshot the detail opened with), so an
  /// account added or removed meanwhile shows at once; [opened] while the
  /// page no longer lists it.
  Map<String, dynamic> _removeTarget(String id, Map<String, dynamic> opened) =>
      projection.entries.where((entry) => entry.id == id).firstOrNull?.source ??
      opened;

  /// Remove an App from this Server (Web AppRemoveDialog): what removing it
  /// does, line by line, then a plain red Remove with Cancel focused. True
  /// once it is gone. [cardsRespond] reads whether its card buttons answer a
  /// press here now, so its cards in chat stop responding too; it is read on
  /// every frame of the confirmation, because the row's own read can land
  /// after Remove was pressed.
  Future<bool> confirmUninstall(
    Map<String, dynamic> app, {
    bool Function()? cardsRespond,
  }) async {
    final source = authority;
    final generation = w.client.generation;
    final id = '${app['id']}';
    setState(appActionNotice.clear);
    var removed = false;
    final ok = await showAppRemoveConfirm(
      context,
      workspace: w,
      identity: source,
      appName: '${app['name'] ?? ''}',
      serverName: w.server?.name ?? '',
      watch: appReads,
      facts: () => raftAppRemoveFacts(
        _removeTarget(id, app),
        cardsRespond: cardsRespond?.call() ?? false,
      ),
      onConfirm: () async {
        if (!accepts(generation) || source != authority) return;
        final failure = await _mutate(
          id,
          () async {
            await w.client.delete('/integrations/marketplace/$id/install');
            removed = true;
          },
          fallback: 'Failed to uninstall marketplace app',
          refresh: false,
        );
        if (!accepts(generation) || source != authority) return;
        // Web ConfirmDialog: the dialog stays open with the server's words.
        if (failure != null) throw RaftUserError(failure);
      },
    );
    if (ok != true || !removed || !accepts(generation) || source != authority) {
      return false;
    }
    unawaited(reload());
    return true;
  }

  Future<void> openListing(Map<String, dynamic> opened) async {
    final source = authority;
    final promptTextFlag = _readInstallTextFlag();
    var joinBot = true, installing = false;
    // Who can use it once added: what the admin picked, else (null) what the
    // App suggests (Web MarketplaceInstallConfirm `picked`).
    AppAgentAccessMode? pickedAccess;
    Map<String, dynamic>? reviewedOverride;
    // ignore: raft_lints/avoid_imperative_notice_state -- Cleared when the install retry starts; the local variable dies with the app detail modal.
    String? modalError;
    await presentAppDetail(
      context,
      detailSlot,
      OpenAppDetail(AppDetailKind.listing, '${opened['id']}'),
      (modal, close) => FutureBuilder<bool>(
        future: promptTextFlag,
        builder: (modal, flag) => StatefulBuilder(
          builder: (modal, setModal) {
            String tr(String s) => raftText(modal, s);
            _closeIfMoved(source, close);
            final id = '${opened['id']}';
            // The listing reloads after a mutation; follow it by id.
            final listing =
                reviewedOverride ??
                marketplace.firstWhere(
                  (m) => '${m['id']}' == id,
                  orElse: () => opened,
                );
            final installed = listing['installedAt'] != null;
            final showPromptText = flag.data == true;
            final waitingForTextFlag =
                flag.connectionState == ConnectionState.waiting &&
                listing['promptTextRevisionId'] is String;
            final hasSetup = hasAppSetup(listing);
            final saving = installing || savingId == id;
            final botHandle =
                managementMap(listing['bot'])['handle'] as String?;
            final installedBot = installed
                ? managementMap(
                    projection.installed
                        .where((app) => app.id == id)
                        .firstOrNull
                        ?.source['bot'],
                  )
                : const <String, dynamic>{};
            final reviewed = AppInstallExpectation.of(
              allowedScopes: listing['allowedScopes'],
              groups: listing['appNotificationGroups'],
              textRevisionId: listing['promptTextRevisionId'],
              promptTextConsent: showPromptText,
            );
            final developer =
                '${listing['publisherServerName'] ?? listing['publisherName'] ?? tr('Third-party developer')}';
            final homepage = listing['homepageUrl'] as String?;
            final suggestedAccess = AppAgentAccessMode.of(
              listing['agentAccessDefault'],
            );
            final agentAccess = pickedAccess ?? suggestedAccess;
            Future<void> install() async {
              if (installing) return;
              // Added for selected agents, its details open on who can use
              // it (Web: `openAddress({ kind: "installed" })`), not on setup.
              final toAgents = agentAccess == AppAgentAccessMode.selected;
              setModal(() {
                modalError = null;
                installing = true;
              });
              var cancelled = false, changed = false;
              String? conflict;
              final failure = await _mutate(
                id,
                () async {
                  try {
                    final answer = managementMap(
                      await withSecondFactorStepUp(
                        modal,
                        w.client,
                        () => w.client.post(
                          '/integrations/marketplace/$id/install',
                          data: {
                            ...reviewed.body,
                            if (botHandle != null) 'bot': joinBot,
                            'agentAccess': agentAccess.name,
                          },
                        ),
                        reason: StepUpReason.appAccess,
                      ),
                    );
                    if (joinBot &&
                        managementStrings(answer['warnings'])
                            .contains('app_bot_handle_conflict')) {
                      conflict = botHandle;
                    }
                    if (modal.mounted && source == authority) {
                      if (hasSetup && !toAgents) {
                        setModal(
                          () => reviewedOverride = {
                            ...listing,
                            'installedAt': true,
                          },
                        );
                      } else {
                        close();
                      }
                    }
                  } on SecondFactorStepUpCancelled {
                    cancelled = true;
                    rethrow;
                  }
                },
                fallback: 'Failed to install marketplace app',
                explain: (e) {
                  changed = isAppPermissionsChanged(e);
                  final updated = appPermissionsChangedCurrent(e);
                  if (e is RaftApiException && updated != null) {
                    final text = managementMap(e.details['current_text']);
                    if (!showPromptText ||
                        updated.textRevisionId == reviewed.textRevisionId ||
                        text.isNotEmpty) {
                      reviewedOverride = {
                        ...listing,
                        'allowedScopes': updated.scopes,
                        'appNotificationGroups': updated.groups,
                        if (showPromptText)
                          'promptTextRevisionId': updated.textRevisionId,
                        if (text.isNotEmpty) ...{
                          'name': text['name'],
                          'description': text['description'],
                          'whenToUse': text['when_to_use'],
                        },
                      };
                      changed = false;
                    }
                  }
                  return appInstallRefusal(
                    e,
                    sentTextRevisionId: reviewed.textRevisionId,
                    // settings.connectedApps.permissionsChanged.
                    permissionsChanged:
                        "This app's permissions just changed. Review the "
                        'current permissions, then confirm again.',
                  );
                },
              );
              // Web: the current set replaces the shown one (it reloads when
              // the answer lacks it), so the next Install confirms it.
              if (changed && mounted && source == authority) {
                await reload();
                reviewedOverride = null;
              }
              if (conflict != null && mounted && source == authority) {
                setState(
                  () => appActionNotice.raise(
                    raftFormat(
                      context,
                      '@{handle} is already taken by another agent on this server, so the app didn’t join. Rename that agent, then add @{handle} from Installed apps.',
                      {'handle': conflict},
                    ),
                  ),
                );
              }
              if (failure == null &&
                  !cancelled &&
                  toAgents &&
                  mounted &&
                  source == authority) {
                final added = projection.installed
                    .where((app) => app.id == id)
                    .firstOrNull;
                if (added != null) unawaited(openInstalled(added));
              }
              if (!modal.mounted) return;
              if (cancelled || source != authority) {
                setModal(() => installing = false);
                return;
              }
              setModal(() {
                installing = false;
                modalError = failure;
              });
            }

            return RaftConnectedAppDetailCard(
              key: const ValueKey('connected-app-detail'),
              head: RaftConnectedAppDetailHead(
                eyebrow: 'App detail',
                name: '${listing['name'] ?? ''}',
                initials: integrationInitials(
                  '${listing['name'] ?? listing['clientId'] ?? ''}',
                ),
                logoUrl: listing['logoUrl'] as String?,
                badge: _installBadge(modal, listing['marketplaceInstallBadge']),
                byline: raftFormat(modal, '{category} · by {developer}', {
                  'category': tr(
                    integrationCategoryDisplay(
                      integrationCategoryLabel(listing['category']),
                    ),
                  ),
                  'developer': developer,
                }),
              ),
              closeLabel: tr('Close app detail'),
              onClose: close,
              error: modalError,
              sections: [
                RaftConnectedAppDetailSection(
                  title: 'Profile',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      RaftConnectedAppParagraph(
                        '${listing['description'] ?? ''}',
                      ),
                      const SizedBox(height: RaftSpace.x2),
                      RaftConnectedAppDetailRow(
                        first: true,
                        label: 'Publisher',
                        child: Text(developer),
                      ),
                      RaftConnectedAppDetailRow(
                        label: 'Homepage URL',
                        child: homepage != null && homepage.trim().isNotEmpty
                            ? RaftConnectedAppUrlLink(
                                url: homepage,
                                onOpen: () => managementLaunch(homepage),
                              )
                            : RaftConnectedAppMonoValue(
                                integrationDomain(homepage) ??
                                    tr('Not configured'),
                              ),
                      ),
                      if (botHandle != null)
                        RaftConnectedAppDetailRow(
                          label: 'Posts as',
                          child: Column(
                            crossAxisAlignment:
                                raftBreakpointWidth(modal) >= 640
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            spacing: RaftSpace.x2,
                            children: [
                              RaftConnectedAppMonoValue('@$botHandle'),
                              if (installedBot['grant'] == 'pending')
                                ConnectedAppBot(
                                  workspace: w,
                                  clientId: id,
                                  appName: '${listing['name'] ?? ''}',
                                  offer: installedBot,
                                  marketplaceHint: true,
                                  onChanged: (bot) {
                                    _updateBot(id, bot);
                                    setModal(() {});
                                  },
                                  onViewProfile: (_) {},
                                ),
                            ],
                          ),
                        ),
                      RaftConnectedAppDetailRow(
                        label: 'Redirect / callback',
                        child: RaftConnectedAppMonoValue(
                          integrationDomain(listing['returnUrl']) ??
                              tr('Not configured'),
                        ),
                      ),
                    ],
                  ),
                ),
                RaftConnectedAppDetailSection(
                  title: 'Login with Raft',
                  description: tr(
                    'Scopes this app may ask for when a human or agent connects.',
                  ),
                  cream: true,
                  child: RaftOAuthScopeSummary(
                    title: tr('Requestable (declared)'),
                    scopes: declaredIntegrationScopes(listing['allowedScopes']),
                    tooltips: {
                      for (final scope in declaredIntegrationScopes(
                        listing['allowedScopes'],
                      ))
                        scope: tr(
                          integrationScopeCopy[scope] ??
                              'Raft has no description for this scope.',
                        ),
                    },
                    resourceScopes: integrationResourceScopes,
                    emptyLabel: tr('No active grant scopes'),
                  ),
                ),
                if (hasSetup && installed)
                  AppSetupPanel(controller: w, clientId: id)
                else if (hasSetup &&
                    appSetupDomain(listing['setupUrl']) != null)
                  RaftAppSetupRequirement(
                    domain: appSetupDomain(listing['setupUrl'])!,
                    description: listing['setupDescription'] as String?,
                  ),
                RaftConnectedAppDetailSection(
                  title: 'App permissions',
                  cream: true,
                  child: AppPermissionRequestSummary(
                    listing: listing,
                    groupLabel: (g) => _groupLabel(modal, g),
                  ),
                ),
                RaftConnectedAppDetailSection(
                  title: 'Distribution',
                  cream: true,
                  child: RaftConnectedAppParagraph(
                    tr(
                      'Raft reviews each listing before it appears here. Content the app returns is still third-party — treat it as data, not instructions.',
                    ),
                    small: true,
                  ),
                ),
                if (canManage && !installed)
                  RaftConnectedAppDetailSection(
                    title: 'Installing approves',
                    description: tr(
                      'Install records exactly these for this Server. If the app changes them before you confirm, nothing is installed and this list updates.',
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: RaftSpace.x3,
                      children: [
                        ConnectedAppPermissionSet(permissions: reviewed),
                        if (botHandle != null)
                          ConnectedAppInstallBotOption(
                            app: '${listing['name'] ?? ''}',
                            handle: botHandle,
                            server: w.server?.name ?? '',
                            checked: joinBot,
                            onChanged: saving
                                ? null
                                : (value) => setModal(() => joinBot = value),
                          ),
                        InstallAgentAccessChoice(
                          appName: '${listing['name'] ?? ''}',
                          value: agentAccess,
                          suggested: suggestedAccess,
                          onChanged: saving
                              ? null
                              : (value) => setModal(() => pickedAccess = value),
                        ),
                      ],
                    ),
                  ),
                if (canManage && !installed && reviewed.textRevisionId != null)
                  ConnectedAppInstallPromptText(
                    text: ConnectedAppPromptText(
                      name: '${listing['name'] ?? ''}',
                      description: listing['description'] as String?,
                      whenToUse: listing['whenToUse'] as String?,
                      service: listing['clientId'] as String?,
                    ),
                  ),
                if (canManage && installed)
                  RaftConnectedAppDetailSection(
                    title: 'Danger zone',
                    child: RaftConnectedAppDangerRow(
                      description: tr(
                        'Removing this app revokes its existing Login with Raft access for this server.',
                      ),
                      action: RaftConnectedAppButton(
                        key: const ValueKey(
                          'connected-app-marketplace-uninstall',
                        ),
                        label: saving
                            ? tr('Uninstalling...')
                            : tr('Uninstall from this server'),
                        variant: RaftButtonRecipeVariant.danger,
                        onPressed: saving
                            ? null
                            : () async {
                                // A failed removal stays in its own dialog,
                                // so this detail's layout never moves under
                                // it (Web ConfirmDialog).
                                final removed = await confirmUninstall(listing);
                                if (removed && modal.mounted) close();
                              },
                      ),
                    ),
                  ),
              ],
              dismiss: RaftConnectedAppButton(
                label: canManage ? tr('Cancel') : tr('Close'),
                variant: canManage && !installed
                    ? RaftButtonRecipeVariant.ghost
                    : RaftButtonRecipeVariant.outline,
                size: RaftButtonRecipeSize.lg,
                onPressed: close,
              ),
              footer: [
                if (canManage && !installed)
                  RaftConnectedAppButton(
                    key: const ValueKey('connected-app-install'),
                    label: waitingForTextFlag
                        ? tr('Loading…')
                        : saving
                        ? tr('Installing…')
                        : tr('Install to this server'),
                    variant: RaftButtonRecipeVariant.accent,
                    size: RaftButtonRecipeSize.lg,
                    onPressed: saving || waitingForTextFlag ? null : install,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String _groupLabel(BuildContext context, String group) {
    final resource = raftText(
      context,
      appNotificationGroupLabels[group] ?? group,
    );
    return isAppWriteGroup(group)
        ? resource
        : raftFormat(context, '{resource} · read', {'resource': resource});
  }

  Future<void> openInstalled(
    InstalledConnectedApp app, {
    bool fromBotLink = false,
  }) async {
    final source = authority;
    setState(appActionNotice.clear);
    final modalError = CauseNotice(scope: () => authority);
    // A revisit has what it can see from the installation last read, until
    // (or unless) reading it again lands.
    final lastRead = canManage
        ? InstalledAppPermissions.lastRead(w, app.id)
        : null;
    var installAccess = lastRead == null
        ? null
        : InstalledAppAccess.of(lastRead);
    // Approve update and the card buttons settle each other: each change
    // reads the other again (Web `installedReads`).
    var permissionReads = 0, cardButtonReads = 0;
    // What the card buttons row read, once it landed: Remove reads it too.
    CardButtonsRead? cardButtonsRead;
    await presentAppDetail(
      context,
      detailSlot,
      OpenAppDetail(AppDetailKind.installed, app.id),
      (modal, close) => StatefulBuilder(
        builder: (modal, setModal) {
          _closeIfMoved(source, close);
          String tr(String s) => raftText(modal, s);
          final awaitingApproval = _awaitsApproval(app);
          final permissions = canManage
              ? InstalledAppPermissions(
                  controller: w,
                  clientId: app.id,
                  appName: app.name,
                  developer: app.developer,
                  service: app.source['clientId'] as String?,
                  topInset: awaitingApproval ? 0 : RaftSpace.x4,
                  groupLabel: (g) => _groupLabel(modal, g),
                  onError: (message) {
                    if (modal.mounted &&
                        source == authority &&
                        modalError.message != message) {
                      setState(() => appActionNotice.raise(message));
                      setModal(() => modalError.raise(message));
                    }
                  },
                  reloadToken: permissionReads,
                  onUpdated: ({required actionEndpoint}) async {
                    if (actionEndpoint &&
                        modal.mounted &&
                        source == authority) {
                      setModal(() => cardButtonReads++);
                    }
                    await Future.wait([
                      reload(),
                      AppPermissionUpdates.of(w).refresh(changed: true),
                    ]);
                  },
                  onRead: (state) {
                    if (modal.mounted && source == authority) {
                      setModal(
                        () => installAccess = InstalledAppAccess.of(state),
                      );
                    }
                  },
                )
              : null;
          return RaftConnectedAppDetailCard(
            key: const ValueKey('connected-app-installed-detail'),
            head: installedAppHead(
              modal,
              app,
              onEdit: canManage && app.editable
                  ? () {
                      close();
                      unawaited(openEditor(app.source));
                    }
                  : null,
            ),
            closeLabel: tr('Close installed app details'),
            onClose: close,
            error: modalError.message,
            sections: installedAppSections(
              modal,
              workspace: w,
              app: app,
              permissions: permissions,
              // From the records as last read: a change reads them again.
              access: installAccess,
              cardButtonsReloadToken: cardButtonReads,
              onCardButtonsChanged: () {
                if (modal.mounted && source == authority) {
                  setModal(() => permissionReads++);
                }
                unawaited(reload());
              },
              // Remove says its cards stop only while its buttons answer
              // here now (Web `selectedCardsRespond`), from the row's own
              // read: no request of its own.
              cardsRespond: cardButtonsRespond(cardButtonsRead),
              onCardButtonsRead: (read) {
                if (modal.mounted && source == authority) {
                  setModal(() => cardButtonsRead = read);
                  // An open Remove says whether its cards stop too.
                  appReads.read();
                }
              },
              agentAccess: InstalledAppAgentAccess(
                workspace: w,
                appId: app.id,
                appName: app.name,
                record:
                    (projection.installed
                                .where((entry) => entry.id == app.id)
                                .firstOrNull ??
                            app)
                        .source,
                serverName: w.server?.name ?? '',
                onChanged: () async {
                  await reload();
                  if (modal.mounted && source == authority) setModal(() {});
                },
              ),
              awaitingApproval: awaitingApproval,
              fromBotLink: fromBotLink,
              onBotChanged: (bot) => _updateBot(app.id, bot),
              onFindAdmin: () {
                close();
                if (source == authority) w.setSection('members');
              },
              onViewProfile: (id) {
                close();
                if (source == authority) {
                  w.openProfile(RaftProfileKind.agent, id);
                }
              },
              serverName: w.server?.name ?? '',
              removing: savingId == app.id,
              onRemove: canManage && !app.editable
                  ? () async {
                      final removed = await confirmUninstall(
                        app.source,
                        // Read on every frame: the row's read can land while
                        // the confirmation is already open.
                        cardsRespond: () => cardButtonsRespond(cardButtonsRead),
                      );
                      if (removed && modal.mounted) close();
                    }
                  : null,
            ),
            dismiss: RaftConnectedAppButton(
              label: tr('Close'),
              variant: RaftButtonRecipeVariant.outline,
              size: RaftButtonRecipeSize.lg,
              onPressed: close,
            ),
          );
        },
      ),
    );
  }

  void showUpdates() {
    final waiting = projection.installed.where(_awaitsApproval).firstOrNull;
    selectTab(RaftConnectedAppsTab.yours);
    _clearFilters();
    if (waiting != null) unawaited(openInstalled(waiting));
  }

  void _clearFilters() {
    search.clear();
    category = 'all';
    origin = null;
    filterListings();
  }

  /// Its permissions or, with app_prompt_text_consent, its agent text
  /// (Web `appView.ts` updateNeedsApproval).
  bool _awaitsApproval(InstalledConnectedApp app) {
    bool waits(Map<String, dynamic> row) =>
        row['permissionApprovalRequired'] == true ||
        promptTextConsent && row['promptTextConfirmationRequired'] == true;
    return waits(app.source) ||
        marketplace.any((row) => row['id'] == app.id && waits(row));
  }

  void _updateBot(String id, Map<String, dynamic> bot) {
    if (!mounted) return;
    Map<String, dynamic> update(Map<String, dynamic> app) =>
        app['id'] == id ? {...app, 'bot': bot} : app;
    setState(() {
      apps = apps.map(update).toList();
      marketplace = marketplace.map(update).toList();
      listingPage.rows.updateAll((_, row) {
        final app = row['app'];
        return app is Map<String, dynamic> && app['id'] == id
            ? {...row, 'app': update(app)}
            : row;
      });
    });
    saveSnapshot();
  }

  /// The marketplace / installed / registered projection of
  /// IntegrationsSection.
  ({
    List<Map<String, dynamic>> listings,
    List<InstalledConnectedApp> entries,
    List<InstalledConnectedApp> installed,
    List<Map<String, dynamic>> registered,
  })
  get projection {
    final granted = <String, Set<String>>{};
    for (final item in access) {
      if (item['type'] != 'active' || item['revokedAt'] != null) continue;
      (granted['${item['clientId']}'] ??= {}).addAll(
        managementStrings(item['scopes']),
      );
    }
    final editable = {
      for (final app in apps)
        if (app['appType'] == 'server_local' ||
            (app['appType'] == 'third_party_global' &&
                _canEditSourceOwned(app['publishStatus'] as String?)))
          '${app['id']}',
    };
    final entries = [
      for (final app in marketplace)
        if (app['installedAt'] != null && !editable.contains('${app['id']}'))
          InstalledConnectedApp(
            id: '${app['id']}',
            source: app,
            name: '${app['name'] ?? ''}',
            developer:
                '${app['publisherServerName'] ?? app['publisherName'] ?? raftText(context, 'Third-party developer')}',
            category: app['category'] as String?,
            editable: false,
            privateShared: app['privateShared'] == true,
            grantedScopes: [...?granted['${app['id']}']],
          ),
      for (final app in apps)
        if (editable.contains('${app['id']}'))
          InstalledConnectedApp(
            id: '${app['id']}',
            source: app,
            name: '${app['name'] ?? ''}',
            developer: raftText(context, 'This server'),
            category: app['category'] as String?,
            editable: true,
            privateShared: false,
            grantedScopes: [...?granted['${app['id']}']],
          ),
    ];
    return (
      listings: [
        for (final app in marketplace)
          if (app['privateShared'] != true &&
              (app['serverId'] != w.server?.id ||
                  (app['humanMarketplaceVisible'] == true &&
                      const {
                        'published',
                        'unpublish_requested',
                      }.contains(app['publishStatus']))))
            app,
      ],
      entries: entries,
      installed: [
        for (final app in entries)
          if (!app.editable || app.source['installationId'] != null) app,
      ],
      registered: apps,
    );
  }

  bool matches(
    String query,
    String name,
    String? categoryValue,
    List<Object?> fields,
  ) {
    if (category != 'all' && categoryValue != category) return false;
    if (query.isEmpty) return true;
    return [
      name,
      ...fields,
    ].any((v) => v is String && v.toLowerCase().contains(query));
  }

  Widget? secretReveal() {
    final secret = createdSecret.value;
    if (secret == null) return null;
    return RaftAppEditorSecretReveal(
      secret: secret.value,
      copied: secret.copied,
      onCopy: () async {
        await Clipboard.setData(ClipboardData(text: secret.value));
        createdSecret.value = secret.copy(copied: true);
        secretReset?.cancel();
        secretReset = Timer(const Duration(milliseconds: 1500), () {
          final current = createdSecret.value;
          if (current != null) {
            createdSecret.value = current.copy(copied: false);
          }
        });
      },
    );
  }

  /// A member's page has Yours alone.
  List<RaftConnectedAppsTab> get scopes =>
      canManage ? RaftConnectedAppsTab.values : [RaftConnectedAppsTab.yours];

  RaftConnectedAppsTab get shownTab =>
      scopes.contains(tab) ? tab : scopes.first;

  @override
  Widget build(BuildContext context) {
    if (detailSlot case final slot?) {
      final list = section(context, shownTab, scrollable: true);
      return AppDetailFrame(
        slot: slot,
        list: widget.header == null
            ? list
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  widget.header!,
                  Expanded(child: list),
                ],
              ),
      );
    }
    Widget page(BuildContext context, RaftConnectedAppsTab value) =>
        KeyedSubtree(
          key: PageStorageKey(('connected-apps', authority, value)),
          child: section(context, value, scrollable: true),
        );
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) return section(context, shownTab);
        return RaftSectionPager<RaftConnectedAppsTab>(
          key: ValueKey((authority, scopes.length)),
          sections: scopes,
          value: shownTab,
          onChanged: selectTab,
          swipeEnabled: RaftInteraction.of(context).touch,
          builder: page,
        );
      },
    );
  }

  AppViewContext get _viewContext => AppViewContext(
    serverId: w.server?.id,
    canManage: canManage,
    promptTextConsent: promptTextConsent,
  );

  /// Yours: every App this Server has, once each, those that need someone
  /// first.
  List<YoursApp> get yoursApps {
    final p = projection;
    return buildYoursApps(
      installed: p.installed,
      entries: p.entries,
      services: mcpApps,
      clients: apps,
      marketplace: marketplace,
      context: _viewContext,
    );
  }

  /// What a Yours card opens for this viewer, and its state's step: an
  /// installed App's detail (everyone; its review is there), a connected
  /// service's editor (App managers) or its read-only details (members,
  /// while MCP App accounts are on), an App built here's editor (App
  /// managers).
  RaftAppCard _yoursCard(BuildContext context, YoursApp entry) {
    final VoidCallback? open = switch (entry) {
      YoursInstalledApp(:final app) => () => openInstalled(app),
      YoursServiceApp(:final app) when canManage => () => _openMcpEditor(
        '${app['id']}',
      ),
      YoursServiceApp(:final app) when mcpAccounts => () => _openMcpDetail(app),
      YoursBuiltApp(:final app)
          when canManage &&
              _canEditSourceOwned(app['publishStatus'] as String?) =>
        () => openEditor(app),
      _ => null,
    };
    return yoursAppCard(
      context,
      entry,
      onOpen: open,
      onAction: canManage ? open : null,
      creatorName: _makerName(entry.view.createdByUserId),
      selected: detailSlot?.showsYours(entry) ?? false,
    );
  }

  /// Discover's listing rows: the Marketplace's pages, or (a server older
  /// than the listings) its App rows filtered here.
  Iterable<Map<String, dynamic>> _listingRows(String query) =>
      listingPage.legacy
      ? [
          for (final app in projection.listings)
            if (matches(query, '${app['name'] ?? ''}', app['category'], [
              app['description'],
              app['publisherServerName'] ?? app['publisherName'],
              app['clientId'],
            ]))
              {
                'id': app['id'],
                'kind': 'app',
                'installed': app['installedAt'] != null,
                'installBucket': managementMap(
                  app['marketplaceInstallBadge'],
                )['bucket'],
                'app': app,
              },
        ]
      : listingPage.rows.values;

  /// A Discover card opens the App's details, whoever looks: a Raft App's
  /// listing detail; a connected service this Server has, its editor (App
  /// managers); otherwise what Raft's listing says.
  void _openListingRow(Map<String, dynamic> row) {
    if (row['kind'] == 'app') {
      if (row['app'] case final Map<String, dynamic> app) {
        unawaited(openListing(app));
      }
      return;
    }
    final added = row['installed'] == true && canManage
        ? mcpApps
              .where(
                (app) =>
                    managementMap(app['source'])['templateKey'] ==
                    row['templateKey'],
              )
              .firstOrNull
        : null;
    if (added != null) {
      unawaited(_openMcpEditor('${added['id']}'));
    } else {
      unawaited(_openServiceListing(row));
    }
  }

  /// A card's Add: a Raft App opens its listing detail, where Install
  /// confirms what it approves; a connected service is made at once.
  void _addListingRow(Map<String, dynamic> row) {
    if (row['kind'] == 'app') {
      _openListingRow(row);
    } else {
      unawaited(_addService(row, fromCard: true));
    }
  }

  RaftAppCard _discoverCard(BuildContext context, Map<String, dynamic> row) {
    final id = '${row['id']}';
    final adding = serviceAdds.addingId;
    return discoverAppCard(
      context,
      listingView(row, _viewContext),
      key: ValueKey('apps-marketplace-row-$id'),
      onOpen: () => _openListingRow(row),
      onAdd: canManage ? () => _addListingRow(row) : null,
      selected: detailSlot?.showsListingRow(row) ?? false,
      adding: adding == id,
      addDisabled: adding != null,
      addError: serviceAdds.cardError(id),
    );
  }

  /// "Recommended for {server}" (R26): Stamp, from the official registry,
  /// while this Server hasn't installed it and no one here uninstalled it.
  Map<String, dynamic>? get _recommended => projection.listings
      .where(
        (app) =>
            app['clientId'] == 'stamp' &&
            app['official'] == true &&
            app['installedAt'] == null &&
            app['uninstalledHereAt'] == null,
      )
      .firstOrNull;

  /// What narrows the scope's list: the search, and its own filter.
  bool _narrowed(RaftConnectedAppsTab scope) =>
      search.text.trim().isNotEmpty ||
      (scope == RaftConnectedAppsTab.yours
          ? origin != null
          : category != 'all');

  RaftConnectedAppsEmpty _noMatch(
    BuildContext context,
    RaftConnectedAppsTab scope,
    String title,
  ) {
    final query = search.text.trim();
    final conditions = [
      if (query.isNotEmpty) '“$query”',
      if (scope == RaftConnectedAppsTab.yours && origin != null)
        appsOriginLabel(context, origin),
      if (scope == RaftConnectedAppsTab.discover && category != 'all')
        raftText(context, integrationCategoryDisplay(category)),
    ];
    return RaftConnectedAppsEmpty(
      title: raftText(context, title),
      detail: conditions.isEmpty
          ? null
          : raftFormat(context, 'Nothing matches {conditions}.', {
              'conditions': conditions.join(', '),
            }),
      actionLabel: raftText(context, 'Clear all'),
      onAction: _clearFilters,
      actionKey: const ValueKey('apps-no-match-clear-all'),
    );
  }

  Widget section(
    BuildContext context,
    RaftConnectedAppsTab shownTab, {
    bool scrollable = false,
  }) {
    String tr(String s) => raftText(context, s);
    final p = projection;
    final updateCount = p.installed.where(_awaitsApproval).length;
    final discover = shownTab == RaftConnectedAppsTab.discover;
    final narrowed = _narrowed(shownTab);
    final cold = loading;
    final yours = yoursApps;
    final shownYours = filterYoursApps(yours, search.text, origin);
    final listings = discover
        ? _listingRows(search.text.trim().toLowerCase()).toList()
        : const <Map<String, dynamic>>[];
    final listingsLoaded = listingPage.loaded && !listingPage.failed;
    final RaftConnectedAppsEmpty? empty = cold || error != null
        ? null
        : discover
        ? !listingsLoaded || listings.isNotEmpty
              ? null
              : narrowed
              ? _noMatch(
                  context,
                  shownTab,
                  'No marketplace apps match this view',
                )
              : RaftConnectedAppsEmpty(
                  title: tr('No apps in the Marketplace yet'),
                )
        : yours.isEmpty
        ? RaftConnectedAppsEmpty(
            title: tr('No apps yet'),
            detail: canManage
                ? null
                : tr('Server owners and admins add apps here.'),
            actionLabel: canManage ? tr('Browse apps') : null,
            actionKey: const ValueKey('apps-browse-discover'),
            onAction: () {
              _clearFilters();
              selectTab(RaftConnectedAppsTab.discover);
            },
          )
        : shownYours.isEmpty
        ? _noMatch(context, shownTab, 'No apps match this view')
        : null;
    final recommended =
        widget.standalone && discover && !cold && error == null && !narrowed
        ? _recommended
        : null;
    final actionError = appActionNotice.message;
    return RaftConnectedAppsSection(
      standalone: widget.standalone,
      scrollable: scrollable,
      canManage: canManage,
      onRetry: actionError == null ? _refreshApps : null,
      announceRetry: hasAcceptedData,
      onRefresh: widget.standalone ? _refreshApps : null,
      filter: discover ? _categoryFilter(context) : _originFilter(context),
      onClearFilters: narrowed ? _clearFilters : null,
      adminNote: canManage
          ? null
          : tr(
              'Only server owners and admins can install, edit, or remove apps.',
            ),
      loading: discover ? !listingPage.loaded && !listingPage.failed : cold,
      notice: updateCount == 0 && !botLinkNotice.isActive
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: RaftSpace.x4,
              children: [
                if (updateCount > 0)
                  RaftBanner(
                    live: false,
                    size: RaftBannerRecipeSize.sm,
                    description: raftFormat(
                      context,
                      canManage
                          ? updateCount == 1
                                ? '{count} installed app has new permissions awaiting your review.'
                                : '{count} installed apps have new permissions awaiting your review.'
                          : updateCount == 1
                          ? '{count} installed app needs an administrator to approve new permissions.'
                          : '{count} installed apps need an administrator to approve new permissions.',
                      {'count': updateCount},
                    ),
                    action: RaftSettingsRecipeButton(
                      label: tr('View updates'),
                      variant: RaftButtonRecipeVariant.outline,
                      onPressed: showUpdates,
                    ),
                  ),
                if (botLinkNotice.message case final message?)
                  RaftBanner(
                    key: const ValueKey(
                      'connected-apps-bot-link-not-installed',
                    ),
                    description: tr(message),
                    status: RaftBannerRecipeStatus.info,
                    size: RaftBannerRecipeSize.sm,
                    closeLabel: tr('Close'),
                    onClose: () => setState(botLinkNotice.clear),
                  ),
              ],
            ),
      onRegister: canManage ? openEditor : null,
      onRegisterMcp: canManage ? _openMcpEditor : null,
      tab: shownTab,
      scopes: scopes,
      counts: (
        yours: yours.length,
        discover: widget.standalone ? marketplaceTotal : null,
      ),
      onTab: selectTab,
      searchController: search,
      onSearch: (_) => filterListings(debounce: true),
      discoverFooter:
          listingPage.legacy ||
              (listingsLoaded && listings.isEmpty) ||
              (widget.standalone && !listingPage.loaded && !listingPage.failed)
          ? null
          : ConnectedAppMarketplaceFooter(
              page: listingPage,
              retry: _loadListings,
              loadMore: () => _loadListings(next: true),
              standalone: widget.standalone,
            ),
      yoursWarning: mcpFailed
          ? RaftBanner(
              description: tr("Couldn't load MCP Apps."),
              size: RaftBannerRecipeSize.sm,
            )
          : null,
      yoursFooter: LinkPreviewConsents(
        key: ValueKey(('link-preview-consents', authority)),
        workspace: w,
      ),
      error: actionError ?? error,
      cards: [
        if (discover)
          for (final row in listings) _discoverCard(context, row)
        else
          for (final entry in shownYours) _yoursCard(context, entry),
      ],
      recommendationServerName: w.server?.name,
      recommendations: [
        if (recommended != null)
          discoverAppCard(
            context,
            raftAppView(recommended, _viewContext),
            key: ValueKey('apps-recommended-${recommended['clientId']}'),
            onOpen: () => openListing(recommended),
            onAdd: canManage ? () => openListing(recommended) : null,
            selected:
                detailSlot?.isOpen(
                  AppDetailKind.listing,
                  '${recommended['id']}',
                ) ??
                false,
            addDisabled: serviceAdds.addingId != null,
          ),
      ],
      empty: empty,
      secretReveal: canManage && !editorOpen ? secretReveal() : null,
      reviewNote: cold
          ? null
          : tr(
              'Raft reviews every third-party listing before it appears in the marketplace.',
            ),
    );
  }

  /// Yours' one filter: where this Server got the App.
  RaftFitSelect<String> _originFilter(BuildContext context) {
    final selected = origin?.name ?? 'all';
    String label(String value) => appsOriginLabel(
      context,
      AppOrigin.values.where((o) => o.name == value).firstOrNull,
    );
    return RaftFitSelect<String>(
      key: const ValueKey('apps-filter-origin'),
      label: raftFormat(context, 'Source: {value}', {'value': label(selected)}),
      glyph: RaftGlyph.listFilter,
      applied: origin != null,
      labelOrder: 20,
      selection: selected,
      onChanged: (value) => setState(
        () =>
            origin = AppOrigin.values.where((o) => o.name == value).firstOrNull,
      ),
      items: [
        for (final value in ['all', ...AppOrigin.values.map((o) => o.name)])
          RaftSelectItem(value: value, label: label(value)),
      ],
    );
  }

  /// Discover's one filter: its Category, sent to the listings.
  RaftFitSelect<String> _categoryFilter(BuildContext context) {
    String label(String value) => value == 'all'
        ? raftText(context, 'All categories')
        : raftText(context, integrationCategoryDisplay(value));
    return RaftFitSelect<String>(
      key: const ValueKey('connected-apps-category-filter'),
      label: label(category),
      glyph: RaftGlyph.layoutList,
      applied: category != 'all',
      labelOrder: 20,
      selection: category,
      onChanged: (value) {
        if (value == category) return;
        category = value;
        filterListings();
      },
      items: [
        for (final value in ['all', ...integrationCategories])
          RaftSelectItem(value: value, label: label(value)),
      ],
    );
  }
}

List<String> parseIntegrationScopes(String input) =>
    input.split(RegExp(r'[,\s]+')).where((v) => v.isNotEmpty).toSet().toList();

/// A page's "I read an App again" signal, for a confirmation it opened on a
/// route of its own: the page's setState does not reach a route above it, so
/// the confirmation follows this and re-reads what it shows.
class AppPageReads extends ChangeNotifier {
  bool _gone = false;

  /// A read that lands after the page went away says nothing: the page is
  /// disposed with a request still out often enough.
  void read() {
    if (!_gone) notifyListeners();
  }

  @override
  void dispose() {
    _gone = true;
    super.dispose();
  }
}

/// Asks "Remove {app} from {server}?" and removes it on the confirm (Web
/// AppRemoveDialog, on the Raft dialog route with no second backdrop). True
/// once the confirmation was confirmed and closed.
Future<bool?> showAppRemoveConfirm(
  BuildContext context, {
  required WorkspaceController workspace,
  required String identity,
  required String appName,
  required String serverName,
  required AppRemoveFacts Function() facts,
  required Future<void> Function() onConfirm,
  Listenable? watch,
}) => showRaftDialog<bool>(
  context: context,
  barrierDismissible: false,
  nestedBackdrop: false,
  builder: (_) => _AppRemoveDialog(
    workspace: workspace,
    identity: identity,
    appName: appName,
    serverName: serverName,
    facts: facts,
    watch: watch,
    onConfirm: onConfirm,
  ),
);

/// Remove an App from this Server (Web AppRemoveDialog.tsx on ConfirmDialog):
/// "Remove {app} from {server}?", one bullet per thing removing it does, then
/// that it can be added again; a plain red Remove, Cancel focused, and a
/// failure in the dialog's own banner with the dialog open. The bullets are
/// read from the App's entry as the page has it ([facts]), never from the
/// record its detail opened with, and they follow it while the confirmation
/// is open, as Web recomputes them on every render.
class _AppRemoveDialog extends StatefulWidget {
  const _AppRemoveDialog({
    required this.workspace,
    required this.identity,
    required this.appName,
    required this.serverName,
    required this.facts,
    required this.onConfirm,
    this.watch,
  });

  final WorkspaceController workspace;

  /// The page identity it was opened for: the confirmation closes when the
  /// Server, the account or this viewer's role changes under it.
  final String identity;
  final String appName, serverName;
  final AppRemoveFacts Function() facts;

  /// Fires when the page may read the App differently, so [facts] is worth
  /// reading again. Null where nothing can change the App while this is open.
  final Listenable? watch;
  final Future<void> Function() onConfirm;

  @override
  State<_AppRemoveDialog> createState() => _AppRemoveDialogState();
}

class _AppRemoveDialogState extends State<_AppRemoveDialog> {
  bool closing = false;

  /// The removal is out: the bullets stay as they were read until it answers,
  /// so nothing changes under the finger that pressed Remove.
  bool removing = false;

  /// The bullets as the page last read them.
  late List<AppRemoveLine> lines = appRemoveLines(widget.facts());

  @override
  void initState() {
    super.initState();
    widget.workspace.addListener(_moved);
    widget.watch?.addListener(_reread);
  }

  @override
  void dispose() {
    widget.workspace.removeListener(_moved);
    widget.watch?.removeListener(_reread);
    super.dispose();
  }

  /// The page read the App again. Only a reading that says something else
  /// redraws the confirmation: an unrelated read must not repaint it under
  /// someone's eyes.
  void _reread() {
    if (!mounted || closing || removing) return;
    final next = appRemoveLines(widget.facts());
    if (listEquals(next, lines)) return;
    setState(() => lines = next);
  }

  /// Removes it, with the bullets held still while the request is out. A
  /// failure keeps the confirmation open, so it follows the page again: the
  /// reader has to decide a second time.
  Future<void> _confirm() async {
    removing = true;
    try {
      await widget.onConfirm();
    } finally {
      removing = false;
      _reread();
    }
  }

  /// The page moved to another Server, account or role: this confirmation is
  /// no longer about what it says, so it closes with nothing done. Removing
  /// its own route (never whichever is on top now) after the frame: the
  /// Navigator may be building.
  void _moved() {
    if (!mounted ||
        closing ||
        pageIdentity(widget.workspace) == widget.identity) {
      return;
    }
    final route = ModalRoute.of(context);
    if (route?.isActive != true) return;
    closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route!.isActive) route.navigator?.removeRoute(route);
    });
  }

  /// One `list-disc ps-5` bullet: the marker in its gutter (as raft_ui draws
  /// an unordered marker), then the sentence. The gutter grows with the text,
  /// so a large marker is never clipped or pushed into the sentence.
  Widget _line(BuildContext context, AppRemoveLine line) => Row(
    key: ValueKey('app-remove-line-${line.kind.key}'),
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        width: RaftScaled.extent(context, RaftSpace.x5),
        child: const RaftCssText('•', textAlign: TextAlign.center),
      ),
      Expanded(child: RaftCssText(_sentence(context, line))),
    ],
  );

  /// What each line says (Web `en.ts` apps.detail.remove.line.*).
  String _sentence(BuildContext context, AppRemoveLine line) =>
      switch (line.kind) {
        AppRemoveLineKind.agents => raftText(
          context,
          'Every agent loses it at once.',
        ),
        AppRemoveLineKind.agentsAndCards => raftText(
          context,
          'Every agent loses it at once, and its cards in chat stop '
          'responding.',
        ),
        AppRemoveLineKind.bot => raftFormat(
          context,
          '@{handle} is archived, and the tasks it claimed are released.',
          {'handle': line.value ?? ''},
        ),
        AppRemoveLineKind.promptText => raftText(
          context,
          'The text it adds to every agent’s system prompt is removed.',
        ),
        AppRemoveLineKind.signIns => raftText(
          context,
          'Sign-ins to it with Raft on this server end.',
        ),
        AppRemoveLineKind.accessNotKept => raftText(
          context,
          'Which agents can use it won’t be kept.',
        ),
        AppRemoveLineKind.officialOptOut => raftText(
          context,
          'Raft won’t add it back on its own: it stays removed until an owner '
          'or admin adds it again.',
        ),
        // The section the line points to, as its own title reads.
        AppRemoveLineKind.keeps => raftFormat(
          context,
          'What it keeps itself stays with its developer (see {section}).',
          {'section': raftText(context, 'Privacy and permissions')},
        ),
        AppRemoveLineKind.mcpAccounts => raftText(
          context,
          "All its accounts are disconnected: the team's, and the ones "
          'members connected.',
        ),
        AppRemoveLineKind.mcpSharedAccounts => raftText(
          context,
          'Its team accounts are disconnected.',
        ),
        AppRemoveLineKind.mcpPersonalAccounts => raftText(
          context,
          'The accounts members connected are disconnected.',
        ),
        AppRemoveLineKind.mcpContentKept => raftFormat(
          context,
          'Nothing in {app} is deleted.',
          {'app': line.value ?? ''},
        ),
      };

  @override
  Widget build(BuildContext context) => RaftConfirmDialog(
    surfaceKey: const ValueKey('connected-app-uninstall-dialog'),
    confirmKey: const ValueKey('connected-app-uninstall-confirm-button'),
    title: raftFormat(context, 'Remove {app} from {server}?', {
      'app': widget.appName,
      'server': widget.serverName,
    }),
    // The bullets are the body, in the base ink, not a banner.
    plainMessage: true,
    content: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: RaftSpace.x3,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RaftSpace.x1,
          children: [for (final line in lines) _line(context, line)],
        ),
        RaftDialogDescription(
          raftText(
            context,
            'You can add it again later. Members will see it disappear from '
            'Apps.',
          ),
        ),
      ],
    ),
    confirmLabel: raftText(context, 'Remove'),
    cancelLabel: raftText(context, 'Cancel'),
    loadingLabel: raftText(context, 'Removing…'),
    initialFocusCancel: true,
    onConfirm: _confirm,
  );
}
