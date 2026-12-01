import 'dart:ui' show Color, Offset;

import 'color_value.dart';

class RaftShadowSpec {
  const RaftShadowSpec({
    required this.offset,
    required this.blur,
    required this.spread,
    required this.color,
    this.inset = false,
  });

  final Offset offset;
  final double blur;
  final double spread;
  final Color color;
  final bool inset;

  @override
  String toString() =>
      '${inset ? 'inset ' : ''}${_px(offset.dx)} ${_px(offset.dy)} '
      '${_px(blur)} ${_px(spread)} ${color.toARGB32().toRadixString(16)}';

  static String _px(double value) =>
      '${value == value.roundToDouble() ? value.round() : value}px';

  @override
  bool operator ==(Object other) =>
      other is RaftShadowSpec &&
      other.offset == offset &&
      other.blur == blur &&
      other.spread == spread &&
      other.color == color &&
      other.inset == inset;

  @override
  int get hashCode => Object.hash(offset, blur, spread, color, inset);
}

List<RaftShadowSpec> parseShadowList(Object? value, {required String where}) {
  if (value == null) return const [];
  if (value is! String) {
    throw FormatException('$where: a shadow is CSS text or "none"', value);
  }
  final text = value.trim();
  if (text.isEmpty || text.toLowerCase() == 'none') return const [];
  return [
    for (final layer in _splitLayers(text)) _parseLayer(layer, where: where),
  ];
}

List<String> _splitLayers(String text) {
  final out = <String>[];
  var depth = 0;
  final buffer = StringBuffer();
  for (final rune in text.runes) {
    final char = String.fromCharCode(rune);
    if (char == '(') depth++;
    if (char == ')') depth--;
    if (char == ',' && depth == 0) {
      out.add(buffer.toString().trim());
      buffer.clear();
      continue;
    }
    buffer.write(char);
  }
  final last = buffer.toString().trim();
  if (last.isNotEmpty) out.add(last);
  return out;
}

RaftShadowSpec _parseLayer(String layer, {required String where}) {
  var text = layer.trim();
  var inset = false;
  if (text.toLowerCase().startsWith('inset ')) {
    inset = true;
    text = text.substring(6).trim();
  }
  final colourStart = RegExp(r'(#|rgb\(|rgba\(|oklch\(|hsl\()')
      .firstMatch(text);
  if (colourStart == null) {
    throw FormatException(
      '$where: shadow layer "${layer.trim()}" has no colour',
      layer,
    );
  }
  final lengths = text.substring(0, colourStart.start).trim();
  final colourText = text.substring(colourStart.start).trim();
  final color = parseThemeColor(colourText, where: '$where shadow colour');
  final numbers = RegExp(r'[-+]?[0-9]*\.?[0-9]+')
      .allMatches(lengths)
      .map((m) => double.parse(m.group(0)!))
      .toList();
  if (numbers.length < 2) {
    throw FormatException('$where: shadow layer needs x and y offsets', layer);
  }
  return RaftShadowSpec(
    offset: Offset(numbers[0], numbers[1]),
    blur: numbers.length > 2 ? numbers[2] : 0,
    spread: numbers.length > 3 ? numbers[3] : 0,
    color: color,
    inset: inset,
  );
}
