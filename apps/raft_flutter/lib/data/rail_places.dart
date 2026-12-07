// A person's places on one server (Web 1.45 packages/shared/src/railPlaces.ts,
// packages/web/src/store/railPlacesStore.ts and
// components/layout/railPlaceList.ts): the rail / tab bar list of places they
// return to, which they pick and order themselves, read and written with the
// sidebar order (GET/PATCH /servers/:id/sidebar-order).
//
// Two lists per member per server ([RailPlacesList]): the desktop rail's
// (`desktopPlaces`, `placesVersion`; Chat and Activity always on it, Search
// never) and the phone-and-tablet bar's (`mobilePlaces`,
// `mobilePlacesVersion`; Search a place on it, no assistant, read always
// complete). Each has its own version, 409 and push. This file is the pure
// model: no Flutter, no client.
import 'package:flutter/foundation.dart';

/// Raft's own places (shared RAIL_TAB_IDS without the fixed Search on the
/// desktop list; `chat` is Home on the phone).
enum RailBuiltIn {
  search,
  chat,
  activity,
  tasks,
  artifacts,
  members,
  computers,
  apps,
  assistant;

  static RailBuiltIn? parse(Object? value) {
    for (final id in values) {
      if (id.name == value) return id;
    }
    return null;
  }

  /// Chat and Activity (RAIL_KEPT_PLACE_IDS): on every desktop list, moved
  /// like any place, never removed.
  bool get kept => this == chat || this == activity;
}

/// The wire key of a place: a built-in id, or `app:<clientId>` (the App's
/// oauth_clients.id, lowercased). Only [RailPlaceKey.parse] and the two
/// named constructors make one, so every key is canonical.
extension type const RailPlaceKey._(String wire) {
  RailPlaceKey.builtIn(RailBuiltIn id) : this._(id.name);
  RailPlaceKey.app(String clientId)
    : this._('$_appPrefix${clientId.toLowerCase()}');

  /// A known key of [list] in its canonical form, or null (Search on the
  /// desktop list, the assistant on the phone's, anything unknown).
  static RailPlaceKey? parse(Object? value, RailPlacesList list) {
    if (value is! String) return null;
    final builtIn = RailBuiltIn.parse(value);
    if (builtIn != null) {
      return list.builtIns.contains(builtIn)
          ? RailPlaceKey.builtIn(builtIn)
          : null;
    }
    final clientId = _appClientId(value);
    return clientId == null ? null : RailPlaceKey.app(clientId);
  }

  RailBuiltIn? get builtIn => RailBuiltIn.parse(wire);

  /// The App's id when this is an App's place.
  String? get appClientId => _appClientId(wire);

  /// Chat or Activity: a place a desktop write can't remove.
  bool get kept => builtIn?.kept ?? false;
}

const _appPrefix = 'app:';
final _uuid = RegExp(
  r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  caseSensitive: false,
);

String? _appClientId(String key) {
  if (!key.startsWith(_appPrefix)) return null;
  final id = key.substring(_appPrefix.length);
  return _uuid.hasMatch(id) ? id.toLowerCase() : null;
}

/// An installed App a place opens (shared RailPlaceApp).
@immutable
class RailPlaceApp {
  const RailPlaceApp({
    required this.clientId,
    required this.name,
    required this.homepageUrl,
    this.iconUrl,
  });

  final String clientId, name, homepageUrl;
  final String? iconUrl;

  RailPlaceKey get key => RailPlaceKey.app(clientId);

