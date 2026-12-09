import 'dart:async';

import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart' show maxSafeInteger;

import 'workspace_session.dart';

bool isReadStateEvent(RaftEvent event) =>
    event.name == 'read_state:updated' ||
    event.name == 'read_state:updated_bulk';

StreamSubscription<RaftEvent> subscribeReadStateProjection(
  WorkspaceSession s,
) => s.client.events.listen((event) {
  if (!s.context.disposed &&
      consumeReadStateEvent(s, event, presentationOnly: true)) {
    s.context.changed();
  }
});

/// The session admits `read_state:updated` and its bulk equivalent before
/// projecting marks, cursors and message hints. Borrowed presentations only
/// project marks that the source has accepted in the shared ledger.
bool consumeReadStateEvent(
  WorkspaceSession s,
  RaftEvent event, {
  bool presentationOnly = false,
}) {
  if (!isReadStateEvent(event)) return false;
  final payload = event.payload;
  final server = s.client.serverId, principal = s.client.user?.id;
  if (payload is! Map ||
      server == null ||
      principal == null ||
      payload['serverId'] != server ||
      presentationOnly && s.server?.id != server) {
    return false;
  }
  final updates = event.name.endsWith('_bulk') ? payload['scopes'] : [payload];
  if (updates is! List) return false;

  var accepted = false, markChanged = false;
  for (final update in updates) {
    if (update is! Map) continue;
    final scope = update['scopeId'], version = update['readStateVersion'];
    final seq = update['maxReadSeq'];
    if (scope is! String ||
        scope.isEmpty ||
        s.revokedChannels.contains(scope) ||
        version is! int ||
        seq is! int ||
        seq < 0 ||
        seq > maxSafeInteger) {
      continue;
    }
    final fact = {...update, 'serverId': server};
    final fresh =
        !presentationOnly &&
        s.readState.consumeUpdate(
              fact,
              serverId: server,
              principalId: principal,
            ) ==
            'accepted';

    final marked = update['markedUnread'] == true;
    final held = s.readState.state(server, principal, scope);
    // A same-version mark can only upgrade a valid accepted cursor. An old
    // replay, unrelated authority or malformed update cannot alter the mark.
    if (held?['readStateVersion'] == version &&
        (fresh || marked || presentationOnly && held?['maxReadSeq'] == seq)) {
      if (s.directory.acceptReadStateMark(scope, version, marked)) {
        markChanged = true;
      }
    }
    if (fresh) {
      accepted = true;
      s.directory.projectReadState(scope);
      s.messages.applyReadStateHint(fact);
    }
  }
  // A task discussion has its own projection and ledger, but shares the
  // owning workspace's device cache.
  if (accepted && s.ownsClient) s.directory.persistReadState();
  return accepted || markChanged;
}
