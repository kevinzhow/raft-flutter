// Source: packages/web/src/navigation/surfaces.ts,
// packages/web/src/hooks/placeMemory.ts,
// packages/web/src/hooks/placeMemoryKeys.ts at v1.33.1.
//
// v1.33 renamed the tab memory to the *place* memory and narrowed what it
// keeps. v1.24 stored a whole address per rail tab (`slock:tabMemory:v2`) plus
// the server's last whole address (`slock:serverSurface:v1`) and, for a cold
// start, `slock:last-location` with a one-day life. v1.33 keeps one record per
// server (`slock:place:v1:<slug>`): the last rail tab, and the last *page* of
// each tab. A place is a page, never a pane: a single item is its list's page,
// and only the page's own query parameters survive. The panes a conversation
// had open come back through its own memory instead (`store/besideMemory.ts`),
// which is why dropping them from the place loses nothing on Web.
//
// The Artifact and profile beside a conversation, and which is in front,
// come back through the beside memory (data/beside_memory.dart,
// features/beside_memory_sync.dart). The open thread comes back with the
// conversation through the rail memory (features/rail_location_memory.dart);
// see docs/parity.md.

import 'dart:async';
import 'dart:convert';

import '../data/device_preferences.dart';
import '../data/raft_location.dart';
import '../data/workspace_navigation.dart';

/// The left rail's entries (Web `RailMode`). The path alone says which one is
/// selected. `assistant` has no Flutter route yet and is parsed but never
/// produced.
enum RailTab {
  search,
  activity,
  chat,
  members,
  computers,
  apps,
  tasks,
  settings,
  assistant,
  artifacts,
}

RailTab? _railTabNamed(String? value) => switch (value) {
  'search' => RailTab.search,
  'activity' => RailTab.activity,
  'chat' => RailTab.chat,
  'members' => RailTab.members,
  'computers' => RailTab.computers,
  'apps' => RailTab.apps,
  'tasks' => RailTab.tasks,
  'settings' => RailTab.settings,
  'assistant' => RailTab.assistant,
  'artifacts' => RailTab.artifacts,
  _ => null,
};

/// Where a tab lands with nothing remembered, relative to `/s/<slug>`
/// (Web `TAB_HOMES`).
const _tabHomes = <RailTab, String>{
  RailTab.chat: '',
  RailTab.search: '/search',
  RailTab.activity: '/activity',
  RailTab.tasks: '/tasks',
  RailTab.members: '/members',
  RailTab.computers: '/computers',
  RailTab.apps: '/apps',
  RailTab.settings: '/settings/account',
  RailTab.assistant: '/assistant',
  RailTab.artifacts: '/artifacts',
};

/// Who always lands on a tab's home whatever is remembered (Web
/// `alwaysHomeFor`): a guest's Chat is the one channel the server's root
/// opens, and a phone's Home tab is the conversation list, because a tab press
/// never reopens a pushed page.
const _alwaysHomeFor = <RailTab, Set<String>>{
  RailTab.chat: {'guest', 'phone'},
};

/// The Tasks page's own state (Web `TASKS_PAGE_PARAMS`).
const _tasksPageParams = {
  'tab',
  'sort',
  'view',
  'q',
  'channel',
  'status',
  'creator',
  'assignee',
};

/// `/s/<slug>` + a tab's home.
String tabHome(RailTab tab, String serverSlug) =>
    '/s/$serverSlug${_tabHomes[tab]!}';

/// Web `tabAlwaysLandsHome`.
bool tabAlwaysLandsHome(RailTab tab, {bool guest = false, bool phone = false}) {
  final who = _alwaysHomeFor[tab] ?? const <String>{};
  return guest && who.contains('guest') || phone && who.contains('phone');
}

/// One server page and how navigation treats it (Web `SurfaceSpec`), resolved
/// from the typed route instead of a path pattern.
class _Surface {
  const _Surface(
    this.tab, {
    this.memorable = true,
    this.place,
    this.pageParams = const {},
  });

  final RailTab tab;
  final bool memorable;

  /// The page a visit is remembered as, when it is not the address itself: a
  /// single item is a pane of its list page, so its place is the list.
  final String? place;

