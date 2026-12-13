// Where a comment points, as the comment list says it (#404).
//
// Source: Raft v1.45.0-source.1, packages/shared/src/workspaceArtifacts.ts
// (`ArtifactCommentAnchor`, `ArtifactCommentPlace`), artifactAnchorContext.ts
// (`cleanArtifactAnchorContextText`), artifactCommentPlace.ts
// (`artifactCommentPlaceText`), and packages/web/src/apps/artifacts/
// ArtifactActorParts.tsx (`anchorLabel`, `anchorQuote`, `AnchorMeta`),
// artifactAnchorSection.ts (`anchorSection`), artifactAnchorStatus.ts
// (`useAnchorFound`), artifactComments.ts (`shellAnchorFound`).
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import 'artifact_comment_models.dart';

/// Where a file comment points (shared `ArtifactCommentAnchor`); null is the
/// whole file. Read from the server's `target.anchor`; an anchor of a type
/// this build doesn't know reads as none.
sealed class ArtifactCommentAnchor {
  const ArtifactCommentAnchor(this.quote);

  /// The passage it quotes, if it carries one (Web `anchorQuote`).
  final String? quote;

  static ArtifactCommentAnchor? read(Map<String, Object?>? json) {
    final data = commentMap(json?['data']);
    return switch (json?['type']) {
      'annotation' => ArtifactAnnotationAnchor._read(data),
      'page' => switch (data['name']) {
        final String name => ArtifactPageAnchor(
          name: name,
          label: data['label'] as String?,
          quote: data['quote'] as String?,
        ),
        _ => null,
      },
      'lines' || 'csv-rows' => switch ((data['start'], data['end'])) {
        (final int start, final int end) => ArtifactUnitAnchor(
          rows: json?['type'] == 'csv-rows',
          start: start,
          end: end,
          quote: data['quote'] as String?,
        ),
        _ => null,
      },
      _ => null,
    };
  }
}

/// A place in a page as Porthole marks it (html, markdown, pdf): an element
/// or a text selection, with the section it is in (P152 `context`).
final class ArtifactAnnotationAnchor extends ArtifactCommentAnchor {
  const ArtifactAnnotationAnchor({
    required this.element,
    required this.label,
    String? quote,
    this.headings = const [],
    this.region,
    this.position,
  }) : super(quote);

  factory ArtifactAnnotationAnchor._read(Map<String, Object?> data) {
    final context = commentMap(data['context']);
    return ArtifactAnnotationAnchor(
      element: data['kind'] == 'element',
      label: data['label'] as String? ?? '',
      quote: commentRows(data['selectors'])
          .where((selector) => selector['type'] == 'TextQuoteSelector')
          .map((selector) => selector['exact'])
          .whereType<String>()
          .firstOrNull,
      headings: [
        for (final heading in context['headings'] as List? ?? const [])
          if (heading is String) heading,
      ],
      region: context['region'] as String?,
      position: commentRows(data['selectors'])
          .where((selector) => selector['type'] == 'TextPositionSelector')
          .map((selector) => selector['start'])
          .whereType<int>()
          .firstOrNull,
    );
  }

  final bool element;
  final String label;
  final List<String> headings;
  final String? region;

  /// Where the text started in the page when it was written
  /// (TextPositionSelector), if it says.
  final int? position;
}

/// A place the page names itself (`comments.open({ name, label, quote })`,
/// P108): its quote is the page's excerpt, never text the person selected.
final class ArtifactPageAnchor extends ArtifactCommentAnchor {
  const ArtifactPageAnchor({required this.name, this.label, String? quote})
    : super(quote);

  final String name;
  final String? label;
}

/// Lines of a text file, or rows of a csv (1-based, inclusive), as the app
/// draws them itself.
final class ArtifactUnitAnchor extends ArtifactCommentAnchor {
  const ArtifactUnitAnchor({
    required this.rows,
    required this.start,
    required this.end,
    String? quote,
  }) : super(quote);

