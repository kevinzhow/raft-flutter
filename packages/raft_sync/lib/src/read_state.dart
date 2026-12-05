import 'dart:convert';

import 'core.dart';

const maxSafeInteger = 9007199254740991;
bool _safe(dynamic value) =>
    value is int && value >= 0 && value <= maxSafeInteger;
BigInt? canonicalUint64(dynamic value) {
  if (value is! String || !RegExp(r'^(0|[1-9][0-9]*)$').hasMatch(value))
    return null;
  final n = BigInt.parse(value);
  return n <= (BigInt.one << 64) - BigInt.one ? n : null;
}

/// A message row's `seq` as it arrives on the wire: a JSON number on the
/// normal paths, a decimal string where the server leaked the raw int8 driver
/// value (Web `coerceWireMessageSeq`). Anything else is null.
BigInt? canonicalWireSeq(dynamic value) =>
    _safe(value) ? BigInt.from(value) : canonicalUint64(value);

class ReadStateLedger {
  final Map<String, Map<String, dynamic>> _accepted = {};
  final Map<String, int> _revokedAt = {};
  int _resetAt = 0;
  int generation = 0;
  final SyncCore core = SyncCore(
    domains: [
      SyncDomain(
        name: 'read_state',
        density: SyncDensity.sparse,
        initialState: () => null,
        fold: (_, event, _, _) => event,
        fromSnapshot: (s) => s.state,
        eventFingerprint: (e) => jsonEncode([
          e['serverId'],
          e['principalId'],
          e['scopeId'],
          e['maxReadSeq'],
          e['readStateVersion'],
        ]),
      ),
    ],
  );
  String key(String server, String principal, String scope) =>
      jsonEncode([server, principal, scope]);
  Map<String, dynamic>? state(String server, String principal, String scope) =>
      _accepted[key(server, principal, scope)];
  String consumeUpdate(
    dynamic payload, {
    required String serverId,
    required String principalId,
  }) {
    if (payload is! Map ||
        payload['serverId'] != serverId ||
        payload['scopeId'] is! String ||
        (payload['scopeId'] as String).isEmpty ||
        !_safe(payload['maxReadSeq']) ||
        !_safe(payload['readStateVersion']))
      return 'corrupt';
    final scope = payload['scopeId'] as String,
        id = key(serverId, principalId, scope);
    final old = _accepted[id];
    final fact = {
      'serverId': serverId,
      'principalId': principalId,
      'scopeId': scope,
      'maxReadSeq': payload['maxReadSeq'],
      'readStateVersion': payload['readStateVersion'],
    };
    core.ingestFrame(
      'read_state',
      SyncFrame(
        scopeId: id,
        seq: BigInt.from(payload['readStateVersion']),
        event: fact,
      ),
    );
    if (old != null && payload['readStateVersion'] <= old['readStateVersion'])
      return 'stale';
    _accepted[id] = {...fact, 'generation': ++generation};
    _revokedAt.remove(id);
    return 'accepted';
  }

  String consumeSnapshot(
    dynamic frontier, {
    required String serverId,
    required String principalId,
    required String scopeId,
    required int generationAtRequest,
    bool authoritativeAbsence = true,
  }) {
    final id = key(serverId, principalId, scopeId), old = _accepted[id];
    if (frontier is! Map || frontier['kind'] == 'corrupt') return 'corrupt';
    var fence = _resetAt;
    final revoked = _revokedAt[id];
    if (revoked != null && revoked > fence) fence = revoked;
    final acceptedGen = old?['generation'] as int?;
    if (acceptedGen != null && acceptedGen > fence) fence = acceptedGen;
    final superseded = fence > generationAtRequest;
    if (frontier['kind'] == 'absent') {
      if (superseded || old != null && !authoritativeAbsence) return 'stale';
      _accepted.remove(id);
      core.revokeScope('read_state', id);
      if (old != null) {
        generation++;
        _revokedAt[id] = generation;
      }
      return 'cleared';
    }
    if (frontier['kind'] != 'present' || !_safe(frontier['readStateVersion']))
      return 'corrupt';
    final seq = canonicalUint64(frontier['maxReadSeq']);
    if (seq == null || seq > BigInt.from(maxSafeInteger)) return 'corrupt';
    if (superseded ||
        old != null && frontier['readStateVersion'] <= old['readStateVersion'])
      return 'stale';
    return consumeUpdate(
      {
        'serverId': serverId,
        'scopeId': scopeId,
        'maxReadSeq': seq.toInt(),
        'readStateVersion': frontier['readStateVersion'],
      },
      serverId: serverId,
      principalId: principalId,
    );
  }

  List<Map<String, dynamic>> exportFor(String server, String principal) => [
    for (final fact in _accepted.values)
      if (fact['serverId'] == server && fact['principalId'] == principal)
        {
          for (final key in [
            'serverId',
            'principalId',
            'scopeId',
            'maxReadSeq',
            'readStateVersion',
          ])
            key: fact[key],
        },
  ];

  void restore(
    dynamic rows, {
    required String serverId,
    required String principalId,
  }) {
    if (rows is! List) return;
    for (final fact in rows) {
      if (fact is Map &&
          fact['serverId'] == serverId &&
          fact['principalId'] == principalId) {
        consumeUpdate(fact, serverId: serverId, principalId: principalId);
      }
    }
  }

  void revoke(String server, String principal, String scope) {
    final id = key(server, principal, scope);
    _accepted.remove(id);
    core.revokeScope('read_state', id);
    generation++;
    _revokedAt[id] = generation;
  }

  void reset() {
    for (final id in _accepted.keys) {
      core.revokeScope('read_state', id);
    }
    _accepted.clear();
    _revokedAt.clear();
    generation++;
    _resetAt = generation;
  }

  String? _serverId, _principalId;

  /// The session's identity is now [serverId] and [principalId]. Every cursor
  /// this ledger holds belongs to the identity it held before, so a change
  /// drops them and fences the snapshots already in flight ([reset]). Both
  /// absent is a sign-out.
  ///
  /// The same identity keeps them, as [MessageLedger.switchServer] keeps its
  /// windows for the same server. A cursor for (serverId, principalId, scope)
  /// is still that scope's cursor; dropping it on a selection that selects
  /// what is already selected would make an already-read message count again
  /// until the persisted frontiers are read back, and the socket does not
  /// pause for that.
  void switchIdentity({String? serverId, String? principalId}) {
    if (_serverId == serverId && _principalId == principalId) return;
    _serverId = serverId;
    _principalId = principalId;
    reset();
  }
}
