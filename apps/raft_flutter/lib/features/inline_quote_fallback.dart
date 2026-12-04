final _quoteReference = RegExp(
  r'^msg=([0-9a-f]{8}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$',
  caseSensitive: false,
);
final _quoteReferenceLine = RegExp(
  r'(?:^|\n)\s{0,3}>\s*msg=[0-9a-f]{8}(?:-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?\s*(?:\r?\n|$)',
  caseSensitive: false,
);
final _blockquote = RegExp(r'^\s{0,3}> ?(.*)$');
final _openingFence = RegExp(r'^\s{0,3}(`{3,}|~{3,})');
final _closingFence = RegExp(r'^\s{0,3}(`{3,}|~{3,})\s*$');
final _lineBreak = RegExp(r'\r?\n');
final _surroundingBlankLines = RegExp(r'^\n+|\n+$');

/// Web 1.45 QuoteReplyBlocks fallback. Show the quoted prose as Markdown
/// without its reference suffix. Keep the original message for wire use.
String inlineQuoteFallbackMarkdown(String content) {
  if (!content.contains('msg=') || !_quoteReferenceLine.hasMatch(content)) {
    return content;
  }

  final parts = <String>[];
  final prose = <String>[];
  final quote = <({String raw, String inner})>[];
  String? openFence;
  var foundQuote = false;

  void flushProse() {
    final text = prose.join('\n');
    if (text.trim().isNotEmpty) {
      parts.add(text.replaceAll(_surroundingBlankLines, ''));
    }
    prose.clear();
  }

  void flushQuote() {
    if (quote.isEmpty) return;
    final first = quote.indexWhere((line) => line.inner.trim().isNotEmpty);
    final last = quote.lastIndexWhere((line) => line.inner.trim().isNotEmpty);
    if (first >= 0 &&
        last > first &&
        _quoteReference.hasMatch(quote[last].inner.trim())) {
      flushProse();
      var excerptEnd = last;
      while (quote[excerptEnd - 1].inner.trim().isEmpty) {
        excerptEnd -= 1;
      }
      parts.add(
        quote
            .getRange(first, excerptEnd)
            .map((line) => line.inner.isEmpty ? '>' : '> ${line.inner}')
            .join('\n'),
      );
      foundQuote = true;
    } else {
      prose.addAll(quote.map((line) => line.raw));
    }
    quote.clear();
  }

  for (final line in content.split(_lineBreak)) {
    if (openFence != null) {
      prose.add(line);
      final marker = _closingFence.firstMatch(line)?.group(1);
      if (marker != null &&
          marker[0] == openFence[0] &&
          marker.length >= openFence.length) {
        openFence = null;
      }
      continue;
    }
    final quoted = _blockquote.firstMatch(line);
    if (quoted != null) {
      quote.add((raw: line, inner: quoted.group(1)!));
      continue;
    }
    flushQuote();
    final fence = _openingFence.firstMatch(line);
    if (fence != null) {
      final marker = fence.group(1)!;
      if (marker[0] == '~' || !line.substring(fence.end).contains('`')) {
        openFence = marker;
      }
    }
    prose.add(line);
  }

  flushQuote();
  if (!foundQuote) return content;
  flushProse();
  return parts.join('\n\n');
}