  /// The query parameters that describe the page itself. Everything else is a
  /// pane or a one-shot intent and is dropped.
  final Set<String> pageParams;
}

/// The first path segment under `/s/<slug>`, or '' at the server root. Flutter
/// folds `/inbox` and `/threads` into [RaftRoute.activity] and `/raftbench`
/// into [RaftRoute.settings], so the segment is what tells them apart.
String _firstSegment(RaftLocation location) {
  final parts = location.uri.pathSegments;
  return parts.length < 3 ? '' : parts[2];
}

_Surface _surfaceOf(RaftLocation location) {
  final segment = _firstSegment(location);
  return switch (location.route) {
    RaftRoute.home => const _Surface(RailTab.chat),
    RaftRoute.channel ||
    RaftRoute.dm => const _Surface(RailTab.chat, pageParams: {'chatTab'}),
    RaftRoute.saved || RaftRoute.drafts => const _Surface(RailTab.chat),
    RaftRoute.search => const _Surface(RailTab.search, place: '/search'),
    // `/inbox` and `/threads` are legacy redirects, not places.
    RaftRoute.activity when segment != 'activity' => const _Surface(
      RailTab.activity,
      memorable: false,
    ),
    RaftRoute.activity => const _Surface(RailTab.activity, place: '/activity'),
    RaftRoute.tasks => const _Surface(
      RailTab.tasks,
      place: '/tasks',
      pageParams: _tasksPageParams,
    ),
    RaftRoute.artifacts => const _Surface(
      RailTab.artifacts,
      place: '/artifacts',
    ),
    RaftRoute.apps => const _Surface(RailTab.apps, place: '/apps'),
    RaftRoute.members ||
    RaftRoute.agent ||
    RaftRoute.human => const _Surface(RailTab.members, place: '/members'),
    RaftRoute.computers || RaftRoute.computer => const _Surface(
      RailTab.computers,
      place: '/computers',
      pageParams: {'filter'},
    ),
    // Web's `/raftbench` is a Settings page here and is not a place.
    RaftRoute.settings when segment == 'raftbench' => const _Surface(
      RailTab.settings,
      memorable: false,
    ),
    RaftRoute.settings => _settingsSurface(location),
    RaftRoute.releaseNotes => const _Surface(RailTab.settings),
    // An unknown path is Chat's, and no place.
    RaftRoute.unknown => const _Surface(RailTab.chat, memorable: false),
  };
}

/// Settings › Applications redirects to Apps and Delete Account is no page to
/// come back to (a cancelled deletion left it stuck loading), so neither is a
/// place (Web `isSettingsApplicationsSlug`, `/settings/account/delete`).
_Surface _settingsSurface(RaftLocation location) {
  final path = location.settingsPath;
  final slug = path.isEmpty ? null : path.first;
  final applications =
      slug != null && WorkspaceNavigation.settingsTab(slug) == 'integrations';
  final deleting = path.length >= 2 && slug == 'account' && path[1] == 'delete';
  return _Surface(RailTab.settings, memorable: !(applications || deleting));
}

/// The rail tab a location belongs to (Web `railModeForPath`).
RailTab railTabOfLocation(RaftLocation location) => _surfaceOf(location).tab;

/// A place and the tab it belongs to.
typedef Place = ({RailTab tab, String place});

/// The place [location] is remembered as (Web `placeOf`): the surface's page,
/// or the address's own path, with only the surface's page parameters, as
/// written. Null when the address is no memorable page of its server.
///
/// [assistantDmId] is the viewer's own assistant's DM, which shows the
/// assistant page and is therefore no Chat place: remembered as one, every
/// press on Chat landed on the assistant page.
Place? placeOf(RaftLocation location, {String? assistantDmId}) {
  final surface = _surfaceOf(location);
  if (!surface.memorable) return null;
  if (location.route == RaftRoute.dm &&
      assistantDmId != null &&
      assistantDmId.isNotEmpty &&
      location.entityId == assistantDmId) {
    return null;
  }
  final kept = <String, List<String>>{
    for (final entry in location.uri.queryParametersAll.entries)
      if (surface.pageParams.contains(entry.key)) entry.key: entry.value,
  };
  final path = '/s/${location.serverSlug}${surface.place ?? _restOf(location)}';
  final uri = Uri(path: path, queryParameters: kept.isEmpty ? null : kept);
  return (tab: surface.tab, place: uri.toString());
}

