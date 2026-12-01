class SosResumeResult {
  SosResumeResult._(this.missed);

  final List<({String agentId, String? reason})> missed;

  List<String> get retryAgentIds => [for (final m in missed) m.agentId];

  int get starting => missed.where((m) => m.reason == 'start_in_flight').length;

  int get failed => missed.length - starting;

  factory SosResumeResult.parse(Object? value) {
    final rows = value is Map ? value['results'] : null;
    return SosResumeResult._([
      for (final row in rows is List ? rows : const [])
        if (row is Map && !_truthy(row['ok']) && row['agentId'] is String)
          (
            agentId: row['agentId'] as String,
            reason: row['reason'] is String ? row['reason'] as String : null,
          ),
    ]);
  }

  static bool _truthy(Object? v) =>
      v != null && v != false && v != 0 && v != '' && v != 0.0;
}