  final bool rows;
  final int start, end;

  /// Web `shellAnchorFound`: in range of the shown file's [units], and its
  /// quote's first line still reads the same there.
  bool foundIn(List<String> units) {
    if (start < 1 || end < start || end > units.length) return false;
    final quote = this.quote;
    if (quote == null) return true;
    final first = _collapse(quote.split('\n').first);
    final shown = units
        .sublist(start - 1, end)
        .join(' ')
        .replaceAll(_space, ' ');
    return first.isEmpty ||
        shown.contains(
          first.endsWith('…') ? first.substring(0, first.length - 1) : first,
        );
  }
}

extension ArtifactCommentAnchorOf on ArtifactComment {
  /// Web `anchorOf`.
  ArtifactCommentAnchor? get anchor => ArtifactCommentAnchor.read(place.anchor);
}

/// Web `placeInFile` (artifactCommentListOrder.ts), for the list's order in a
/// file: the whole file first, then lines and rows by their first, then a
/// page's places by where the text was when written, those that don't say
/// last. Web puts the places the frame found first, in the frame's order;
/// this build has no frame order yet (#406).
(int, num) artifactPlaceInFile(ArtifactComment comment) =>
    switch (comment.anchor) {
      null => (0, 0),
      ArtifactUnitAnchor(:final start) => (1, start),
      ArtifactAnnotationAnchor(:final position?) => (2, position),
      _ => (2, double.infinity),
    };

/// What the list knows of the shown version to tell whether a place is still
/// there (Web `useAnchorFound`).
///
/// [units]: the lines or rows of the text and csv files shown in this viewer,
/// by version and path (Web `shellUnits`, kept for each file once shown).
/// [frameLost]: the comments whose page place the frame could not find (Porthole
/// P104; fed by the frame, #406).
bool artifactAnchorFound(
  ArtifactComment comment, {
  required int version,
  required Map<(int, String), List<String>> units,
  required Set<String> frameLost,
}) => switch (comment.anchor) {
  null => true,
  ArtifactAnnotationAnchor() ||
  ArtifactPageAnchor() => !frameLost.contains(comment.id),
  final ArtifactUnitAnchor anchor => switch (units[(
    version,
    comment.place.path ?? '',
  )]) {
    final shown? => anchor.foundIn(shown),
    null => true,
  },
};

/// What a thread's place line says (Web `AnchorMeta`, `CommentPage`):
/// [place] drawn on one line, then [page] (the page it was written at, in
/// mono) where known; [spoken] all of it for a screen reader; [section] the
/// whole heading chain where there is more of it than is shown.
final class ArtifactCommentWhere {
  const ArtifactCommentWhere({
    required this.place,
    required this.spoken,
    required this.found,
    this.page,
    this.section,
  });

  final String place, spoken;
  final String? page, section;
  final bool found;

  /// A thread's line under the list's file groups (Web's Page order): an
  /// anchored thread's place, else the page it was written at, else null.
  static ArtifactCommentWhere? of(
    BuildContext context,
    ArtifactComment comment, {
    required bool found,
  }) {
    final anchor = comment.anchor;
    final page = switch (artifactCommentPageText(
      comment.pagePlace,
      comment.place.path,
    )) {
      final page? => _isolate(page),
      null => null,
    };
    String atPage(String place) => page == null
        ? place
        : raftFormat(context, '{place} · {page}', {
            'place': place,
            'page': page,
          });
    if (anchor == null) {
      if (page == null) return null;
      return ArtifactCommentWhere(
        place: '',
        page: page,
        spoken: page,
        found: true,
      );
    }
    final section = artifactAnchorSection(anchor);
    String inSection(String place) => section == null
        ? place
        : raftFormat(context, '{section} · {place}', {
            'section': _isolate(section.shown),
            'place': place,
          });
    final place = _place(context, anchor);
    // Web `if (!quote)`: an empty quote is the place alone (one of only
    // spaces too, which Web would draw as a quoted space).
    final quote = switch (anchor.quote) {
      final quote? when _collapse(quote).isNotEmpty => quote,
      _ => null,
    };
    final template = switch ((anchor, found, quote)) {
      (ArtifactPageAnchor(), false, _) => '{place}: not in this version',
      (_, false, _) => '{place}: position not found',
      (_, true, null) => null,
      (ArtifactPageAnchor(), true, _) =>
        "{place}: the page's excerpt “{quote}”",
      (_, true, _) => '{place}: “{quote}”',
    };
    final message = template == null
        ? place
        : raftFormat(context, template, {
            'place': place,
            'quote': quote == null ? '' : _isolate(_collapse(quote)),
          });
    return ArtifactCommentWhere(
      // A place no longer found is drawn alone, dimmed after the lost pin
      // (#250: the words are spoken only).
      place: inSection(found ? message : place),
      page: page,
      spoken: atPage(inSection(message)),
      found: found,
      section: section != null && section.full != section.shown
          ? _isolate(section.full)
          : null,
    );
  }
}

