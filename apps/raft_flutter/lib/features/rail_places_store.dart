// The person's places on the server on screen (Web 1.45
// store/railPlacesStore.ts; the model is data/rail_places.dart).
//
// - Read: every sidebar-order answer the workspace takes (its GET on load,
//   reconnect and resume, the reply of any sidebar-order write) carries both
//   lists; the store reads them from `w.sidebarOrder` when that answer's list
//   is new. An answer older than what is shown is ignored.
// - Write: the whole list at the version it was made on, one write after
//   another per server (RailPlacesLedger). Shown at once; a 409 shows the
//   list the server has now (it carries it), any other failure shows the
//   server's newest list. A saved answer is the workspace's sidebar order
//   too (and its device copy).
// - Live: `rail_places:updated` / `mobile_places:updated` (the person's own
//   other clients), and, with rail_places_v0 on, `permission-updates:changed`
//   (an App installed or removed here), which reads the sidebar order again.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/rail_places.dart';
import '../data/rail_places_ledger.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

export '../data/rail_places_ledger.dart' show RailPlacesSaveResult;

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
    if (w.services.isDisposed()) {
      // Asked for after the workspace ended: an inert store.
      _disposed = true;
      return;
    }
    w.addListener(_sync);
    _flag.addListener(_notify);
    _events = w.client.events.listen(_event);
    w.services.disposeWithSession(dispose);
    _sync();
  }

  static final _owners = Expando<RailPlacesStore>();

  static RailPlacesStore of(WorkspaceController w) =>
      _owners[w] ??= RailPlacesStore._(w);

  /// The store if the rail already made it; never creates one (and so never
  /// starts its rollout and places requests).
  static RailPlacesStore? existing(WorkspaceController w) => _owners[w];

  final WorkspaceController w;
  final RailPlacesFlag _flag;
  StreamSubscription<RaftEvent>? _events;
  bool _disposed = false;
  String? _serverId;
  int _scope = 0;

  /// The lists of the server on screen; a new server starts new ones.
  var _ledgers = <RailPlacesList, RailPlacesLedger>{};
  final _seen = <RailPlacesList, Object?>{};

  /// Each server's writes, one after another.
  final _tails = <String, Future<void>>{};

  /// Whether the person's places are on for the server on screen
  /// (rail_places_v0). Listeners hear the flag change too.
  bool get on => _flag.enabled;

  /// [list] as this client shows it on the server on screen: the server's
  /// newest list with this client's own writes still out, or null until it
  /// is read, or from a server without places.
  RailPlacesSnapshot? snapshot(RailPlacesList list) {
    final value = _ledgers[list]?.shown;
    return value != null && value.serverId == w.server?.id ? value : null;
  }

  /// The version an edit made now on [list] as shown is based on, when
  /// nothing is out (a dialog saves at it); null while writes are out.
  int? base(RailPlacesList list) =>
      snapshot(list) == null ? null : _ledgers[list]?.base;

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
    if (id == null || _disposed) return;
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

  RailPlacesLedger _ledger(RailPlacesList list) =>
      _ledgers[list] ??= RailPlacesLedger();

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
      _ledgers = {};
      _seen.clear();
      _readAt = null;
      _notify();
    }
    if (id == null) return;
    final order = w.sidebarOrder;
    var changed = false;
    for (final list in RailPlacesList.values) {
      final raw =
          order[list.listField] ??
          (list == RailPlacesList.desktop ? order['places'] : null);
      if (identical(raw, _seen[list])) continue;
      _seen[list] = raw;
      if (list == RailPlacesList.desktop) _readAt = DateTime.now();
      final parsed = RailPlacesSnapshot.parse(id, list, order);
      if (parsed != null && _ledger(list).read(parsed)) changed = true;
    }
    if (changed) _notify();
  }

  void _event(RaftEvent event) {
    final payload = event.payload;
    if (_disposed || payload is! Map) return;
    final id = _serverId;
    if (id == null || payload['serverId'] != id) return;
    if (event.name == 'permission-updates:changed') {
      // The places are read again only where they are on (review #823 B4).
      if (on) unawaited(w.loadSidebar());
      return;
    }
    for (final list in RailPlacesList.values) {
      if (event.name != list.pushEvent) continue;
      final version = payload[list.versionField];
      final places = list.placesOf(payload);
      if (version is! num || places == null) return;
      if (_ledgers[list]?.pushed(places, version.toInt()) ?? false) _notify();
    }
  }

  /// Saves [keys] (the whole list) as the person's [list] here, or null to
  /// go back to the default. Shown at once. Writes run one after another,
  /// each at the version its edit was made on: [at] (a dialog's, from
  /// [base] when it opened), else the one before it left.
  Future<RailPlacesSaveResult> save(
    RailPlacesList list,
    List<RailPlaceKey>? keys, {
    int? at,
  }) {
    final id = _serverId, scope = _scope, generation = w.client.generation;
    final ledger = _ledgers[list];
    final write = id == null || _disposed ? null : ledger?.write(keys, at: at);
    if (id == null || ledger == null || write == null) {
      return Future.value(RailPlacesSaveResult.skipped);
    }
    _notify();
    bool current() =>
        !_disposed &&
        scope == _scope &&
        generation == w.client.generation &&
        w.server?.id == id;
    final run = (_tails[id] ?? Future<void>.value()).then((_) async {
      if (!current()) {
        ledger.dropped(write);
        return RailPlacesSaveResult.skipped;
      }
      final send = ledger.send(write);
      if (send.result case final result?) {
        _notify();
        return result;
      }
      try {
        final data = await w.client.request(
          'PATCH',
          '/servers/$id/sidebar-order',
          data: {
            list.writeField: keys == null
                ? null
                : [for (final k in keys) k.wire],
            list.versionField: send.version,
          },
        );
        if (!current()) {
          ledger.dropped(write);
          return RailPlacesSaveResult.skipped;
        }
        final answer = RailPlacesSnapshot.parse(id, list, data);
        ledger.saved(write, answer);
        // Kept as the sidebar order only when nothing newer arrived meanwhile.
        if (data is Map &&
            answer != null &&
            answer.version == ledger.confirmed?.version) {
          _keepAnswer(data);
        }
        _notify();
        return RailPlacesSaveResult.saved;
      } catch (error) {
        if (!current()) {
          ledger.dropped(write);
          return RailPlacesSaveResult.skipped;
        }
        if (error is RaftApiException && error.status == 409) {
          ledger.conflicted(
            write,
            RailPlacesSnapshot.parse(id, list, error.details),
          );
          _notify();
          return RailPlacesSaveResult.conflict;
        }
        ledger.failed(write);
        _notify();
        return RailPlacesSaveResult.failed;
      }
    });
    _tails[id] = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  /// A saved answer's lists become the workspace's sidebar order (and its
  /// device copy), so the next start shows them (review #823 M2).
  void _keepAnswer(Map<dynamic, dynamic> data) {
    const fields = {
      'desktopPlaces',
      'places',
      'placesVersion',
      'placeableApps',
      'mobilePlaces',
      'mobilePlacesVersion',
    };
    final next = {
      ...w.sidebarOrder,
      for (final MapEntry(:key, :value) in data.entries)
        if (fields.contains(key)) key as String: value,
    };
    w.sidebarOrder = next;
    unawaited(w.deviceStore.write('sidebar-order', '', next));
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) {
      return;
    }
    _disposed = true;
    _scope++;
    w.removeListener(_sync);
    _flag.removeListener(_notify);
    unawaited(_events?.cancel());
    super.dispose();
  }
}
