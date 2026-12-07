// The person's places on the server on screen (Web 1.45
// store/railPlacesStore.ts; the model is data/rail_places.dart).
//
// - Read: every sidebar-order answer the workspace takes (its GET on load,
//   reconnect and resume, the reply of any sidebar-order write) carries both
//   lists; the store reads them from `w.sidebarOrder` when that answer's list
//   is new. An answer older than what is shown is ignored.
// - Write: the whole list at the version it was read at, one write after
//   another. Shown at once; a 409 shows the list the server has now (it
//   carries it), any other failure puts back what was there.
// - Live: `rail_places:updated` / `mobile_places:updated` (the person's own
//   other clients), and `permission-updates:changed` (an App installed or
//   removed here), which reads the sidebar order again.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/rail_places.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

/// `rail_places_v0` (Web useRailPlacesOn): off while it loads or can't be
/// read, so the rail draws its fixed tabs until the answer is in.
class RailPlacesFlag extends ServerRolloutFlags {
  RailPlacesFlag._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<RailPlacesFlag>();

  static RailPlacesFlag of(WorkspaceController w) =>
      _owners[w] ??= RailPlacesFlag._(w);

  static const key = RaftFeatureFlags.railPlaces;

  @override
  List<String> get rolloutKeys => const [key];

  bool get enabled => rolloutValue(key) ?? false;

  @visibleForTesting
  void debugSetEnabled(bool enabled) => replaceRolloutValue(key, enabled);
}

enum RailPlacesSaveResult { saved, conflict, failed, skipped }

/// The App whose place was opened after it stopped being usable on
/// [serverId], and the navigation it was opened at.
typedef RailAppUnavailable = ({
  String serverId,
  String clientId,
  String name,
  int at,
});

class RailPlacesStore extends ChangeNotifier {
  RailPlacesStore._(this.w) : _flag = RailPlacesFlag.of(w) {
    w.addListener(_sync);
    _flag.addListener(_notify);
    _events = w.client.events.listen(_event);
    w.services.disposeWithSession(dispose);
    _sync();
  }

  static final _owners = Expando<RailPlacesStore>();

  static RailPlacesStore of(WorkspaceController w) =>
      _owners[w] ??= RailPlacesStore._(w);

  final WorkspaceController w;
  final RailPlacesFlag _flag;
  StreamSubscription<RaftEvent>? _events;
  bool _disposed = false;
  String? _serverId;
  int _scope = 0;
  final _lists = <RailPlacesList, RailPlacesSnapshot>{};
  final _seen = <RailPlacesList, Object?>{};
  final _pending = <RailPlacesList, int>{};
  Future<void> _tail = Future.value();

  /// Whether the person's places are on for the server on screen
  /// (rail_places_v0). Listeners hear the flag change too.
  bool get on => _flag.enabled;

  /// [list] as the server on screen last confirmed it (with this client's
  /// own writes shown at once), or null until it is read, or from a server
  /// without places.
  RailPlacesSnapshot? snapshot(RailPlacesList list) {
    final value = _lists[list];
    return value != null && value.serverId == w.server?.id ? value : null;
  }

  /// How long a read of the places counts as recent (Web
  /// RAIL_PLACES_FRESH_MS): opening an App's place reads them again first
  /// when the last read is older.
  static const freshFor = Duration(seconds: 15);
  DateTime? _readAt;

  /// Whether the places of the server on screen were read in [freshFor].
  bool get fresh {
    final at = _readAt;
    return at != null && DateTime.now().difference(at) < freshFor;
  }

  @visibleForTesting
  void debugForgetRead() => _readAt = null;

  /// Reads the places again unless the last read is recent.
  Future<void> ensureFresh() async {
    if (!fresh) await w.loadSidebar();
  }

  /// An App's place opened after the App stopped being usable here
  /// (Web RailPlaceUnavailable): shown in the main area until the person
  /// goes anywhere, or another server is on screen.
  RailAppUnavailable? get unavailable {
    final value = _unavailable;
    return value != null && value.serverId == w.server?.id ? value : null;
  }

  RailAppUnavailable? _unavailable;

  void showUnavailable(String clientId, String name) {
    final id = w.server?.id;
    if (id == null) return;
    _unavailable = (
      serverId: id,
      clientId: clientId,
      name: name,
      at: w.navigationRevision,
    );
    _notify();
  }

  void clearUnavailable() {
    if (_unavailable == null) return;
    _unavailable = null;
    _notify();
  }