  static RailPlaceApp? parse(Object? value) {
    if (value is! Map) return null;
    final id = value['clientId'], name = value['name'];
    final home = value['homepageUrl'], icon = value['iconUrl'];
    if (id is! String || name is! String || home is! String) return null;
    return RailPlaceApp(
      clientId: id.toLowerCase(),
      name: name,
      homepageUrl: home,
      iconUrl: icon is String && icon.isNotEmpty ? icon : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is RailPlaceApp &&
      other.clientId == clientId &&
      other.name == name &&
      other.homepageUrl == homepageUrl &&
      other.iconUrl == iconUrl;

  @override
  int get hashCode => Object.hash(clientId, name, homepageUrl, iconUrl);
}

/// A place as the server returns it.
@immutable
sealed class RailPlace {
  const RailPlace();
  RailPlaceKey get key;
}

final class BuiltInRailPlace extends RailPlace {
  const BuiltInRailPlace(this.id);
  final RailBuiltIn id;
  @override
  RailPlaceKey get key => RailPlaceKey.builtIn(id);
  @override
  bool operator ==(Object other) => other is BuiltInRailPlace && other.id == id;
  @override
  int get hashCode => id.hashCode;
}

final class AppRailPlace extends RailPlace {
  const AppRailPlace(this.app);
  final RailPlaceApp app;
  @override
  RailPlaceKey get key => app.key;
  @override
  bool operator ==(Object other) => other is AppRailPlace && other.app == app;
  @override
  int get hashCode => app.hashCode;
}

/// The two lists, and where each lives in a sidebar-order answer, a write,
/// a 409 and a push (server routes/servers.ts, railPlacesService.ts).
enum RailPlacesList {
  desktop(
    builtIns: [
      RailBuiltIn.chat,
      RailBuiltIn.activity,
      RailBuiltIn.tasks,
      RailBuiltIn.artifacts,
      RailBuiltIn.members,
      RailBuiltIn.computers,
      RailBuiltIn.apps,
      RailBuiltIn.assistant,
    ],
    listField: 'desktopPlaces',
    versionField: 'placesVersion',
    writeField: 'places',
    pushEvent: 'rail_places:updated',
  ),
  mobile(
    builtIns: [
      RailBuiltIn.chat,
      RailBuiltIn.activity,
      RailBuiltIn.tasks,
      RailBuiltIn.search,
      RailBuiltIn.artifacts,
      RailBuiltIn.members,
      RailBuiltIn.computers,
      RailBuiltIn.apps,
    ],
    listField: 'mobilePlaces',
    versionField: 'mobilePlacesVersion',
    writeField: 'mobilePlaces',
    pushEvent: 'mobile_places:updated',
  );

  const RailPlacesList({
    required this.builtIns,
    required this.listField,
    required this.versionField,
    required this.writeField,
    required this.pushEvent,
  });

  /// The built-in places of this list in their default order.
  final List<RailBuiltIn> builtIns;
  final String listField, versionField, writeField, pushEvent;

  /// Chat and Activity stay on the desktop list; the phone's list is read
  /// complete and forces no place.
  bool get keepsChatAndActivity => this == desktop;

  /// Whether a write may leave [key] out: on the desktop list every place but
  /// Chat and Activity; on the phone's none, as its read appends every place
  /// a write left out (railPlacesService mobileRailPlaces), so the bar's
  /// list is only ever reordered.
  bool removable(RailPlaceKey key) => this == desktop && !key.kept;

  /// The places of an answer, a 409 body or a push, or null when it carries
  /// none for this list (an older server). The desktop list falls back to
  /// `places` (no Chat and Activity) and puts Chat and Activity first when it
  /// has neither (withRailKeptPlaces).
  List<RailPlace>? placesOf(Map data) {
    final raw = data[listField] ?? (this == desktop ? data['places'] : null);
    if (raw is! List) return null;
    final places = _parsePlaces(raw);
    if (!keepsChatAndActivity) return places;
    final have = {for (final p in places) p.key};
    return [
      for (final id in const [RailBuiltIn.chat, RailBuiltIn.activity])
        if (!have.contains(RailPlaceKey.builtIn(id))) BuiltInRailPlace(id),
      ...places,
    ];
  }

  List<RailPlace> _parsePlaces(List raw) {
    final seen = <RailPlaceKey>{};
    final places = <RailPlace>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final key = RailPlaceKey.parse(item['key'], this);
      if (key == null || seen.contains(key)) continue;
      final builtIn = key.builtIn;
      if (item['kind'] == 'built_in' && builtIn != null) {
        seen.add(key);
        places.add(BuiltInRailPlace(builtIn));
        continue;
      }
      final app = item['kind'] == 'app'
          ? RailPlaceApp.parse(item['app'])
          : null;
      if (app != null && key.appClientId == app.clientId) {
        seen.add(key);
        places.add(AppRailPlace(app));
      }
    }
    return places;
  }
}

/// One list as the server last confirmed it.
@immutable
class RailPlacesSnapshot {
  const RailPlacesSnapshot({
    required this.serverId,
    required this.places,
    required this.version,
    required this.placeableApps,
  });

