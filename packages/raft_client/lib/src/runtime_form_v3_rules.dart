const _supportedKeywords = {
  'const',
  'enum',
  'pattern',
  'not',
  'anyOf',
  'allOf',
  'properties',
};

bool isSupportedRuntimeFormV3Schema(Object? schema) {
  if (schema is! Map) return false;
  for (final MapEntry(:key, value: op) in schema.entries) {
    if (!_supportedKeywords.contains(key)) return false;
    final ok = switch (key) {
      'enum' => op is List,
      'pattern' => op is String && isPortableRuntimeFormV3Pattern(op),
      'not' => isSupportedRuntimeFormV3Schema(op),
      'anyOf' || 'allOf' =>
        op is List && op.isNotEmpty && op.every(isSupportedRuntimeFormV3Schema),
      'properties' =>
        op is Map && op.values.every(isSupportedRuntimeFormV3Schema),
      _ => true,
    };
    if (!ok) return false;
  }
  return true;
}

const _syntaxCharacters = {
  '^',
  r'$',
  r'\',
  '.',
  '*',
  '+',
  '?',
  '(',
  ')',
  '[',
  ']',
  '{',
  '}',
  '|',
  '/',
};

bool isPortableRuntimeFormV3Pattern(String pattern) {
  final chars = pattern.runes.map(String.fromCharCode).toList();
  var i = 0, depth = 0, quantifiable = false;

  String? escaped(bool inClass) {
    final next = i + 1 < chars.length ? chars[i + 1] : null;
    if (next == null ||
        !(_syntaxCharacters.contains(next) || (inClass && next == '-'))) {
      return null;
    }
    i += 2;
    return next;
  }

  ({int code, bool dash})? classAtom() {
    final ch = i < chars.length ? chars[i] : null;
    if (ch == null || ch == '[' || ch == ']') return null;
    if (ch == r'\') {
      final lit = escaped(true);
      return lit == null ? null : (code: lit.runes.first, dash: false);
    }
    if (ch == '&' && i + 1 < chars.length && chars[i + 1] == '&') return null;
    i += 1;
    return (code: ch.runes.first, dash: ch == '-');
  }

  bool characterClass() {
    i += 1;
    if (i < chars.length && chars[i] == '^') i += 1;
    var first = true;
    while (true) {
      if (i >= chars.length) return false;
      if (chars[i] == ']') break;
      final start = classAtom();
      if (start == null) return false;
      final more = i < chars.length ? chars[i] : null;
      if (start.dash) {
        if (!first && more != ']') return false;
      } else if (more == '-' &&
          (i + 1 < chars.length ? chars[i + 1] : null) != ']') {
        i += 1;
        final end = classAtom();
        if (end == null || end.dash || end.code < start.code) return false;
      }
      first = false;
    }
    if (first) return false;
    i += 1;
    return true;
  }

  bool braceQuantifier() {
    final m = RegExp(r'^\{(\d+)(,(\d*))?\}')
        .firstMatch(chars.sublist(i).join());
    if (m == null) return false;
    final upper = m.group(3);
    if (upper != null &&
        upper.isNotEmpty &&
        int.parse(upper) < int.parse(m.group(1)!)) {
      return false;
    }
    i += m.group(0)!.length;
    return true;
  }

  while (i < chars.length) {
    final ch = chars[i];
    switch (ch) {
      case '^' || r'$' || '|':
        i += 1;
        quantifiable = false;
      case '(':
        if (i + 1 < chars.length && chars[i + 1] == '?') return false;
        i += 1;
        depth += 1;
        quantifiable = false;
      case ')':
        if (depth == 0) return false;
        i += 1;
        depth -= 1;
        quantifiable = true;
      case '*' || '+' || '?' || '{':
        if (!quantifiable) return false;
        if (ch == '{') {
          if (!braceQuantifier()) return false;
        } else {
          i += 1;
        }
        quantifiable = false;
      case '[':
        if (!characterClass()) return false;
        quantifiable = true;
      case ']' || '}':
        return false;
      case r'\':
        if (escaped(false) == null) return false;
        quantifiable = true;
      default:
        i += 1;
        quantifiable = true;
    }
  }
  if (depth != 0) return false;
  try {
    RegExp(pattern, unicode: true);
    return true;
  } on FormatException {
    return false;
  }
}

bool _sameJson(Object? a, Object? b) {
  if (a is List || b is List) {
    if (a is! List || b is! List || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_sameJson(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map || b is Map) {
    return a is Map &&
        b is Map &&
        a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _sameJson(a[k], b[k]));
  }
  return a == b;
}

bool evaluateRuntimeFormV3Schema(Map<dynamic, dynamic> schema, Object? value) {
  final subject = value ?? '';
  for (final MapEntry(:key, value: op) in schema.entries) {
    final ok = switch (key) {
      'const' => _sameJson(subject, op),
      'enum' => (op as List).any((c) => _sameJson(subject, c)),
      'pattern' =>
        subject is String &&
            RegExp(op as String, unicode: true).hasMatch(subject),
      'not' => !evaluateRuntimeFormV3Schema(op as Map, subject),
      'anyOf' => (op as List).any(
        (item) => evaluateRuntimeFormV3Schema(item as Map, subject),
      ),
      'allOf' => (op as List).every(
        (item) => evaluateRuntimeFormV3Schema(item as Map, subject),
      ),
      'properties' => () {
        final rec = subject is Map ? subject : const {};
        return (op as Map).entries.every(
          (sub) => evaluateRuntimeFormV3Schema(sub.value as Map, rec[sub.key]),
        );
      }(),
      _ => false,
    };
    if (!ok) return false;
  }
  return true;
}

({String? key})? runtimeFormV3ScopeKey(Object? scope) {
  if (scope == '#') return (key: null);
  const prefix = '#/properties/';
  if (scope is! String || !scope.startsWith(prefix)) return null;
  final key = scope.substring(prefix.length);
  return key.isEmpty || key.contains('/') ? null : (key: key);
}

class RuntimeFormV3Condition {
  const RuntimeFormV3Condition(this.key, this.schema);
  final String? key;
  final Map<String, dynamic> schema;
  bool evaluate(Map<String, dynamic> values) =>
      evaluateRuntimeFormV3Schema(schema, key == null ? values : values[key]);
}
