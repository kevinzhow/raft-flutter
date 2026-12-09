/// Inline message quotes share one Markdown format across rendering, drafts,
/// and sends. This library does not depend on Flutter or message stores.
library;

const _referenceIdPattern =
    r'[0-9a-f]{8}(?:-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12})?';
final _quoteId = RegExp('^$_referenceIdPattern\$', caseSensitive: false);
final _quoteReference = RegExp(
  '^msg=($_referenceIdPattern)\$',
  caseSensitive: false,
);
final _quoteReferenceLine = RegExp(
  r'(?:^|\n)\s{0,3}>\s*msg='
  '$_referenceIdPattern'
  r'\s*(?:\r?\n|$)',
  caseSensitive: false,
);
final _blockquote = RegExp(r'^\s{0,3}> ?(.*)$');
final _openingFence = RegExp(r'^\s{0,3}(`{3,}|~{3,})');
final _closingFence = RegExp(r'^\s{0,3}(`{3,}|~{3,})\s*$');
final _lineBreak = RegExp(r'\r?\n');
final _surroundingBlankLines = RegExp(r'^\n+|\n+$');
final _newlines = RegExp(r'\r\n?');
final _selectionWhitespace = RegExp(r'\s+');
final _trailingHorizontalSpace = RegExp(r'[ \t]+$');
final _leadingNewlines = RegExp(r'^\n+');

/// The lowercase wire prefix of a full UUID or an eight-digit hex reference.
String? raftQuoteShortId(String messageId) {
  final id = messageId.trim();
  return _quoteId.hasMatch(id) ? id.substring(0, 8).toLowerCase() : null;
}

sealed class RaftQuotePart {
  const RaftQuotePart();
}

final class RaftQuoteText extends RaftQuotePart {
  const RaftQuoteText(this.text);
  final String text;
}

/// Quote identity and excerpt as carried by a draft or newly quoted message.
final class RaftQuoteReference extends RaftQuotePart {
  const RaftQuoteReference(this.messageId, this.excerpt) : _rawMarkdown = null;

  const RaftQuoteReference._parsed(
    this.messageId,
    this.excerpt,
    this._rawMarkdown,
  );

  final String messageId;
  final String excerpt;
  final String? _rawMarkdown;
}

enum RaftQuoteInsertion { inserted, duplicate, limit }

/// An ordered draft. A trailing text part always provides a place to reply.
final class RaftQuoteDraft {
  RaftQuoteDraft._(Iterable<RaftQuotePart> parts)
    : parts = List.unmodifiable(parts);

  factory RaftQuoteDraft.text(String text) =>
      RaftQuoteDraft._([RaftQuoteText(text)]);

  factory RaftQuoteDraft.parse(String draft) {
    final parts = _parseStructuredQuotes(draft);
    if (parts == null) return RaftQuoteDraft.text(draft);
    if (parts.last is RaftQuoteReference) parts.add(const RaftQuoteText(''));
    return RaftQuoteDraft._(parts);
  }

  static const maxQuotes = 10;

  final List<RaftQuotePart> parts;

  int get quoteCount => parts.whereType<RaftQuoteReference>().length;
  bool get hasReplyText => parts.whereType<RaftQuoteText>().any(
    (part) => part.text.trim().isNotEmpty,
  );

  /// Preserve plain drafts verbatim. For structured drafts, put a blank line
  /// between each nonempty text or quote block.
  String serialize() {
    if (parts case [RaftQuoteText(:final text)]) return text;
    return [
      for (final part in parts)
        switch (part) {
          RaftQuoteText(:final text) => text.trim(),
          RaftQuoteReference(:final messageId, :final excerpt) =>
            '${_canonicalExcerpt(excerpt)}\n> msg=${raftQuoteShortId(messageId)!}',
        },
    ].where((part) => part.isNotEmpty).join('\n\n');
  }

