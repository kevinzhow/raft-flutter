// One of the person's lists on one server, as the server confirmed it and
// as this client shows it while its own writes are out. Pure and clock-free:
// RailPlacesStore feeds it what arrives (reads, pushes, write outcomes) and
// does the I/O.
//
// Web 1.45 store/railPlacesStore.ts keeps a single snapshot and puts back
// "what was shown when the write started" on a failure, and sends each
// queued write at whatever version is current when it runs. That loses a
// list pushed meanwhile and can send a stale edit over a 409's list
// (review #823 B3). Here the server's list and this client's pending edits
// are kept apart:
//
// - confirmed: the newest list the server sent (read, push, write answer,
//   409 body), never taken back to an older version.
// - shown: the newest pending edit over [confirmed], else [confirmed].
// - Writes go one after another. The first is sent at the version the edit
//   was made on; one queued behind another at the version that one left.
//   A write that meets a 409 or fails breaks the chain: the writes queued
//   behind it were made on top of it, so they are not sent and settle the
//   same way.
import 'rail_places.dart';

/// A write of [keys] (null: back to the default) queued on a ledger.
class RailPlacesWrite {
  RailPlacesWrite._(this.keys, this._chain, this._at);

  final List<RailPlaceKey>? keys;
  final int _chain;

  /// The version it is sent at, when it was made on the list as confirmed
  /// (nothing else out, or the version a dialog was opened at); null when it
  /// follows the write before it.
  final int? _at;
}

/// What a queued write does when its turn comes: go out at [version], or
/// settle with [result] unsent.
typedef RailPlacesSend = ({int? version, RailPlacesSaveResult? result});

enum RailPlacesSaveResult { saved, conflict, failed, skipped }

class RailPlacesLedger {
  RailPlacesSnapshot? _confirmed;
  final _queue = <RailPlacesWrite>[];
  int _chain = 0;
  final _broken = <int, RailPlacesSaveResult>{};
  int? _left;

  /// The newest list the server sent.
  RailPlacesSnapshot? get confirmed => _confirmed;

  /// What this client shows: the newest pending edit over [confirmed].
  RailPlacesSnapshot? get shown {
    final confirmed = _confirmed;
    if (confirmed == null) return null;
    for (final write in _queue.reversed) {
      final keys = write.keys;
      if (write._chain != _chain || keys == null) continue;
      return confirmed.copyWith(places: confirmed.placesFor(keys));
    }
    return confirmed;
  }

  /// The version a write made now on what is shown goes out at, when
  /// nothing is out; null while writes are out (it follows them).
  /// Writes of a broken chain still queued don't count: they won't be sent
  /// (review #823 R2-B3).
  int? get base => _queue.any((write) => write._chain == _chain)
      ? null
      : _confirmed?.version;

  /// A sidebar-order answer: taken unless the list shown is newer.
  bool read(RailPlacesSnapshot answer) {
    final confirmed = _confirmed;
    if (confirmed != null && answer.version < confirmed.version) return false;
    _confirmed = answer;
    return true;
  }

  /// A push of the list from another client (or this one).
  bool pushed(List<RailPlace> places, int version) {
    final confirmed = _confirmed;
    if (confirmed == null || version < confirmed.version) return false;
    _confirmed = confirmed.copyWith(places: places, version: version);
    return true;
  }

  /// Queues [keys]; null when the list was never read. [at] is the version
  /// the edit was made on, when it was made away from the queue (a dialog).
  RailPlacesWrite? write(List<RailPlaceKey>? keys, {int? at}) {
    if (_confirmed == null) return null;
    final write = RailPlacesWrite._(keys, _chain, at ?? base);
    _queue.add(write);
    return write;
  }

  /// [write]'s turn: the version it goes out at, or the result it settles
  /// with unsent (a write before it met a 409 or failed).
  RailPlacesSend send(RailPlacesWrite write) {
    if (write._chain != _chain) {
      _queue.remove(write);
      return (
        version: null,
        result: _broken[write._chain] ?? RailPlacesSaveResult.skipped,
      );
    }
    return (version: write._at ?? _left ?? _confirmed?.version, result: null);
  }

  /// [write] was saved; [answer] is the server's list after it.
  void saved(RailPlacesWrite write, RailPlacesSnapshot? answer) {
    _queue.remove(write);
    if (answer != null) read(answer);
    _left = answer?.version ?? _confirmed?.version;
  }

  /// [write] met a 409; [server] is the list the server has now.
  void conflicted(RailPlacesWrite write, RailPlacesSnapshot? server) {
    _queue.remove(write);
    final confirmed = _confirmed;
    if (server != null &&
        confirmed != null &&
        server.version >= confirmed.version) {
      _confirmed = confirmed.copyWith(
        places: server.places,
        version: server.version,
      );
    }
    _break(RailPlacesSaveResult.conflict);
  }

  /// [write] failed (refused, offline): what is shown goes back to the
  /// server's list.
  void failed(RailPlacesWrite write) {
    _queue.remove(write);
    _break(RailPlacesSaveResult.failed);
  }

  /// [write] was dropped unsent (its server or session went away).
  void dropped(RailPlacesWrite write) => _queue.remove(write);

  void _break(RailPlacesSaveResult result) {
    _broken[_chain] = result;
    _chain++;
    _left = null;
  }
}
