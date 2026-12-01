import 'package:raft_sync/raft_sync.dart';

abstract final class SyncHorizon {
  static final _held = Expando<(int, String)>('sync horizon');

  static String? of(MessageLedger ledger) {
    final held = _held[ledger];
    return held != null && held.$1 == ledger.generation ? held.$2 : null;
  }

  static void accept(MessageLedger ledger, Object? horizon) {
    if (horizon is String && horizon.isNotEmpty) {
      _held[ledger] = (ledger.generation, horizon);
    }
  }
}
