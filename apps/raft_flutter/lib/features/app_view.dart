// Web 1.45 features/apps/appView.ts: one App as the Apps page shows it, what
// a card and a detail render from, whichever endpoint the App came from.
// Pure mapping: no widgets, no workspace, no catalog text (the UI turns these
// parts into words). Another Server's text is not run through Web's
// `renderThirdPartyInertText`: that escapes agent markup, and Flutter draws
// every name and description as plain text.
import 'package:flutter/foundation.dart';

/// For behaviour only (which detail, which actions), never a label.
enum AppKind { raftApp, connectedService }

/// Where this Server got the App: the Yours filter.
enum AppOrigin { internal, shared, marketplace, url }

/// What a card says needs someone, strongest first in [appCardStatePrecedence].
/// `updateNeedsApproval`: an update waits for an owner or admin.
/// `signInExpired` / `cannotConnect`: the shared account of a connected
/// service (`status.defaultConnectionStatus`). All three are App managers'.
enum AppCardState { normal, updateNeedsApproval, signInExpired, cannotConnect }

/// How widely an App is used: the server's bucket, never a number.
enum AppReach {
  tenPlus('10_plus'),
  hundredPlus('100_plus'),
  thousandPlus('1k_plus');

  const AppReach(this.wire);
  final String wire;

  static AppReach? parse(Object? bucket) =>
      values.where((reach) => reach.wire == bucket).firstOrNull;
}

/// Which state a card shows when more than one applies, strongest first.
const appCardStatePrecedence = [
  AppCardState.cannotConnect,
  AppCardState.signInExpired,
  AppCardState.updateNeedsApproval,
  AppCardState.normal,
];

AppCardState strongestAppCardState(Iterable<AppCardState> states) =>
    appCardStatePrecedence.firstWhere(
      states.contains,
      orElse: () => AppCardState.normal,
    );

@immutable
class AppView {
  const AppView({
    required this.id,
    required this.kind,
    required this.appId,
    required this.name,
    required this.description,
    required this.logoUrl,
    required this.logoSeed,
    required this.official,
    required this.origin,
    required this.publisherName,
    required this.listedByRaft,
    required this.endpointHost,
    required this.createdByUserId,
    required this.reach,
    required this.added,
    required this.state,
  });

  /// The row's key: the record id, the connected service's id, or the
  /// Discover listing's id.
  final String id;
  final AppKind kind;

  /// The App's own id on this Server; null for a service listing this Server
  /// would create by adding it.
  final String? appId;
  final String name;
  final String? description, logoUrl;
  final String logoSeed;

  /// Raft's own App (a Raft App's `official`); a connected service never is.
  final bool official;
  final AppOrigin origin;

  /// "By {publisher}"; null when unknown, and for an App built here.
  final String? publisherName;

  /// A connected service made from one of Raft's listings.
  final bool listedByRaft;

  /// The host of an App added by its MCP URL; null for every other App.
  final String? endpointHost;

  /// Who made an internal App, for the UI to resolve.
  final String? createdByUserId;
  final AppReach? reach;

  /// This Server has it: always true in Yours; Discover's "Added".
  final bool added;
  final AppCardState state;

  /// Sorted first in Yours.
  bool get needsAttention => state != AppCardState.normal;
}

@immutable
class AppViewContext {
  const AppViewContext({
    required this.serverId,
    required this.canManage,
    required this.promptTextConsent,
  });

  /// The Server being viewed; null while it isn't known.
  final String? serverId;

  /// `manageIntegrations`: every state but normal is theirs only.
  final bool canManage;

  /// `app_prompt_text_consent`: off, text confirmations don't count.
  final bool promptTextConsent;
}

/// A `GET /integrations/marketplace` row (it carries `privateShared`) or a
/// `GET /integrations/clients` row.
typedef RaftAppRecord = Map<String, dynamic>;

bool _isMarketplaceRecord(RaftAppRecord record) =>
    record.containsKey('privateShared');

String? _string(Object? value) => value is String ? value : null;

Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : const {};

/// Built on this Server is internal; another Server's private share is
/// shared; a server-local App seen without a known Server can only be this
/// Server's; everything else came from the Marketplace.
AppOrigin raftAppOrigin(RaftAppRecord record, String? serverId) {
  if (serverId != null && record['serverId'] == serverId) {
    return AppOrigin.internal;
  }
  if (_isMarketplaceRecord(record) && record['privateShared'] == true) {
    return AppOrigin.shared;
  }
  if (record['appType'] == 'server_local') return AppOrigin.internal;
  return AppOrigin.marketplace;
}

/// From one of Raft's listings: marketplace; by its MCP server address: url.
AppOrigin connectedServiceOrigin(Map<String, dynamic> source) =>
    source['kind'] == 'template' ? AppOrigin.marketplace : AppOrigin.url;

bool _reviewWaits(RaftAppRecord record, AppViewContext context) {
  if (!context.canManage) return false;
  if (record['needsAdminReview'] == true) return true;
  if (!_isMarketplaceRecord(record)) return false;
  return record['permissionApprovalRequired'] == true ||
      (context.promptTextConsent &&
          record['promptTextConfirmationRequired'] == true);
}

