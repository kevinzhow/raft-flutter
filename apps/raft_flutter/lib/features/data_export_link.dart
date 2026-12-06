// The data export email's link (Web v1.45.0 utils/dataExportLink.ts,
// settings/dataExport/dataExportHooks.ts `useLinkedDataExport`):
// `/?data_export=<export id>` opens Settings › Account on Data & privacy, or,
// for a server export (`&data_export_server=<server id>`), that server's
// Settings › Administration. The section there marks that export and takes
// both parameters off the address.
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';

import '../data/raft_location.dart';
import '../data/raft_navigation_history.dart';
import '../data/workspace_controller.dart';

/// The query parameter the email's link carries (Web `DATA_EXPORT_LINK_PARAM`).
const dataExportLinkParam = 'data_export';

/// A server export's link also names its server
/// (Web `DATA_EXPORT_SERVER_LINK_PARAM`).
const dataExportServerLinkParam = 'data_export_server';

final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

/// An export (or server) id from a link, lower-cased, or null.
String? dataExportIdOf(String? value) =>
    value != null && _uuid.hasMatch(value) ? value.toLowerCase() : null;

/// Whether [uri] is the email's link itself: the web app's root with the
/// export id, and the server id for a server export, and nothing else.
bool isDataExportLink(Uri uri) {
  final keys = uri.queryParametersAll;
  return (uri.path.isEmpty || uri.path == '/') &&
      !uri.hasFragment &&
      keys[dataExportLinkParam]?.length == 1 &&
      dataExportIdOf(keys[dataExportLinkParam]!.single) != null &&
      keys.keys.every(
        (key) =>
            key == dataExportLinkParam ||
            key == dataExportServerLinkParam &&
                keys[key]!.length == 1 &&
                dataExportIdOf(keys[key]!.single) != null,
      );
}

/// Where the email's link goes (Web `dataExportLandingPath`): a server
/// export of one of the person's servers to that server's Settings ›
/// Administration, on its export section; otherwise the account settings of
/// the server open now ([currentSlug], else the first), on the person's own.
/// Null for any other address, or with no server to open settings in.
RaftLocation? dataExportLanding(
  Uri link,
  List<RaftRecord> servers, {
  String? currentSlug,
}) {
  if (!isDataExportLink(link)) return null;
  final id = dataExportIdOf(link.queryParameters[dataExportLinkParam])!;
  final serverId = dataExportIdOf(
    link.queryParameters[dataExportServerLinkParam],
  );
  String? slugOf(RaftRecord? server) {
    final slug = server?.string('slug');
    return slug == null || slug.isEmpty ? null : slug;
  }

  final exported = serverId == null
      ? null
      : slugOf(
          servers.where((s) => s.id.toLowerCase() == serverId).firstOrNull,
        );
  if (exported != null) {
    return RaftLocation.at(
      serverSlug: exported,
      route: RaftRoute.settings,
      settingsPath: const ['administration'],
      query: {dataExportLinkParam: id},
      fragment: 'server-data-export',
    );
  }
  final slug =
      slugOf(servers.where((s) => slugOf(s) == currentSlug).firstOrNull) ??
      slugOf(servers.firstOrNull);
  if (slug == null) return null;
  return RaftLocation.at(
    serverSlug: slug,
    route: RaftRoute.settings,
    settingsPath: const ['account'],
    query: {dataExportLinkParam: id},
    fragment: 'data-export',
  );
}

/// [location] as the app's own address, when it is the email's link: its
/// landing on [w]'s servers, from the server open now (else [lastSlug]'s,
/// else the first). Null for any other address.
Uri? dataExportAddress(
  Uri location,
  WorkspaceController w, {
  String? lastSlug,
}) => dataExportLanding(
  location,
  w.servers,
  currentSlug: w.server == null ? lastSlug : w.location.serverSlug,
)?.uri;

/// The settings tab whose section reads [mount]'s link.
String _tabOf(DataExportMount mount) =>
    mount.serverId == null ? 'account' : 'administration';

/// The export each mount's link marked, per workspace, while the address
/// stays on that mount's settings tab (Web keeps it in the section's state,
/// which leaving the tab ends). Kept apart from the section's widgets, so a
/// resize or a layout switch that builds them again keeps the mark (the
/// address no longer has it).
final _linked = Expando<_LinkMarks>();

class _LinkMarks {
  _LinkMarks(this.w) {
    w.addListener(_follow);
  }

  final WorkspaceController w;

  /// Per mount: the export, and the server and tab it was marked on.
  final marks = <String, ({String id, String slug, String tab})>{};

  /// Every navigation notifies the workspace: a mark whose tab the address
  /// left goes, so coming back shows none.
  void _follow() {
    if (marks.isEmpty) return;
    final at = w.location;
    marks.removeWhere(
      (_, mark) =>
          at.serverSlug != mark.slug ||
          at.route != RaftRoute.settings ||
          at.settingsPath.firstOrNull != mark.tab,
    );
  }
}

/// The export the emailed link marked on [mount], if any.
String? linkedDataExport(WorkspaceController w, DataExportMount mount) =>
    _linked[w]?.marks[mount.base]?.id;

/// Reads the emailed link while [mount]'s section is the page open (called
/// from its build): marks its export (an id that is no export id marks none)
/// and takes the link's parameters off the address. True when the address
/// had the link.
bool takeDataExportLink(WorkspaceController w, DataExportMount mount) {
  final location = w.location;
  final tab = _tabOf(mount);
  if (location.route != RaftRoute.settings ||
      location.settingsPath.firstOrNull != tab ||
      !location.uri.queryParametersAll.containsKey(dataExportLinkParam)) {
    return false;
  }
  final marks = (_linked[w] ??= _LinkMarks(w)).marks;
  final id = dataExportIdOf(location.query(dataExportLinkParam));
  if (id == null) {
    marks.remove(mount.base);
  } else {
    marks[mount.base] = (id: id, slug: location.serverSlug, tab: tab);
  }
  dropDataExportLink(w);
  return true;
}

/// Takes the link's parameters off the address (the page stays where it is,
/// its section anchor too). Called from a build: it waits for the end of that
/// frame, since a build must not change the navigation. Nothing when the
/// address moved on meanwhile.
void dropDataExportLink(WorkspaceController w) {
  final location = w.location;
  if (!location.uri.queryParametersAll.containsKey(dataExportLinkParam)) {
    return;
  }
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (w.location.uri != location.uri) return;
    w.navigation.navigate(
      location.withQuery({
        dataExportLinkParam: null,
        dataExportServerLinkParam: null,
      }),
      kind: RaftNavigationKind.replace,
    );
  });
}
