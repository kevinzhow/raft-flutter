import 'package:raft_client/raft_client.dart';
import 'package:raft_flutter/data/session_scope.dart';

typedef WorkspaceSessionIdentity = ({
  String origin,
  int generation,
  String? principalId,
  String? serverId,
  String? role,
});

abstract interface class WorkspaceSessionContext {
  Object get receiverKey;
  bool get disposed;
  WorkspaceSessionIdentity get identity;
  RaftRecord? get server;
  bool can(String capability, {RaftChannel? resource});
  bool isChannelRevoked(String id);
  bool isServerRevoked(String id);
  String syncIdentity();
  String? panelIdentity();
  WorkspaceTransitionPort get transitions;

  void changed();
}

abstract interface class WorkspaceTransitionPort {
  ServerSelection selectServer(RaftRecord next);
  void resetServer(String? serverId);
  void revokeServer(String serverId);
  void revokeChannel(String channelId);
}