/// A Raft App: another Server's (or this Server's own while installed here)
/// marketplace row, or a clients row (built here).
AppView raftAppView(RaftAppRecord record, AppViewContext context) {
  final origin = raftAppOrigin(record, context.serverId);
  final internal = origin == AppOrigin.internal;
  final marketplace = _isMarketplaceRecord(record);
  final badge = _map(record['marketplaceInstallBadge']);
  final id = '${record['id']}';
  return AppView(
    id: id,
    kind: AppKind.raftApp,
    appId: id,
    name: _string(record['name']) ?? '',
    description: _string(record['description']),
    logoUrl: _string(record['logoUrl']),
    logoSeed: _string(record['clientId']) ?? id,
    official: record['official'] == true,
    origin: origin,
    // An internal App's source line is "Built in-house · by", not "By".
    publisherName: internal || !marketplace
        ? null
        : _string(record['publisherServerName']) ??
              _string(record['publisherName']),
    listedByRaft: false,
    endpointHost: null,
    createdByUserId: internal ? _string(record['createdByUserId']) : null,
    reach: badge['kind'] == 'bucket' ? AppReach.parse(badge['bucket']) : null,
    added: marketplace
        ? record['installedAt'] != null
        : record['installationId'] != null,
    state: _reviewWaits(record, context)
        ? AppCardState.updateNeedsApproval
        : AppCardState.normal,
  );
}

/// Absent or null (today's servers, no default account), ready and pending:
/// normal; and normal for a viewer who doesn't manage Apps.
AppCardState _connectedServiceState(Object? status, bool canManage) {
  if (!canManage) return AppCardState.normal;
  final connection = _map(status)['defaultConnectionStatus'];
  return strongestAppCardState([
    if (connection == 'error') AppCardState.cannotConnect,
    if (connection == 'expired' || connection == 'needs_auth')
      AppCardState.signInExpired,
  ]);
}

/// A connected service on this Server (`GET /mcp/apps`).
AppView connectedServiceView(
  Map<String, dynamic> app, {
  required bool canManage,
}) {
  final source = _map(app['source']);
  final id = '${app['id']}';
  return AppView(
    id: id,
    kind: AppKind.connectedService,
    appId: id,
    name: _string(app['name']) ?? '',
    description: _string(app['description']),
    logoUrl: _string(app['logoUrl']),
    logoSeed: id,
    official: false,
    origin: connectedServiceOrigin(source),
    publisherName: _string(source['publisherName']),
    listedByRaft: source['maintainedByRaft'] == true,
    endpointHost: source['kind'] == 'url' ? _string(app['endpointHost']) : null,
    createdByUserId: null,
    reach: null,
    added: true,
    state: _connectedServiceState(app['status'], canManage),
  );
}

/// A Discover listing (`GET /integrations/marketplace/listings`). An App
/// listing reads as its record does, with the listing's bucket and
/// `installed`; a service listing is one of Raft's by contract.
AppView listingView(Map<String, dynamic> listing, AppViewContext context) {
  final id = '${listing['id']}';
  final reach = AppReach.parse(listing['installBucket']);
  final added = listing['installed'] == true;
  if (listing['kind'] == 'app') {
    final app = raftAppView(_map(listing['app']), context);
    return AppView(
      id: id,
      kind: app.kind,
      appId: app.appId,
      name: app.name,
      description: app.description,
      logoUrl: app.logoUrl,
      logoSeed: app.logoSeed,
      official: app.official,
      origin: app.origin,
      publisherName: app.origin == AppOrigin.internal
          ? null
          : app.publisherName ?? _string(listing['publisherName']),
      listedByRaft: app.listedByRaft,
      endpointHost: app.endpointHost,
      createdByUserId: app.createdByUserId,
      reach: reach,
      added: added,
      state: app.state,
    );
  }
  return AppView(
    id: id,
    kind: AppKind.connectedService,
    appId: null,
    name: _string(listing['name']) ?? '',
    description: _string(listing['description']),
    logoUrl: _string(listing['logoUrl']),
    logoSeed: _string(listing['templateKey']) ?? id,
    official: false,
    origin: AppOrigin.marketplace,
    publisherName: _string(listing['publisherName']),
    listedByRaft: true,
    endpointHost: null,
    createdByUserId: null,
    reach: reach,
    added: added,
    // A listing has no connection status.
    state: AppCardState.normal,
  );
}

/// Needs-attention first; equal ones compare 0.
int compareAppViews(AppView a, AppView b) =>
    (b.needsAttention ? 1 : 0) - (a.needsAttention ? 1 : 0);

/// A sorted copy: needs-attention first, otherwise the given order (a
/// stable sort; Dart's `List.sort` is not).
List<T> sortAppViews<T>(Iterable<T> items, AppView Function(T item) viewOf) {
  final indexed = items.indexed.toList()
    ..sort((a, b) {
      final byAttention = compareAppViews(viewOf(a.$2), viewOf(b.$2));
      return byAttention != 0 ? byAttention : a.$1 - b.$1;
    });
  return [for (final (_, item) in indexed) item];
}
