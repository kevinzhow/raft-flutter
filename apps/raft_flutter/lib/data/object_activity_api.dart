import 'package:raft_client/raft_client.dart';

abstract final class ObjectActivityPaths {
  static const done = '/objects/activity/done';
  static const undone = '/objects/activity/undone';
  static const read = '/objects/activity/read';
}

class ObjectActivityApi {
  const ObjectActivityApi(this.client);
  final RaftClient client;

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

  Future<void> _post(String path, Map<String, dynamic> data, String? server) =>
      server == null
      ? client.post(path, data: data)
      : client.postForServer(server, path, data: data);
}
