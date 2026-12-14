// Source: packages/shared/src/objectWatch.ts and
// packages/web/src/objects/objectWatch.ts at v1.45.0.
import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

/// What a watcher is told: the part of the object that changed, or
/// [RaftObjectWatch.resync].
typedef RaftObjectTold = void Function(String signal);

/// Core's live watch of an object a surface shows: while something here has it
/// open the server pings it after each committed change (`object:changed`, no
/// content, only which object and which part), so the surface reads that part
/// again at once instead of on its next load.
///
/// - One `object:watch` per object however many watchers it has, sent as the
///   first one starts and again after every connect (rooms do not outlive a
///   socket); `object:unwatch` as the last one stops. Counted, so one watcher
///   letting go cannot take another's pings with it.
/// - Every watcher hears [resync] after a connect: pings may have been missed
///   while the socket was away, so it reads again what a ping would make it
///   read.
/// - Watch by the id the pings carry, the object's own id (an Artifact's
///   `pt_…`, shared `ObjectWatchAck` `id`). The server answers a watch asked
///   by a short id too, but its pings still arrive under the own id, so a
///   surface that has only the short one must read the acknowledgement's id.
class RaftObjectWatch {
  RaftObjectWatch._(this._client) {
    _client.events.listen(_event);
  }

  static const watchEvent = 'object:watch',
      unwatchEvent = 'object:unwatch',
      changedEvent = 'object:changed';

  /// What a watcher hears when the socket connected: anything may have
  /// changed meanwhile.
  static const resync = 'resync';

  static final _ofClient = Expando<RaftObjectWatch>('RaftObjectWatch');

  /// The watch of the objects [client] has open, one per client (Web's
  /// module-wide `watched`), made as the first object is watched.
  static RaftObjectWatch of(RaftClient client) =>
      _ofClient[client] ??= RaftObjectWatch._(client);

  final RaftClient _client;
  final _watched = <String, _WatchedObject>{};

  /// Hears about one object ([kind], the object's own id) until the returned
  /// stop is called: [told] gets each part of it that changes, and [resync]
  /// after the socket connects. The stop lets go once however often it is
  /// called, so a second call cannot take another watcher's [told] with it.
  VoidCallback watch(String kind, String id, RaftObjectTold told) {
    final key = '$kind:$id';
    final entry = _watched[key] ??= _WatchedObject(kind, id);
    if (entry.told.isEmpty) _client.emitSocketEvent(watchEvent, entry.object);
    entry.told.add(told);
    var stopped = false;
    return () {
      if (stopped) return;
      stopped = true;
      entry.told.remove(told);
      if (entry.told.isNotEmpty || !identical(_watched[key], entry)) return;
      _watched.remove(key);
      _client.emitSocketEvent(unwatchEvent, entry.object);
    };
  }

  void _event(RaftEvent event) {
    if (event.name == 'connected') {
      // Every watch first, then every resync (Web `onConnect`): a watcher that
      // lets go as it reads again then sends its unwatch after the watch, not
      // before a watch of its object that nothing wants any more.
      final entries = [..._watched.values];
      for (final entry in entries) {
        _client.emitSocketEvent(watchEvent, entry.object);
      }
      for (final entry in entries) {
        entry.tell(resync);
      }
    } else if (event.name == changedEvent) {
      if (event.payload case {
        'kind': final String kind,
        'id': final String id,
        'part': final String part,
      }) {
        _watched['$kind:$id']?.tell(part);
      }
    }
  }
}

class _WatchedObject {
  _WatchedObject(this.kind, this.id);

  final String kind, id;
  final told = <RaftObjectTold>[];

  Map<String, String> get object => {'kind': kind, 'id': id};

  void tell(String signal) {
    for (final told in [...this.told]) {
      told(signal);
    }
  }
}