/// The path under `/s/<slug>` without a trailing slash.
String _restOf(RaftLocation location) {
  final parts = location.uri.pathSegments.skip(2).where((p) => p.isNotEmpty);
  return parts.isEmpty ? '' : '/${parts.join('/')}';
}

/// One server's places: its last rail tab, and the last page of each tab
/// (Web `ServerPlaces`).
class ServerPlaces {
  const ServerPlaces({this.tab, this.places = const {}});

  final RailTab? tab;
  final Map<RailTab, String> places;

  static const empty = ServerPlaces();

  /// Only known tabs and string places are kept: storage may be corrupt, or
  /// written by a newer build (a rollback).
  static ServerPlaces decode(String? raw) {
    if (raw == null || raw.isEmpty) return empty;
    try {
      final parsed = jsonDecode(raw);
      if (parsed is! Map) return empty;
      final stored = parsed['places'];
      return ServerPlaces(
        tab: _railTabNamed(
          parsed['tab'] is String ? parsed['tab'] as String : null,
        ),
        places: {
          if (stored is Map)
            for (final entry in stored.entries)
              if (_railTabNamed(
                    entry.key is String ? entry.key as String : null,
                  )
                  case final tab? when entry.value is String)
                tab: entry.value as String,
        },
      );
    } catch (_) {
      return empty;
    }
  }

  String encode() => jsonEncode({
    'tab': tab?.name,
    'places': {for (final e in places.entries) e.key.name: e.value},
  });

  bool get isEmpty => tab == null && places.isEmpty;
}

/// The places each server was last left in, per account and device.
///
/// One record per account and server, holding the last rail tab and the last
/// page of each tab. A rail press, a server switch and a cold start all land
/// through [placeFor]. The legacy per-tab and last-surface keys are read once
/// through the place rules and then removed, so a stored address that held a
/// pane comes back as its page.
class PlaceMemory {
  PlaceMemory({this.origin, this.userId});

  final String? origin;
  final String? userId;

  final _cache = <String, ServerPlaces>{};

  static const storagePrefix = 'raft.place.v1';

  /// The keys v1.33 replaced (Web `LEGACY_PLACE_STORAGE_PREFIXES` and
  /// `LEGACY_LAST_LOCATION_KEY`). `raft.server-surface.<scope>.<serverId>`
  /// is keyed by server id, and its `.last` entry holds the last server's
  /// slug, which is not a place and is left alone.
  static const legacyRailPrefix = 'raft.rail-memory.v1';
  static const legacySurfacePrefix = 'raft.server-surface';

  String? _scope() {
    final o = origin, u = userId;
    return o == null || u == null || u.isEmpty
        ? null
        : '${Uri.encodeComponent(o)}.$u';
  }

  String? _key(String serverSlug) {
    final scope = _scope();
    return scope == null || serverSlug.isEmpty
        ? null
        : '$storagePrefix.$scope.$serverSlug';
  }

  /// [serverSlug]'s places, importing the legacy keys the first time they are
  /// read. [legacySurfaces] maps a server id to its stored address, for the
  /// surface memory that is keyed by id rather than slug.
  ServerPlaces read(String serverSlug, {Map<String, String>? legacySurfaces}) {
    final key = _key(serverSlug);
    if (key == null) return ServerPlaces.empty;
    final cached = _cache[key];
    if (cached != null) return cached;
    final prefs = DevicePreferences.current;
    var places = ServerPlaces.decode(prefs?.getString(key));
    if (places.isEmpty) {
      places = _importLegacy(serverSlug, legacySurfaces ?? const {});
      if (!places.isEmpty) _persist(key, places);
    }
    return _cache[key] = places;
  }