  RaftQuoteDraft replaceText(int partIndex, String text) {
    final part = parts[partIndex];
    if (part is! RaftQuoteText) {
      throw ArgumentError.value(partIndex, 'partIndex', 'Must point to text');
    }
    if (part.text == text) return this;
    final next = parts.toList();
    next[partIndex] = RaftQuoteText(text);
    return RaftQuoteDraft._(next);
  }

  /// Split the active text part at a UTF-16 caret. If there is no active part,
  /// use the trailing text part. An insertion focuses the text below the quote.
  /// A duplicate returns the duplicate quote index. At the limit, the current
  /// text part and caret are returned.
  ({RaftQuoteDraft draft, RaftQuoteInsertion status, int partIndex, int offset})
  insertQuote(RaftQuoteReference quote, {int? partIndex, int? offset}) {
    final shortId = raftQuoteShortId(quote.messageId);
    if (shortId == null || quote.excerpt.trim().isEmpty) {
      throw ArgumentError('A quote needs a valid message ID and an excerpt');
    }
    final excerpt = _excerptKey(quote.excerpt);
    final duplicate = parts.indexWhere(
      (part) =>
          part is RaftQuoteReference &&
          raftQuoteShortId(part.messageId) == shortId &&
          _excerptKey(part.excerpt) == excerpt,
    );
    if (duplicate >= 0) {
      return (
        draft: this,
        status: RaftQuoteInsertion.duplicate,
        partIndex: duplicate,
        offset: 0,
      );
    }
    final index =
        partIndex != null &&
            partIndex >= 0 &&
            partIndex < parts.length &&
            parts[partIndex] is RaftQuoteText
        ? partIndex
        : parts.length - 1;
    final text = (parts[index] as RaftQuoteText).text;
    final split = _safeCaret(text, offset ?? text.length);
    if (quoteCount >= maxQuotes) {
      return (
        draft: this,
        status: RaftQuoteInsertion.limit,
        partIndex: index,
        offset: split,
      );
    }

    final before = text
        .substring(0, split)
        .replaceFirst(_trailingHorizontalSpace, '');
    final after = text.substring(split).replaceFirst(_leadingNewlines, '');
    final next = parts.toList();
    next.replaceRange(index, index + 1, [
      if (before.isNotEmpty) RaftQuoteText(before),
      quote,
      RaftQuoteText(after),
    ]);
    return (
      draft: RaftQuoteDraft._(next),
      status: RaftQuoteInsertion.inserted,
      partIndex: index + (before.isEmpty ? 1 : 2),
      offset: 0,
    );
  }

  /// Open an empty reply field between two adjacent quotes.
  RaftQuoteDraft insertReplyBetweenQuotes(int partIndex) {
    if (parts[partIndex] is! RaftQuoteReference ||
        parts[partIndex + 1] is! RaftQuoteReference) {
      throw ArgumentError.value(partIndex, 'partIndex', 'Must separate quotes');
    }
    return RaftQuoteDraft._(
      parts.toList()..insert(partIndex + 1, const RaftQuoteText('')),
    );
  }

  /// Open an empty intro when the draft begins with a quote.
  RaftQuoteDraft insertIntro() => parts.first is RaftQuoteReference
      ? RaftQuoteDraft._([const RaftQuoteText(''), ...parts])
      : this;

  int? adjacentTextPart(int partIndex, {required bool forward}) {
    final step = forward ? 1 : -1;
    for (
      var index = partIndex + step;
      index >= 0 && index < parts.length;
      index += step
    ) {
      if (parts[index] is RaftQuoteText) return index;
    }
    return null;
  }

  /// Collapse an empty field while keeping its surrounding quotes. Prefer the
  /// previous text field's end, then the next field's start.
  ({RaftQuoteDraft draft, int partIndex, int offset}) collapseEmptyText(
    int partIndex,
  ) {
    final part = parts[partIndex];
    if (partIndex == parts.length - 1 ||
        part is! RaftQuoteText ||
        part.text.isNotEmpty) {
      throw ArgumentError.value(partIndex, 'partIndex', 'Must be an empty gap');
    }
    final previous = adjacentTextPart(partIndex, forward: false);
    return (
      draft: RaftQuoteDraft._(parts.toList()..removeAt(partIndex)),
      partIndex: previous ?? adjacentTextPart(partIndex, forward: true)! - 1,
      offset: previous == null
          ? 0
          : (parts[previous] as RaftQuoteText).text.length,
    );
  }