  void _sync() {
    if (_disposed) return;
    final id = w.server?.id;
    if (_unavailable case final shown?
        when shown.serverId != id || shown.at != w.navigationRevision) {
      clearUnavailable();
    }
    if (id != _serverId) {
      _serverId = id;
      _scope++;
      _lists.clear();
      _seen.clear();
      _readAt = null;
      _notify();
    }
    if (id == null) return;
    final order = w.sidebarOrder;
    for (final list in RailPlacesList.values) {
      final raw =
          order[list.listField] ??
          (list == RailPlacesList.desktop ? order['places'] : null);
      if (identical(raw, _seen[list])) continue;
      _seen[list] = raw;
      if (list == RailPlacesList.desktop) _readAt = DateTime.now();
      final parsed = RailPlacesSnapshot.parse(id, list, order);
      if (parsed != null) _accept(list, parsed);
    }
  }

  /// Takes an answer unless what is shown is newer: a higher version, or the
  /// same one with this client's own write of it still out.
  void _accept(RailPlacesList list, RailPlacesSnapshot next) {
    final current = _lists[list];
    if (current != null && current.serverId == next.serverId) {
      if (next.version < current.version) return;
      if (next.version == current.version && (_pending[list] ?? 0) > 0) {
        return;
      }
    }
    _lists[list] = next;
    _notify();
  }

  void _event(RaftEvent event) {
    final payload = event.payload;
    if (_disposed || payload is! Map) return;
    final id = _serverId;
    if (id == null || payload['serverId'] != id) return;
    if (event.name == 'permission-updates:changed') {
      unawaited(w.loadSidebar());
      return;
    }
    for (final list in RailPlacesList.values) {
      if (event.name != list.pushEvent) continue;
      final current = _lists[list];
      final version = payload[list.versionField];
      final places = list.placesOf(payload);
      if (current == null || version is! num || places == null) return;
      if (version < current.version) return;
      _lists[list] = current.copyWith(places: places, version: version.toInt());
      _notify();
    }
  }

  /// Saves [keys] (the whole list) as the person's [list] here, or null to
  /// go back to the default. Shown at once. Writes run one after another,
  /// each at the version the one before it left.
  Future<RailPlacesSaveResult> save(
    RailPlacesList list,
    List<RailPlaceKey>? keys,
  ) {
    final id = _serverId, scope = _scope, generation = w.client.generation;
    final before = _lists[list];
    if (id == null || before == null || before.serverId != id) {
      return Future.value(RailPlacesSaveResult.skipped);
    }
    if (keys != null) {
      _lists[list] = before.copyWith(places: before.placesFor(keys));
      _notify();
    }
    bool current() =>
        !_disposed &&
        scope == _scope &&
        generation == w.client.generation &&
        w.server?.id == id;
    _pending[list] = (_pending[list] ?? 0) + 1;
    final run = _tail.then((_) async {
      final at = _lists[list];
      if (!current() || at == null) return RailPlacesSaveResult.skipped;
      try {
        final data = await w.client.request(
          'PATCH',
          '/servers/$id/sidebar-order',
          data: {
            list.writeField: keys == null
                ? null
                : [for (final k in keys) k.wire],
            list.versionField: at.version,
          },
        );
        if (!current()) return RailPlacesSaveResult.skipped;
        final answer = RailPlacesSnapshot.parse(id, list, data);
        if (answer != null && answer.version >= _lists[list]!.version) {
          _lists[list] = answer;
          _notify();
        }
        return RailPlacesSaveResult.saved;
      } catch (error) {
        if (!current()) return RailPlacesSaveResult.skipped;
        final latest = _lists[list]!;
        final conflict = error is RaftApiException && error.status == 409
            ? RailPlacesSnapshot.parse(id, list, error.details)
            : null;
        if (conflict != null) {
          _lists[list] = latest.copyWith(
            places: conflict.places,
            version: conflict.version,
          );
          _notify();
          return RailPlacesSaveResult.conflict;
        }
        _lists[list] = latest.copyWith(places: before.places);
        _notify();
        return RailPlacesSaveResult.failed;
      }
    });
    final settled = run.whenComplete(() {
      _pending[list] = (_pending[list] ?? 1) - 1;
    });
    _tail = settled.then<void>((_) {}, onError: (_) {});
    return settled;
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _scope++;
    w.removeListener(_sync);
    _flag.removeListener(_notify);
    unawaited(_events?.cancel());
    super.dispose();
  }
}
