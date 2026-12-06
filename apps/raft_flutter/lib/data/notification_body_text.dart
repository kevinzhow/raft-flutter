// Source: packages/shared/src/quoteReply.ts (extractQuoteReplyPreviewText)
// and packages/web/src/utils/messageCardFallbackText.ts at 8a89bcc6d014.
//
// A server notification's body as a person reads it: a card's acting buttons
// as their labels only, and a quote reply's `> excerpt\n> msg=<id>` structure
// reduced to the reply's own text (or the quoted excerpt when there is none).
// Web applies both to every `notification:desktop` body
// (serverNotificationStream.ts adaptServerNotification).

/// What follows an acting button's label in a card's text fallback (shared
/// messageCard.ts cardButtonRun, MESSAGE_CARD_ACTING_BUTTON_DISABLED_REASON).
const _stored = ' (disabled: Update Raft to use this button)';
const _mark = ' (disabled';

/// A fallback cut at its length limit ends in "…": one that ends inside the
/// wording keeps only its start.
final _cut = RegExp(
  '(?:${[for (var i = 0; i < _stored.length - _mark.length; i++) RegExp.escape(_stored.substring(0, _stored.length - 1 - i))].join('|')})(?=…)',
);

/// [text] with every acting button as its label only (Web
/// messageCardFallbackText).
String messageCardFallbackText(String text) {
  if (!text.contains(_mark)) return text;
  return text.split(_stored).join().replaceAll(_cut, '');
}

/// The body a desktop notification shows (Web adaptServerNotification).
String notificationBodyText(String body) =>
    extractQuoteReplyPreviewText(messageCardFallbackText(body));

final _sameConversationRef = RegExp(
  r'(?:^|\n)\s{0,3}>\s*msg=[0-9a-f]{8}(?:-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?\s*(?:\r?\n|$)',
  caseSensitive: false,
);
final _quoteRefLine = RegExp(
  r'^msg=([0-9a-f]{8}|[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})$',
  caseSensitive: false,
);
final _truncatedQuoteRefLine = RegExp(
  r'^msg=(?:[0-9a-f]{0,8}|[0-9a-f]{8}-[0-9a-f-]{0,28})…$',
  caseSensitive: false,
);
final _collapsedQuoteRefToken = RegExp(
  r'\s+>\s*msg=(?:[0-9a-f]{8}(?:-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?|(?:[0-9a-f]{0,8}|[0-9a-f]{8}-[0-9a-f-]{0,28})…)(?=\s|$)',
  caseSensitive: false,
);
final _blockquoteLine = RegExp(r'^\s{0,3}> ?(.*)$');
final _fenceOpen = RegExp(r'^\s{0,3}(`{3,}|~{3,})');
final _fenceClose = RegExp(r'^\s{0,3}(`{3,}|~{3,})\s*$');
final _lineBreak = RegExp(r'\r?\n');
final _whitespace = RegExp(r'\s+');
final _edgeNewlines = RegExp(r'^\n+|\n+$');
final _quoteLead = RegExp(r'^\s*>');
final _quoteLeadSpace = RegExp(r'^\s*>\s*');
final _innerQuoteMarker = RegExp(r'\s+>\s+');

bool _hasSameConversationQuoteRef(String content) =>
    content.contains('msg=') &&
    content.contains('>') &&
    _sameConversationRef.hasMatch(content);

/// A line-by-line fenced-code tracker: lines inside a fence are never quotes.
class _Fence {
  String? _char;
  int _length = 0;
  bool get open => _char != null;

  /// Feeds a line inside an open fence: a run of at least its length of its
  /// character, alone on the line, closes it.
  void feedInside(String line) {
    final marker = _fenceClose.firstMatch(line)?[1];
    if (marker != null && marker[0] == _char && marker.length >= _length) {
      _char = null;
      _length = 0;
    }
  }

  /// Feeds a line outside a fence: opens one on a fence marker.
  void feedOutside(String line) {
    final open = _fenceOpen.firstMatch(line);
    if (open == null) return;
    final marker = open[1]!;
    // Backtick info strings cannot contain backticks (CommonMark).
    if (marker[0] == '~' || !line.substring(open.end).contains('`')) {
      _char = marker[0];
      _length = marker.length;
    }
  }
}

/// The text and same-conversation quote excerpts of [content] in order (Web
/// parseMessageQuoteSegments, only what the preview reads).
({List<String> texts, List<String> excerpts}) _segments(String content) {
  final texts = <String>[], excerpts = <String>[];
  var textLines = <String>[], quoteRaw = <String>[], quoteInner = <String>[];
  final fence = _Fence();

  void flushText() {
    if (textLines.isEmpty) return;
    final joined = textLines.join('\n');
    if (joined.trim().isNotEmpty) {
      texts.add(joined.replaceAll(_edgeNewlines, ''));
    }
    textLines = [];
  }

  void flushQuote() {
    if (quoteRaw.isEmpty) return;
    var last = quoteInner.length - 1;
    while (last >= 0 && quoteInner[last].trim().isEmpty) {
      last--;
    }
    final ref = last >= 0
        ? _quoteRefLine.firstMatch(quoteInner[last].trim())
        : null;
    if (ref != null && last > 0) {
      var end = last - 1;
      while (end >= 0 && quoteInner[end].trim().isEmpty) {
        end--;
      }
      var start = 0;
      while (start <= end && quoteInner[start].trim().isEmpty) {
        start++;
      }
      if (start <= end) {
        flushText();
        excerpts.add(quoteInner.sublist(start, end + 1).join('\n'));
        quoteRaw = [];
        quoteInner = [];
        return;
      }
    }
    // Not a same-conversation quote block: verbatim inside the text.
    textLines.addAll(quoteRaw);
    quoteRaw = [];
    quoteInner = [];
  }

  for (final line in content.split(_lineBreak)) {
    if (fence.open) {
      textLines.add(line);
      fence.feedInside(line);
      continue;
    }
    final quote = _blockquoteLine.firstMatch(line);
    if (quote != null) {
      quoteRaw.add(line);
      quoteInner.add(quote[1]!);
      continue;
    }
    flushQuote();
    fence.feedOutside(line);
    textLines.add(line);
  }
  flushQuote();
  flushText();
  return (texts: texts, excerpts: excerpts);
}

