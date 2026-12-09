import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

/// The opaque catch-up horizon from a `sync:horizon` acknowledgement or a
/// `sync:resume:response`. The next round's first `sync:resume`
/// sends it back as `sinceHorizon`, so messages that committed late behind
/// the last catch-up (seq at or below `lastSeq`) are delivered too. Held per
/// receiver ledger and forgotten when its generation changes (server switch,
/// sign-out); an older server sends none and resumes as before.
abstract final class SyncHorizon {
  static final _held = Expando<(int, String)>('sync horizon');

  /// The horizon to send with [ledger]'s next resume round, or null.
  static String? of(MessageLedger ledger) {
    final held = _held[ledger];
    return held != null && held.$1 == ledger.generation ? held.$2 : null;
  }

  /// Takes the socket's starting horizon only when the acknowledgement
  /// precedes the first request that can advance this workspace's message
  /// cursor. History and catch-up continue independently if no answer arrives.
  static Future<void> requestStarting(
    RaftClient client,
    MessageLedger ledger, {
    required bool Function() current,
  }) async {
    final socket = client.socketId;
    final generation = ledger.generation;
    if (socket == null ||
        client.messageProgressRequested ||
        of(ledger) != null) {
      return;
    }
    try {
      final response = await client.emitSocketEventWithAck('sync:horizon');
      if (response is Map &&
          current() &&
          client.socketId == socket &&
          ledger.generation == generation &&
          !client.messageProgressRequested &&
          of(ledger) == null) {
        accept(ledger, response['horizon']);
      }
    } on RaftSocketAckException {
      // Earlier servers do not acknowledge this event. A later resume brings
      // its own horizon when supported.
    }
  }

  static void accept(MessageLedger ledger, Object? horizon) {
    if (horizon is String && horizon.isNotEmpty) {
      _held[ledger] = (ledger.generation, horizon);
    }
  }
}
