// Source: packages/shared/src/activityObjectsContract.ts `objectActivityWebPaths`
// and packages/web/src/store/inboxActivityWrites.ts `postObjectActivity` at v1.45.0.
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show ActivityChangedEvent;

import 'activity_object_rows.dart';

typedef ObjectActivityWrite = ({
  String path,
  String key,
  String? throughSeq,
  bool superseded,
});

/// The routes that act on an object (Artifact) Activity row for the signed-in
/// person in the client's active server (the client adds `/api` and the
/// `X-Server-Id` header). Refusals: 400 INVALID_REQUEST / UNKNOWN_OBJECT_KIND,
/// 403 APP_NOT_ENABLED, 404 NOT_FOUND, 409 DONE_FRONTIER_BEYOND_LATEST
/// (done and read only).
abstract final class ObjectActivityPaths {
  static const done = '/objects/activity/done';
  static const undone = '/objects/activity/undone';
  static const read = '/objects/activity/read';
}

class ObjectActivityApi {
  const ObjectActivityApi(this.client);
  final RaftClient client;
  static const _requestHeader = 'X-Raft-Client-Request-Id';
  static final _recent = Expando<Map<String, _ObjectActivityRequest>>();
  static final _clock = Stopwatch()..start();

  /// Web's body: Done and read go through the row's newest event
  /// (`doneFrontierSeq`, what the row showed); undo Done names only the object.
  static Map<String, dynamic> body(Map row, {bool throughSeq = true}) => {
    'kind': row['objectKind'],
    'objectId': row['objectId'],
    if (throughSeq && row['doneFrontierSeq'] is String)
      'throughSeq': row['doneFrontierSeq'],
  };

  Future<void> done(Map row, {String? serverId}) =>
      _post(ObjectActivityPaths.done, body(row), serverId);

  Future<void> undone(Map row, {String? serverId}) =>
      _post(ObjectActivityPaths.undone, body(row, throughSeq: false), serverId);

  Future<void> read(Map row, {String? serverId}) =>
      _post(ObjectActivityPaths.read, body(row), serverId);

  Future<void> _post(
    String path,
    Map<String, dynamic> data,
    String? server,
  ) async {
    final id = client.newRandomId();
    final sent = _recent[client] ??= {};
    final now = _clock.elapsed;
    sent.removeWhere((_, request) => request.expires <= now);
    final principal = client.user?.id;
    final targetServer = server ?? client.serverId;
    final key = activityObjectKey({
      'objectKind': data['kind'],
      'objectId': data['objectId'],
    });
    if (principal != null && targetServer != null && key != null) {
      final effect = (
        path: path,
        key: key,
        throughSeq: data['throughSeq'] as String?,
        superseded: false,
      );
      if (path == ObjectActivityPaths.undone) {
        // HTTP can finish before the socket delivers Done. Undo's refresh
        // also covers that earlier echo: never drop the restored row again.
        for (final pending in sent.values) {
          if (pending.serverId == targetServer &&
              pending.principal == principal &&
              pending.generation == client.generation &&
              pending.effect.key == key &&
              pending.effect.path == ObjectActivityPaths.done) {
            pending.effect = (
              path: path,
              key: key,
              throughSeq: pending.effect.throughSeq,
              superseded: true,
            );
          }
        }
      }
      sent[id] = _ObjectActivityRequest(
        effect,
        serverId: targetServer,
        principal: principal,
        generation: client.generation,
        expires: now + const Duration(minutes: 1),
      );
    }
    try {
      await RaftClient.runWithHeaders(
        {_requestHeader: id},
        () => server == null
            ? client.post(path, data: data)
            : client.postForServer(server, path, data: data),
      );
    } catch (_) {
      sent.remove(id);
      rethrow;
    }
  }

  /// Only this client's still-current write can stand in for an inbox read.
  static ObjectActivityWrite? takeOwnEcho(RaftClient client, RaftEvent event) {
    if (event.name != ActivityChangedEvent.name) return null;
    final change = ActivityChangedEvent.read(event.payload);
    if (change == null || change.source != 'object') return null;
    final sent = _recent[client];
    final request = sent?[change.requestId];
    if (request == null ||
        request.serverId != change.serverId ||
        request.serverId != client.serverId ||
        request.principal != client.user?.id ||
        request.generation != client.generation ||
        request.expires <= _clock.elapsed) {
      return null;
    }
    sent!.remove(change.requestId);
    return request.effect;
  }
}

class _ObjectActivityRequest {
  _ObjectActivityRequest(
    this.effect, {
    required this.serverId,
    required this.principal,
    required this.generation,
    required this.expires,
  });

  ObjectActivityWrite effect;
  final String serverId, principal;
  final int generation;
  final Duration expires;
}