  final String serverId;
  final List<RailPlace> places;

  /// The version the server last confirmed (a write names it).
  final int version;

  /// Every App a write would accept from this viewer now, by name.
  final List<RailPlaceApp> placeableApps;

  List<RailPlaceKey> get keys => [for (final p in places) p.key];

  /// The list of a sidebar-order answer for [list], or null for an answer
  /// without it (an older server: nothing changes).
  static RailPlacesSnapshot? parse(
    String serverId,
    RailPlacesList list,
    Object? data,
  ) {
    if (data is! Map) return null;
    final places = list.placesOf(data);
    final version = data[list.versionField];
    if (places == null || version is! num) return null;
    final apps = data['placeableApps'];
    return RailPlacesSnapshot(
      serverId: serverId,
      places: places,
      version: version.toInt(),
      placeableApps: [
        if (apps is List)
          for (final app in apps) ?RailPlaceApp.parse(app),
      ],
    );
  }

  RailPlacesSnapshot copyWith({List<RailPlace>? places, int? version}) =>
      RailPlacesSnapshot(
        serverId: serverId,
        places: places ?? this.places,
        version: version ?? this.version,
        placeableApps: placeableApps,
      );

  /// The list [keys] would show, each App drawn from what is known of it
  /// (the list's own entry, else [placeableApps]); an App known nowhere is
  /// left out.
  List<RailPlace> placesFor(List<RailPlaceKey> keys) {
    final apps = {
      for (final app in placeableApps) app.clientId: app,
      for (final p in places)
        if (p case AppRailPlace(:final app)) app.clientId: app,
    };
    return [
      for (final key in keys)
        if (key.builtIn case final id?)
          BuiltInRailPlace(id)
        else if (apps[key.appClientId] case final app?)
          AppRailPlace(app),
    ];
  }