  /// Remove a quote and join neighboring text parts. The caret returns to
  /// their seam or another surviving text part.
  ({RaftQuoteDraft draft, int partIndex, int offset}) removeQuote(
    int partIndex,
  ) {
    if (parts[partIndex] is! RaftQuoteReference) {
      throw ArgumentError.value(
        partIndex,
        'partIndex',
        'Must point to a quote',
      );
    }
    final before = partIndex > 0 ? parts[partIndex - 1] : null;
    final after = parts[partIndex + 1];
    final next = parts.toList();
    if (before is RaftQuoteText && after is RaftQuoteText) {
      final separator = before.text.isNotEmpty && after.text.isNotEmpty
          ? '\n'
          : '';
      next.replaceRange(partIndex - 1, partIndex + 2, [
        RaftQuoteText('${before.text}$separator${after.text}'),
      ]);
    } else {
      next.removeAt(partIndex);
    }
    final focusIndex = before is RaftQuoteText
        ? partIndex - 1
        : after is RaftQuoteText
        ? partIndex
        : next.indexWhere((part) => part is RaftQuoteText);
    return (
      draft: RaftQuoteDraft._(next),
      partIndex: focusIndex,
      offset: before is RaftQuoteText ? before.text.length : 0,
    );
  }
}

/// The loaded source distinguishes a selected excerpt from a whole quote.
bool raftQuoteIsExcerpt(String source, String excerpt) =>
    _excerptKey(raftWholeMessageQuoteExcerpt(source).excerpt) !=
    _excerptKey(excerpt);

String _excerptKey(String excerpt) =>
    excerpt.replaceAll(_selectionWhitespace, ' ').trim().toLowerCase();

String _canonicalExcerpt(String excerpt) => _plainBlockquote(
  excerpt
      .replaceAll(_newlines, '\n')
      .trim()
      .split('\n')
      .map((line) => line.trim())
      .join('\n'),
);

String _plainBlockquote(String excerpt) => excerpt
    .split('\n')
    .map((line) => line.isEmpty ? '>' : '> $line')
    .join('\n');

bool _highSurrogate(int unit) => unit >= 0xd800 && unit <= 0xdbff;

int _safeCaret(String text, int offset) {
  final clamped = offset.clamp(0, text.length);
  if (clamped > 0 &&
      clamped < text.length &&
      _highSurrogate(text.codeUnitAt(clamped - 1))) {
    final next = text.codeUnitAt(clamped);
    if (next >= 0xdc00 && next <= 0xdfff) return clamped - 1;
  }
  return clamped;
}

/// Render the quoted prose without its reference suffix.
String inlineQuoteFallbackMarkdown(String content) {
  final parts = _parseStructuredQuotes(content);
  if (parts == null) return content;
  return parts
      .map(
        (part) => switch (part) {
          RaftQuoteText(:final text) => text,
          RaftQuoteReference(:final excerpt) => _plainBlockquote(excerpt),
        },
      )
      .join('\n\n');
}

final _leadingLineBreaks = RegExp(r'^(?:\r?\n){1,2}');
final _trailingLineBreaks = RegExp(r'(?:\r?\n){1,2}$');

