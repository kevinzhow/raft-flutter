import 'dart:async';

import 'package:raft_sync/raft_sync.dart';

import 'workspace_session.dart';

enum RoomsJoin { joined, pending, failed }

class HeartbeatGate {
  HeartbeatGate._();
  static final _gates = Expando<HeartbeatGate>('heartbeat gate');

  static HeartbeatGate of(WorkspaceSession session) =>
      _gates[session] ??= HeartbeatGate._();

  RoomsJoin rooms = RoomsJoin.joined;
  bool get joining => rooms == RoomsJoin.pending;

  void failed() => rooms = RoomsJoin.failed;

  void heartbeat(WorkspaceSession session, dynamic payload) {
    if (rooms == RoomsJoin.pending) return session.roomsJoined();
    if (rooms == RoomsJoin.failed) {
      return unawaited(session.messages.syncVisibleScopes());
    }
    final seq = payload is Map ? BigInt.tryParse('${payload['seq']}') : null;
    final synced = session.gapSyncedThrough, ledger = session.ledger;
    final channel = session.channel?.id;
    if (channel != null && LiveGapFill.of(ledger).owes(channel)) {
      return unawaited(session.messages.syncVisibleScopes());
    }
    if (seq == null ||
        seq <= ledger.watermark ||
        synced != null && synced.$1 == ledger.generation && seq <= synced.$2) {
      return;
    }
    unawaited(session.messages.syncVisibleScopes(through: seq));
  }
}
