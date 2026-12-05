// Web 1.45 features/apps/yoursApps.ts: every App this Server has under
// Yours, once each, as the card's view plus the record its detail or editor
// takes. Pure: the page hands in what it read.
import 'package:raft_ui/raft_ui.dart' show RaftConnectedAppsTab;

import 'app_view.dart';

/// An App this Server uses or builds, as IntegrationsSection's
/// `InstalledConnectedApp`: another Server's App installed here (its
/// marketplace row) or one built here (its clients row, [editable]).
class InstalledConnectedApp {
  InstalledConnectedApp({
    required this.id,
    required this.source,
    required this.name,
    required this.developer,
    required this.category,
    required this.editable,
    required this.privateShared,
    required this.grantedScopes,
  });
  final String id, name, developer;
  final String? category;
  final Map<String, dynamic> source;
  final bool editable, privateShared;
  final List<String> grantedScopes;
  String? get logoUrl => source['logoUrl'] as String?;
}

/// One App under Yours. The subtype says what its card opens, never what it
/// is called: [YoursInstalledApp] its installed detail, [YoursServiceApp] a
/// connected service's editor, [YoursBuiltApp] (built here, not installed
/// here) its editor.
sealed class YoursApp {
  const YoursApp({required this.key, required this.view});
  final String key;
  final AppView view;

  /// What Yours' search reads, as today's lists: name, description, maker
  /// and client id.
  Iterable<String?> get _searchable;
}

final class YoursInstalledApp extends YoursApp {
  const YoursInstalledApp({
    required super.key,
    required super.view,
    required this.app,
  });
  final InstalledConnectedApp app;

  @override
  Iterable<String?> get _searchable => [
    app.name,
    app.source['description'] as String?,
    app.developer,
    app.source['clientId'] as String?,
  ];
}

final class YoursServiceApp extends YoursApp {
  const YoursServiceApp({
    required super.key,
    required super.view,
    required this.app,
  });

  /// The `GET /mcp/apps` item.
  final Map<String, dynamic> app;

  @override
  Iterable<String?> get _searchable => [
    view.name,
    view.description,
    app['id'] as String?,
  ];
}

final class YoursBuiltApp extends YoursApp {
  const YoursBuiltApp({
    required super.key,
    required super.view,
    required this.app,
    required this.developer,
  });

  /// The `GET /integrations/clients` row: the editor's record.
  final Map<String, dynamic> app;
  final String? developer;

  @override
  Iterable<String?> get _searchable => [
    view.name,
    view.description,
    developer,
    app['clientId'] as String?,
  ];
}

bool _flagged(Map<String, dynamic>? record, AppViewContext context) =>
    record != null &&
    (record['needsAdminReview'] == true ||
        record['permissionApprovalRequired'] == true ||
        (context.promptTextConsent &&
            record['promptTextConfirmationRequired'] == true));

/// The mapper reads a clients row's `needsAdminReview` only, and today's
/// list merges the permission and text flags of the App's marketplace row:
/// hand it the record with the merged answer, so no state is lost (and none
/// is added: the mapper still shows it to App managers only).
Map<String, dynamic> _withMergedReview(
  Map<String, dynamic> record,
  Map<String, dynamic>? twin,
  AppViewContext context,
) =>
    (_flagged(record, context) || _flagged(twin, context)) &&
        record['needsAdminReview'] != true
    ? {...record, 'needsAdminReview': true}
    : record;

/// Every App this Server has, once each: the Raft Apps installed here
/// ([installed], in its order), then the connected services ([services],
/// `GET /mcp/apps`), then the Raft Apps built here ([clients],
/// `GET /integrations/clients`) that are not installed here. Those that need
/// someone come first; otherwise this order.
List<YoursApp> buildYoursApps({
  required List<InstalledConnectedApp> installed,
  required List<InstalledConnectedApp> entries,
  required List<Map<String, dynamic>> services,
  required List<Map<String, dynamic>> clients,
  required List<Map<String, dynamic>> marketplace,
  required AppViewContext context,
}) {
  final marketplaceById = {for (final row in marketplace) '${row['id']}': row};
  final entryById = {for (final entry in entries) entry.id: entry};
  final installedIds = {for (final app in installed) app.id};
  return sortAppViews<YoursApp>([
    for (final app in installed)
      YoursInstalledApp(
        key: '${app.editable ? 'private' : 'marketplace'}-${app.id}',
        view: raftAppView(
          _withMergedReview(app.source, marketplaceById[app.id], context),
          context,
        ),
        app: app,
      ),
    for (final item in services)
      YoursServiceApp(
        key: 'mcp-${item['id']}',
        view: connectedServiceView(item, canManage: context.canManage),
        app: item,
      ),
    for (final client in clients)
      if (!installedIds.contains('${client['id']}'))
        YoursBuiltApp(
          key: 'built-${client['id']}',
          view: raftAppView(
            entryById.containsKey('${client['id']}')
                ? _withMergedReview(
                    client,
                    marketplaceById['${client['id']}'],
                    context,
                  )
                : client,
            context,
          ),
          app: client,
          developer: entryById['${client['id']}']?.developer,
        ),
  ], (app) => app.view);
}

/// Yours' search and its origin filter (null: every origin).
List<YoursApp> filterYoursApps(
  List<YoursApp> apps,
  String search,
  AppOrigin? origin,
) {
  final query = search.trim().toLowerCase();
  return [
    for (final app in apps)
      if ((origin == null || app.view.origin == origin) &&
          (query.isEmpty ||
              app._searchable.any(
                (value) => value?.toLowerCase().contains(query) == true,
              )))
        app,
  ];
}

/// The address parameter a link names the Apps scope with (Web
/// `APPS_SCOPE_PARAM`).
const appsScopeParam = 'tab';

/// The scope a `?tab=` value names, the old tab names included (Installed
/// and Developer are Yours, the Marketplace is Discover), or null when it
/// names none (Web appsScope.ts).
RaftConnectedAppsTab? appsScopeFromTab(String? value) =>
    switch (value?.trim().toLowerCase()) {
      'yours' || 'installed' || 'myapps' => RaftConnectedAppsTab.yours,
      'discover' || 'marketplace' => RaftConnectedAppsTab.discover,
      _ => null,
    };