/// Preserve both drafts on retry. Structured Markdown quote blocks must
/// stay separated by a blank line so their trailing ID lines remain distinct.
String raftMergeFailedQuoteDraft(String failed, String current) {
  if (failed.isEmpty) return current;
  if (current.isEmpty) return failed;
  if (_parseStructuredQuotes(failed) == null &&
      _parseStructuredQuotes(current) == null) {
    final separator = failed.endsWith('\n') || current.startsWith('\n')
        ? ''
        : '\n';
    return '$failed$separator$current';
  }
  final leading = _leadingLineBreaks.firstMatch(current)?.group(0) ?? '';
  final trailing = _trailingLineBreaks.firstMatch(failed)?.group(0) ?? '';
  final breaks =
      '\n'.allMatches(leading).length + '\n'.allMatches(trailing).length;
  return '$failed${'\n' * (2 - breaks).clamp(0, 2)}$current';
}

final _previewLineBreak = RegExp(r'\r\n|[\r\n\u0085\u2028\u2029]');
final _previewWhitespace = RegExp(r'[\s\x1c-\x1e\u0085]+');
final _previewOuterWhitespace = RegExp(r'^\s+|\s+$');

/// Web's whole-message quote takes its first nonblank line, skipping leading
/// structured quotes when the reply has its own text, and keeps 120 UTF-16
/// units at most before the omission indicator.
({String excerpt, bool truncated}) raftWholeMessageQuoteExcerpt(
  String content,
) {
  final parts = _parseStructuredQuotes(content);
  var source = content;
  if (parts != null && parts.first is RaftQuoteReference) {
    final firstText = parts.indexWhere((part) => part is RaftQuoteText);
    if (firstText >= 0) {
      source = parts
          .skip(firstText)
          .map(
            (part) => switch (part) {
              RaftQuoteText(:final text) => text,
              RaftQuoteReference() => part._rawMarkdown!,
            },
          )
          .join('\n\n');
    }
  }
  source = source.replaceAll(_previewOuterWhitespace, '');
  final line = source
      .split(_previewLineBreak)
      .firstWhere((line) => line.trim().isNotEmpty, orElse: () => '');
  final folded = line.replaceAll(_previewWhitespace, ' ').trim();
  if (folded.isEmpty) return (excerpt: '', truncated: false);
  const limit = 120;
  final truncated = line.length < source.length || folded.length > limit;
  final cut = folded.length <= limit
      ? folded.length
      : _highSurrogate(folded.codeUnitAt(limit - 1))
      ? limit - 1
      : limit;
  final excerpt = folded.substring(0, cut);
  return (
    excerpt: truncated ? '${excerpt.trimRight()}…' : excerpt,
    truncated: truncated,
  );
}

/// Null means there were no real quote blocks. The original plain draft or
/// rendered body can then be retained byte for byte.
List<RaftQuotePart>? _parseStructuredQuotes(String content) {
  if (!content.contains('msg=') || !_quoteReferenceLine.hasMatch(content)) {
    return null;
  }

  final parts = <RaftQuotePart>[];
  final prose = <String>[];
  final quote = <({String raw, String inner})>[];
  String? openFence;
  var foundQuote = false;

  void flushProse() {
    final text = prose.join('\n');
    if (text.trim().isNotEmpty) {
      parts.add(RaftQuoteText(text.replaceAll(_surroundingBlankLines, '')));
    }
    prose.clear();
  }

  void flushQuote() {
    if (quote.isEmpty) return;
    final first = quote.indexWhere((line) => line.inner.trim().isNotEmpty);
    final last = quote.lastIndexWhere((line) => line.inner.trim().isNotEmpty);
    final ref = last > first && first >= 0
        ? _quoteReference.firstMatch(quote[last].inner.trim())
        : null;
    if (ref != null) {
      flushProse();
      var excerptEnd = last;
      while (quote[excerptEnd - 1].inner.trim().isEmpty) {
        excerptEnd -= 1;
      }
      parts.add(
        RaftQuoteReference._parsed(
          ref.group(1)!.toLowerCase(),
          quote
              .getRange(first, excerptEnd)
              .map((line) => line.inner)
              .join('\n'),
          quote.map((line) => line.raw).join('\n'),
        ),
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
  if (!foundQuote) return null;
  flushProse();
  return parts;
}
