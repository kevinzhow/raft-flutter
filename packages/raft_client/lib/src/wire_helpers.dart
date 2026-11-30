Map<String, dynamic>? asMap(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;
Map<String, dynamic> mapOf(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : {};
List<Map<String, dynamic>> mapList(Object? v) =>
    v is List ? [for (final r in v) ?asMap(r)] : const [];
String? str(Object? v) => v is String ? v : null;
String? nonEmpty(Object? v) => v is String && v.isNotEmpty ? v : null;
String textOf(Object? v) => v is String ? v : '';
bool? flagOf(Object? v) => v is bool ? v : null;
int? intOf(Object? v) => switch (v) {
  final int n => n,
  final double d when d.isFinite && d == d.roundToDouble() => d.toInt(),
  _ => null,
};
DateTime? isoTime(Object? v) => v is String ? DateTime.tryParse(v) : null;
DateTime? epochMs(Object? v) {
  final ms = intOf(v);
  return ms == null
      ? null
      : DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
}

List<String> strList(Object? v) =>
    v is List ? v.whereType<String>().toList() : [];
List<String>? strListOrNull(Object? v) =>
    v is List ? [for (final x in v) ?str(x)] : null;
String? oneOf(Object? v, Set<String> known) =>
    v is String && known.contains(v) ? v : null;
List<T> parseList<T>(Object? v, T? Function(Object?) parse) => [
  if (v is List)
    for (final e in v) ?parse(e),
];
T? byWire<T>(List<T> values, String Function(T) wire, Object? v) {
  for (final x in values) {
    if (wire(x) == v) return x;
  }
  return null;
}