/// A trailing quote block whose ref line was cut short (`> msg=1a2b…`): the
/// text before it, or the excerpt with an ellipsis when there is none (Web
/// stripTrailingTruncatedQuoteBlock, mode "extract").
String _stripTrailingTruncatedQuoteBlock(String content) {
  if (!content.contains('…') ||
      !content.contains('msg=') ||
      !content.contains('>')) {
    return content;
  }
  final lines = content.split(_lineBreak);
  var last = lines.length - 1;
  while (last >= 0 && lines[last].trim().isEmpty) {
    last--;
  }
  if (last < 1) return content;
  final lastQuote = _blockquoteLine.firstMatch(lines[last]);
  if (lastQuote == null ||
      !_truncatedQuoteRefLine.hasMatch(lastQuote[1]!.trim())) {
    return content;
  }
  final fence = _Fence();
  for (var i = 0; i <= last; i++) {
    if (fence.open) {
      fence.feedInside(lines[i]);
    } else if (!_blockquoteLine.hasMatch(lines[i])) {
      fence.feedOutside(lines[i]);
    }
  }
  if (fence.open) return content;
  var runStart = last - 1;
  while (runStart >= 0 && _blockquoteLine.hasMatch(lines[runStart])) {
    runStart--;
  }
  runStart++;
  final excerpt = [
    for (var i = runStart; i < last; i++)
      if (_blockquoteLine.firstMatch(lines[i]) case final m?) m[1]!,
  ];
  while (excerpt.isNotEmpty && excerpt.first.trim().isEmpty) {
    excerpt.removeAt(0);
  }
  while (excerpt.isNotEmpty && excerpt.last.trim().isEmpty) {
    excerpt.removeLast();
  }
  if (excerpt.isEmpty) return content;
  final before = lines.sublist(0, runStart).join('\n').trim();
  if (before.isNotEmpty) return before;
  final raw = excerpt.join('\n');
  return raw.endsWith('…') ? raw : '${raw.trimRight()}…';
}

String _stripInlineCollapsedQuoteRefs(String text) {
  final result = StringBuffer();
  var lastIndex = 0;
  for (final match in _collapsedQuoteRefToken.allMatches(text)) {
    final before = text.substring(lastIndex, match.start);
    result.write(match[0]!.endsWith('…') ? '${before.trimRight()}…' : before);
    lastIndex = match.end;
  }
  if (lastIndex == 0) return text;
  result.write(text.substring(lastIndex));
  return result.toString().replaceAll(_whitespace, ' ').trim();
}

/// A single-line collapsed preview (`> excerpt > msg=<id> reply`): the reply,
/// or the excerpts when there is none (Web cleanCollapsedSingleLineQuoteRefs,
/// mode "extract").
String _cleanCollapsedSingleLineQuoteRefs(String content) {
  if (!_quoteLead.hasMatch(content)) {
    return _stripInlineCollapsedQuoteRefs(content);
  }
  var cursor = 0;
  final excerpts = <String>[];
  var lastEndedWithEllipsis = false;
  while (cursor < content.length) {
    final lead = _quoteLeadSpace.firstMatch(content.substring(cursor));
    if (lead == null) break;
    final afterLead = cursor + lead.end;
    final ref = _collapsedQuoteRefToken
        .allMatches(content, afterLead)
        .firstOrNull;
    if (ref == null) break;
    final excerpt = content
        .substring(afterLead, ref.start)
        .replaceAll(_innerQuoteMarker, ' ')
        .trim();
    if (excerpt.isEmpty) break;
    excerpts.add(excerpt);
    lastEndedWithEllipsis = ref[0]!.endsWith('…');
    cursor = ref.end;
  }
  if (excerpts.isEmpty) return _stripInlineCollapsedQuoteRefs(content);
  final rest = _stripInlineCollapsedQuoteRefs(content.substring(cursor).trim());
  if (rest.isNotEmpty) return rest;
  final fallback = excerpts.join(' ');
  return lastEndedWithEllipsis && !fallback.endsWith('…')
      ? '${fallback.trimRight()}…'
      : fallback;
}

/// The plain preview of a quote reply: the reply's own text, or the quoted
/// excerpts when it has none (Web extractQuoteReplyPreviewText). Plain
/// blockquotes and fenced code stay as they are.
String extractQuoteReplyPreviewText(String content) {
  if (!content.contains('msg=') || !content.contains('>')) return content;
  if (_hasSameConversationQuoteRef(content)) {
    final (:texts, :excerpts) = _segments(content);
    if (excerpts.isEmpty) return _stripTrailingTruncatedQuoteBlock(content);
    final own = [
      for (final text in texts)
        if (_stripTrailingTruncatedQuoteBlock(text).trim() case final t
            when t.isNotEmpty)
          t,
    ];
    if (own.isNotEmpty) return own.join('\n\n');
    final quoted = [
      for (final e in excerpts)
        if (e.trim().isNotEmpty) e.trim(),
    ];
    return quoted.isNotEmpty ? quoted.join('\n\n') : content;
  }
  if (content.contains('\n') || content.contains('\r')) {
    return _stripTrailingTruncatedQuoteBlock(content);
  }
  return _cleanCollapsedSingleLineQuoteRefs(content);
}