/// A thread's place line (Web `CommentCardMeta` with `AnchorMeta`): one line,
/// cut at its end; a place no longer found has the lost pin before it.
class ArtifactCommentWhereLine extends StatelessWidget {
  const ArtifactCommentWhereLine(this.where, {super.key});

  final ArtifactCommentWhere where;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final color = t.ui.foregroundHint;
    final style = t.scale(RaftTypeScale.caption, color: color);
    final page = where.page;
    final spans = <InlineSpan>[];
    if (page == null) {
      spans.add(TextSpan(text: where.place));
    } else if (where.place.isEmpty) {
      spans.add(TextSpan(text: page, style: _mono(t, color)));
    } else {
      // The page's address in mono, as Web's `CommentPage` draws it.
      final parts = raftText(context, '{place} · {page}').split(_slot);
      for (final part in parts) {
        spans.add(switch (part) {
          '{place}' => TextSpan(text: where.place),
          '{page}' => TextSpan(text: page, style: _mono(t, color)),
          _ => TextSpan(text: part),
        });
      }
    }
    Widget line = Semantics(
      label: where.spoken,
      excludeSemantics: true,
      child: Row(
        spacing: RaftSpace.x1,
        children: [
          if (!where.found)
            RaftIcon(RaftGlyph.mapPinOff, size: 14, color: color),
          Flexible(
            child: Text.rich(
              TextSpan(children: spans),
              style: style,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    if (where.section case final section?) {
      line = RaftTooltip(message: section, child: line);
    }
    return line;
  }
}

TextStyle _mono(RaftTokens t, Color color) =>
    t.scale(RaftTypeScale.caption, mono: true, color: color);

final _slot = RegExp(r'(?=\{(?:place|page)\})|(?<=\{(?:place|page)\})');

/// Web `anchorLabel`: "Lines 3–5", "Row 4", or the page's own words.
String _place(BuildContext context, ArtifactCommentAnchor anchor) =>
    switch (anchor) {
      ArtifactAnnotationAnchor(:final label) => _isolate(_collapse(label)),
      ArtifactPageAnchor(:final label, :final name) => _isolate(
        _collapse(label ?? name),
      ),
      ArtifactUnitAnchor(rows: false, :final start, :final end) =>
        start == end
            ? raftFormat(context, 'Line {line}', {'line': start})
            : raftFormat(context, 'Lines {start}–{end}', {
                'start': start,
                'end': end,
              }),
      ArtifactUnitAnchor(rows: true, :final start, :final end) =>
        start == end
            ? raftFormat(context, 'Row {row}', {'row': start})
            : raftFormat(context, 'Rows {start}–{end}', {
                'start': start,
                'end': end,
              }),
    };

/// Web `anchorSection`: the section an element or a selection is in, its own
/// heading ([shown]) and the chain from the top with the region ([full]).
({String shown, String full})? artifactAnchorSection(
  ArtifactCommentAnchor anchor,
) {
  if (anchor is! ArtifactAnnotationAnchor) return null;
  final headings = [
    for (final heading in anchor.headings)
      if (_sectionText(heading) case final text when text.isNotEmpty) text,
  ];
  final region = _sectionText(anchor.region ?? '');
  final label = artifactCleanPageText(anchor.label);
  final words = anchor.element && _tagName.hasMatch(label)
      ? label.replaceFirst(_leadingWord, '')
      : label;
  final own = headings.isNotEmpty && headings.last == words
      ? headings.sublist(0, headings.length - 1)
      : headings;
  final shown = own.lastOrNull ?? (region.isEmpty ? null : region);
  if (shown == null) return null;
  final chain = headings.join(_headingSeparator);
  return (
    shown: shown,
    full: chain.isNotEmpty && region.isNotEmpty
        ? '$chain · $region'
        : chain.isNotEmpty
        ? chain
        : shown,
  );
}

/// Web `artifactCommentPlaceText`: the page a comment was written at
/// (Porthole P155, `report.html#pricing`), the file it is on not named again;
/// null where none is known. Shown as text, never followed.
String? artifactCommentPageText(Map<String, Object?>? place, String? onPath) {
  if (place == null) return null;
  final page = switch (place['page']) {
    final String page
        when page.length <= 2048 &&
            _wellFormedFilePath(page) &&
            page != onPath =>
      page,
    _ => '',
  };
  final hash = switch (place['hash']) {
    final String hash when hash.length <= 256 && _hash.hasMatch(hash) => hash,
    _ => '',
  };
  final text = '$page$hash';
  return text.isEmpty ? null : text;
}

/// Shared `isWellFormedArtifactFilePath`: not empty; no empty, `.`, `..` or
/// `.git` segment; no backslash, `%`, `?`, `#`, control or format character,
/// or line or paragraph separator.
bool _wellFormedFilePath(String path) =>
    path.isNotEmpty &&
    !_forbiddenInPath.hasMatch(path) &&
    path
        .split('/')
        .every(
          (segment) =>
              segment != '' &&
              segment != '.' &&
              segment != '..' &&
              !_gitSegment(segment),
        );

/// Shared `isGitPathSegment`: `.git` however Windows spells it.
bool _gitSegment(String segment) {
  final name = segment.toLowerCase().split(':').first;
  return name.replaceAll(_trailingDotsAndSpaces, '') == '.git' ||
      name == 'git~1';
}

final _trailingDotsAndSpaces = RegExp(r'[. ]+$');

final _forbiddenInPath = RegExp(
  r'[\p{Cc}\p{Cf}\p{Zl}\p{Zp}\\%?#]',
  unicode: true,
);

/// Shared `cleanArtifactAnchorContextText`: what a person can't see deleted,
/// every run of spaces one space, trimmed.
String artifactCleanPageText(String text) =>
    _collapse(text.replaceAll(_unseen, ''));

String _sectionText(String text) =>
    artifactCleanPageText(text).replaceAll(_headingSeparator, ' > ');

String _collapse(String text) => text.replaceAll(_space, ' ').trim();

/// The page's own words isolated from Raft's around them, so a right-to-left
/// run can't reorder them (Web `PageText`, `<bdi dir="auto">`).
String _isolate(String text) => '\u2068$text\u2069';

const _headingSeparator = ' › ';
final _space = RegExp(r'\s+');
final _leadingWord = RegExp(r'^\S+\s*');
final _tagName = RegExp(
  r'^[a-z][a-z0-9]*(?:-[a-z0-9]+)*(?=[#.\s:[]|$)',
  caseSensitive: false,
);
final _hash = RegExp(r'^#[!#-;=?-_a-~]+$');
final _unseen = RegExp(
  r'[\p{Cf}\p{Co}\p{Cs}\p{Default_Ignorable_Code_Point}\u{FE00}-\u{FE0F}\u{E0100}-\u{E01EF}]|[^\P{Cc}\n\t]',
  unicode: true,
);
