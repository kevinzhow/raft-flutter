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
int countOf(Object? v) => v is num ? v.toInt() : 0;
DateTime? isoTime(Object? v) => v is String ? DateTime.tryParse(v) : null;
String? validIso(Object? v) =>
    v is String && v.isNotEmpty && DateTime.tryParse(v) != null ? v : null;
DateTime? epochMs(Object? v) => switch (intOf(v)) {
  final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
  null => null,
};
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

Map<String, dynamic> pickKeys(Object? v, Set<String> keys) => v is Map
    ? {
        for (final k in keys)
          if (v.containsKey(k)) k: v[k],
      }
    : {};