  /// Reads the legacy per-tab slots and the legacy last surface of
  /// [serverSlug] through [placeOf], newest last, then forgets them.
  ServerPlaces _importLegacy(
    String serverSlug,
    Map<String, String> legacySurfaces,
  ) {
    final scope = _scope();
    final prefs = DevicePreferences.current;
    if (scope == null || prefs == null) return ServerPlaces.empty;
    final imported = <RailTab, String>{};
    final stale = <String>[];
    for (final key in prefs.getKeys()) {
      if (!key.startsWith('$legacyRailPrefix.$scope.$serverSlug.')) continue;
      stale.add(key);
      final place = _placeOfStored(prefs.getString(key), serverSlug);
      if (place != null) imported[place.tab] = place.place;
    }
    // The server's last surface is the latest of all, so it also sets the tab.
    RailTab? last;
    for (final entry in legacySurfaces.entries) {
      final storageKey = '$legacySurfacePrefix.$scope.${entry.key}';
      stale.add(storageKey);
      final place = _placeOfStored(entry.value, serverSlug);
      if (place == null) continue;
      imported[place.tab] = place.place;
      last = place.tab;
    }
    for (final key in stale) {
      unawaited(prefs.remove(key).catchError((_) => false));
    }
    return ServerPlaces(tab: last, places: imported);
  }

  /// A stored address read through the place rules, dropping one that belongs
  /// to another server or to no page at all.
  Place? _placeOfStored(String? stored, String serverSlug) {
    if (stored == null || stored.isEmpty) return null;
    try {
      final location = RaftLocation.fromUri(
        RaftLocation.canonicalLegacy(Uri.parse(stored)),
      );
      if (location.serverSlug != serverSlug) return null;
      return placeOf(location);
    } catch (_) {
      return null;
    }
  }

  void _persist(String key, ServerPlaces places) {
    unawaited(
      DevicePreferences.current
          ?.setString(key, places.encode())
          .catchError((_) => false),
    );
  }

  /// Remembers [location] as its tab's place, and as the server's last tab.
  void record(RaftLocation location, {String? assistantDmId}) {
    final key = _key(location.serverSlug);
    final place = placeOf(location, assistantDmId: assistantDmId);
    if (key == null || place == null) return;
    final current = read(location.serverSlug);
    if (current.tab == place.tab && current.places[place.tab] == place.place) {
      return;
    }
    final next = ServerPlaces(
      tab: place.tab,
      places: {...current.places, place.tab: place.place},
    );
    _cache[key] = next;
    _persist(key, next);
  }

  /// Where to land on [serverSlug]: in [tab] (a rail press, the phone tab
  /// bar), or with no tab in its last one (a server switch, a cold start).
  /// The remembered page, else the tab's home. Null when nothing is
  /// remembered and no tab was asked for, so the caller opens the server root
  /// as before.
  RaftLocation? placeFor(
    String serverSlug, {
    RailTab? tab,
    bool guest = false,
    bool phone = false,
    Map<String, String>? legacySurfaces,
  }) {
    final stored = read(serverSlug, legacySurfaces: legacySurfaces);
    final target = tab ?? stored.tab;
    if (target == null) return null;
    String address() {
      if (tabAlwaysLandsHome(target, guest: guest, phone: phone)) {
        return tabHome(target, serverSlug);
      }
      final raw = stored.places[target];
      final remembered = _placeOfStored(raw, serverSlug);
      return remembered?.tab == target
          ? remembered!.place
          : tabHome(target, serverSlug);
    }

    try {
      return RaftLocation.parse(address());
    } catch (_) {
      return null;
    }
  }

  /// Forgets every remembered place of every account on this device, so the
  /// next start lands on a server's own first page and not the conversation
  /// that crashed the app (Web `forgetRememberedPlaces`, the root error
  /// screen's way out).
  static Iterable<String> rememberedKeys(Iterable<String> keys) => keys.where(
    (key) =>
        key.startsWith('$storagePrefix.') ||
        key.startsWith('$legacyRailPrefix.') ||
        key.startsWith('$legacySurfacePrefix.') && !key.endsWith('.last'),
  );

  /// Drops the in-memory copy, so the next read sees storage again (tests, and
  /// a sign-out).
  void forget() => _cache.clear();
}