  /// The App [clientId] as the viewer may still open it here, or null.
  RailPlaceApp? usableApp(String clientId) {
    final id = clientId.toLowerCase();
    for (final app in placeableApps) {
      if (app.clientId == id) return app;
    }
    return null;
  }
}

/// The rail's default order of the tabs (shared railTabOrder.ts), and the
/// tabs added after people saved orders with the tab each follows.
const _railTabIds = [
  RailBuiltIn.search,
  RailBuiltIn.chat,
  RailBuiltIn.activity,
  RailBuiltIn.tasks,
  RailBuiltIn.artifacts,
  RailBuiltIn.members,
  RailBuiltIn.computers,
  RailBuiltIn.apps,
  RailBuiltIn.assistant,
];
const _insertedAfter = {
  RailBuiltIn.apps: RailBuiltIn.computers,
  RailBuiltIn.artifacts: RailBuiltIn.tasks,
};

/// A stored account order (`users.railTabOrder`) as a full order of every
/// tab: known ids first-wins, then the missing ones in the default order (a
/// tab in [_insertedAfter] right after its anchor).
List<RailBuiltIn> normalizeRailTabOrder(Object? order) {
  final result = <RailBuiltIn>[];
  if (order is List) {
    for (final id in order.map(RailBuiltIn.parse)) {
      if (id != null && !result.contains(id)) result.add(id);
    }
  }
  for (final id in _railTabIds) {
    if (result.contains(id)) continue;
    final at = switch (_insertedAfter[id]) {
      final anchor? => result.indexOf(anchor),
      null => -1,
    };
    if (at >= 0) {
      result.insert(at + 1, id);
    } else {
      result.add(id);
    }
  }
  return result;
}

/// The desktop places of a person who never saved any on this server, or
/// before the server's list is read: Chat and Activity, then the account's
/// rail order of the other built-in places (railPlacesFromAccountOrder).
List<RailPlace> railPlacesFromAccountOrder(Object? accountOrder) => [
  const BuiltInRailPlace(RailBuiltIn.chat),
  const BuiltInRailPlace(RailBuiltIn.activity),
  for (final id in normalizeRailTabOrder(accountOrder))
    if (RailPlacesList.desktop.builtIns.contains(id) && !id.kept)
      BuiltInRailPlace(id),
];

// ---- list edits (railPlaceList.ts): what a move, drop, removal or addition
// writes. Each returns the whole next list, or null when nothing changes.

/// [key] one step up (-1) or down (1) among the places the viewer sees
/// ([visible]): it swaps with its visible neighbour, so a place the viewer
/// can't see keeps its spot.
List<RailPlaceKey>? movePlace(
  List<RailPlaceKey> keys,
  List<RailPlaceKey> visible,
  RailPlaceKey key,
  int direction,
) {
  final at = visible.indexOf(key);
  final to = at + direction;
  if (at < 0 || to < 0 || to >= visible.length) return null;
  return movePlaceTo(keys, key, visible[to]);
}

/// [key] put where [target] is (a drop: after it going down, before it
/// going up).
List<RailPlaceKey>? movePlaceTo(
  List<RailPlaceKey> keys,
  RailPlaceKey key,
  RailPlaceKey target,
) {
  final from = keys.indexOf(key), to = keys.indexOf(target);
  if (from < 0 || to < 0 || from == to) return null;
  return [...keys]
    ..removeAt(from)
    ..insert(to, key);
}

/// [key] next to [target], before it or [after] it: a place brought onto the
/// rail from More. One already on the list moves; one that isn't is added.
List<RailPlaceKey>? placeNextTo(
  List<RailPlaceKey> keys,
  RailPlaceKey key,
  RailPlaceKey target, {
  required bool after,
}) {
  if (key == target) return null;
  final next = [...keys]..remove(key);
  final at = next.indexOf(target);
  if (at < 0) return null;
  return next..insert(at + (after ? 1 : 0), key);
}

/// The list without [key], where [list] lets it go ([RailPlacesList.removable]).
List<RailPlaceKey>? removePlace(
  List<RailPlaceKey> keys,
  RailPlaceKey key, {
  RailPlacesList list = RailPlacesList.desktop,
}) {
  if (!list.removable(key)) return null;
  if (!keys.contains(key)) return null;
  return [...keys]..remove(key);
}

/// The list with [key] at its end (Add to navigation bar).
List<RailPlaceKey>? addPlace(List<RailPlaceKey> keys, RailPlaceKey key) =>
    keys.contains(key) ? null : [...keys, key];

/// Raft's own places of [list] not on it that the viewer can see, in the
/// default order.
List<RailBuiltIn> builtInsNotOnList(
  List<RailPlaceKey> keys,
  bool Function(RailBuiltIn) canSee, {
  RailPlacesList list = RailPlacesList.desktop,
}) => [
  for (final id in list.builtIns)
    if (canSee(id) && !keys.contains(RailPlaceKey.builtIn(id))) id,
];

/// Installed Apps with a page that aren't on the list, as the server sorts
/// them.
List<RailPlaceApp> appsNotOnList(
  List<RailPlaceKey> keys,
  List<RailPlaceApp> apps,
) => [
  for (final app in apps)
    if (!keys.contains(app.key)) app,
];

/// How many rail items of [item] px, [gap] apart, fit [available] px.
/// Unmeasured (zero or less), everything fits.
int railSlots(double available, double item, double gap) {
  if (!(available > 0) || !(item > 0)) return _unbounded;
  return (available / (item + (gap > 0 ? gap : 0))).floor().clamp(
    0,
    _unbounded,
  );
}

const _unbounded = 1 << 30;

/// How many of [placeCount] places the rail shows when [slots] items fit,
/// after [fixedCount] fixed items (Search) and [trailingCount] others, with
/// More always last. The rest go into More, in order.
int visiblePlaceCount(
  int placeCount,
  int slots, {
  int fixedCount = 0,
  int trailingCount = 0,
}) {
  if (slots >= _unbounded) return placeCount;
  return (slots - fixedCount - trailingCount - 1).clamp(0, placeCount);
}
