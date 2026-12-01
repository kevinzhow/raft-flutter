import 'source_time_formatter.dart' show sourceTimeNow;

final _trialStart = DateTime.utc(2026, 4, 18);
final _trialEnd = DateTime.utc(2026, 6, 23, 12);

({String plan, int days}) planHistoryLimit(String? plan, {DateTime? now}) {
  final id = switch (plan) {
    'founder' || 'partner' || 'pro' => plan!,
    _ => 'free',
  };
  final name = '${id[0].toUpperCase()}${id.substring(1)}';
  if (id != 'free') return (plan: name, days: -1);
  final at = (now ?? sourceTimeNow()).toUtc();
  final trial = !at.isBefore(_trialStart) && at.isBefore(_trialEnd);
  return (plan: name, days: trial ? -1 : 30);
}
