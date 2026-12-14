// Comments on a text selection or a picked block in an HTML, Markdown or PDF Artifact (#403).
//
// Source: Raft Web v1.45 packages/web/src/apps/artifacts/ArtifactReviewContext.tsx (`askFor`,
// `onAnnotation`, `commentNow`, `commentSent`, `clearSelection`, `handleEscape`),
// artifactReviewShapes.ts (`storedAnchor`, `textSelectionKey`), artifactSelectionQuote.ts,
// ArtifactActorParts.tsx (`DraftPlace`), shared artifactCommentPlace.ts
// (`keepArtifactCommentPlace`) and artifactShownFile.ts (`placedFilePath`). Porthole 0.23.0's
// annotate protocol (`AnnotateMode`, the `selected` / `unselected` / `cancelled` reports) is
// carried by the wrapper page's host (tool/artifact-porthole-host).
//
// Web's comment mode has three states; the app has no review screen (C), so two are here:
// `browsing` (A: a selected text offers Comment) and `commenting` (B: on an HTML page with a
// pointer, a picked block opens the comment box at once). The selection is one value: none, a
// settled selection offering Comment, or the box open on it (`writing`).
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import 'package:flutter/foundation.dart';

import 'artifact_models.dart';

/// What the person may point at (Porthole `AnnotateMode`): blocks with a click, text by
/// selecting it.
@immutable
final class ArtifactAnnotateMode {
  const ArtifactAnnotateMode({required this.elements, required this.text});

  static const textOnly = ArtifactAnnotateMode(elements: false, text: true);
  static const pick = ArtifactAnnotateMode(elements: true, text: false);

  final bool elements, text;

  Map<String, Object?> toJson() => {'elements': elements, 'text': text};

  @override
  bool operator ==(Object other) =>
      other is ArtifactAnnotateMode &&
      other.elements == elements &&
      other.text == text;

  @override
  int get hashCode => Object.hash(elements, text);
}

/// What the frame reported about annotations, checked here (the page's word: a hint for where
/// to put Raft's own UI and what to quote, never a permission). Reports this feature doesn't use
/// (marks found, followed, activated: #406) parse to null.
sealed class ArtifactAnnotationReport {
  const ArtifactAnnotationReport();

  static ArtifactAnnotationReport? parse(Map<String, Object?> detail) =>
      switch (detail['type']) {
        'selected' => ArtifactSelectedReport.parse(detail),
        'unselected' => const ArtifactUnselectedReport(),
        'cancelled' => const ArtifactCancelledReport(),
        _ => null,
      };
}

/// The person settled a text selection or picked a block.
final class ArtifactSelectedReport extends ArtifactAnnotationReport {
  const ArtifactSelectedReport({
    required this.anchor,
    required this.rect,
    this.lastLine,
    this.scroll,
    this.place,
  });

  /// [anchor] as Raft stores it (Web `storedAnchor`): `kind`, `label`, `selectors` and, where
  /// the page gave one, `context` with its `headings` and `region`; null for anything that isn't
  /// in Porthole's shape.
  static ArtifactSelectedReport? parse(Map<String, Object?> detail) {
    final anchor = storedArtifactAnchor(detail['anchor']);
    final rect = _rect(detail['rect']);
    if (anchor == null || rect == null) return null;
    // The page's word is checked here, before anything is drawn from it or sent (Porthole
    // THREAT_MODEL §6): a box that isn't a box has no place on screen.
    return ArtifactSelectedReport(
      anchor: anchor,
      rect: rect,
      lastLine: _rect(detail['lastLineDocumentRect']),
      scroll: _scroll(detail['scroll']),
      place: keptArtifactCommentPlace(detail['place']),
    );
  }

  /// The `data` of an `annotation` comment anchor.
  final Map<String, Object?> anchor;

  /// Where it is in the frame's viewport, CSS px.
  final Rect rect;

  /// The last line of the selected words (a picked block: its whole box), in the page's own
  /// coordinates and unclamped (Porthole P133 `lastLineDocumentRect`); null from an older shell.
  final Rect? lastLine;

  /// The scroll [lastLine] was read at (Porthole `scroll`); null from an older shell.
  final Offset? scroll;

  /// Where in the page the reader was (Porthole P155 `PagePlace`, kept as Web keeps it).
  final Map<String, Object?>? place;

  bool get element => anchor['kind'] == 'element';

  /// A text selection as one key (its selectors); null for a picked block, each pick being the
  /// person's own click (Web `textSelectionKey`).
  String? get textKey => element ? null : jsonEncode(anchor['selectors']);

  /// The comment target's anchor (shared `ArtifactCommentAnchor`).
  Map<String, Object?> get commentAnchor => {
    'type': 'annotation',
    'data': anchor,
  };
}

final class ArtifactUnselectedReport extends ArtifactAnnotationReport {
  const ArtifactUnselectedReport();
}

/// Escape in the page while it was asked for a pick or for text.
final class ArtifactCancelledReport extends ArtifactAnnotationReport {
  const ArtifactCancelledReport();
}

/// A box the page reported (Porthole `AnnotationRect`, CSS px): a real one, each side a finite
/// number and neither side negative; null for anything else, so nothing is ever laid out from a
/// `NaN` or an infinity the page sent.
Rect? _rect(Object? value) {
  if (value is! Map) return null;
  final x = value['x'], y = value['y'];
  final width = value['width'], height = value['height'];
  if (x is! num || y is! num || width is! num || height is! num) return null;
  if (!x.isFinite || !y.isFinite || !width.isFinite || !height.isFinite) {
    return null;
  }
  if (width < 0 || height < 0) return null;
  return Rect.fromLTWH(
    x.toDouble(),
    y.toDouble(),
    width.toDouble(),
    height.toDouble(),
  );
}

/// A reported anchor as Raft stores it (Web `storedAnchor`, shared `ArtifactAnnotationAnchor`):
/// the same fields, copied; null when it isn't one.
Map<String, Object?>? storedArtifactAnchor(Object? value) {
  if (value is! Map) return null;
  final kind = value['kind'], label = value['label'];
  final selectors = value['selectors'];
  if (kind != 'element' && kind != 'text') return null;
  if (label is! String || selectors is! List || selectors.isEmpty) return null;
  final kept = <Map<String, Object?>>[];
  for (final selector in selectors) {
    final copy = _selector(selector);
    if (copy == null) return null;
    kept.add(copy);
  }
  final context = keptArtifactAnchorContext(value['context']);
  return {'kind': kind, 'label': label, 'selectors': kept, 'context': ?context};
}

/// The most of an anchor's `context` Raft keeps (shared `ARTIFACT_ANCHOR_CONTEXT_LIMITS`,
/// Porthole's `ANNOTATION_LIMITS`): headings, each heading's length, and the region's.
const _contextLimits = (headings: 6, heading: 80, region: 80);

/// An anchor's section as the server keeps it (shared `artifactAnchorContextSchema` with its
/// `.catch(undefined)`, server webCommon.ts): its headings and region, blanks left out; null for
/// a context past Porthole's limits, which the server drops whole, and for one with nothing left.
/// The server trims what a person can't see out of the words themselves.
Map<String, Object?>? keptArtifactAnchorContext(Object? value) {
  if (value is! Map) return null;
  final headings = value['headings'], region = value['region'];
  if (headings is! List?) return null;
  if (region is! String?) return null;
  if (headings != null && headings.length > _contextLimits.headings) {
    return null;
  }
  final kept = <String>[];
  for (final heading in headings ?? const []) {
    if (heading is! String || heading.length > _contextLimits.heading) {
      return null;
    }
    if (heading.trim().isNotEmpty) kept.add(heading);
  }
  if (region != null && region.length > _contextLimits.region) return null;
  final keptRegion = region != null && region.trim().isNotEmpty ? region : null;
  if (kept.isEmpty && keptRegion == null) return null;
  return {if (kept.isNotEmpty) 'headings': kept, 'region': ?keptRegion};
}

Map<String, Object?>? _selector(Object? value) {
  if (value is! Map) return null;
  switch (value['type']) {
    case 'CssSelector' when value['value'] is String:
      return {'type': 'CssSelector', 'value': value['value']};
    case 'TextQuoteSelector' when value['exact'] is String:
      return {
        'type': 'TextQuoteSelector',
        'exact': value['exact'],
        if (value['prefix'] case final String prefix) 'prefix': prefix,
        if (value['suffix'] case final String suffix) 'suffix': suffix,
      };
    // Where the text was, as the server takes it (webCommon.ts `annotationData`): whole numbers,
    // neither negative, and the end no earlier than the start.
    case 'TextPositionSelector':
      final start = value['start'], end = value['end'];
      if (start is! int || end is! int || start < 0 || end < start) return null;
      return {'type': 'TextPositionSelector', 'start': start, 'end': end};
    default:
      return null;
  }
}

/// A scroll the page reported (Porthole `AnnotationScroll`, CSS px): both numbers finite; null
/// for anything else, so no place is ever worked out from a `NaN` the page sent.
Offset? _scroll(Object? value) {
  if (value is! Map) return null;
  final x = value['x'], y = value['y'];
  if (x is! num || y is! num || !x.isFinite || !y.isFinite) return null;
  return Offset(x.toDouble(), y.toDouble());
}

/// Where what follows a selection goes in the frame's viewport, CSS px (Web `selectionPlace`):
/// its last line, so the Comment button comes after the words rather than at the corner of their
/// whole box, which ends at the widest line ([ArtifactSelectedReport.rect]). The page's line is
/// its own word and unclamped, so each edge is clipped here to the frame, the way Porthole clamps
/// `rect`: wherever the page says the line is, nothing is drawn from it further than `rect` could
/// put it (THREAT_MODEL §6). An older shell sends no line and no scroll: the box, as before.
Rect artifactSelectionBox(ArtifactSelectedReport report, Size frame) {
  final line = report.lastLine, scroll = report.scroll;
  if (line == null || scroll == null) return report.rect;
  double into(double at, double room) =>
      math.max(0, math.min(at, math.max(0, room)));
  final left = into(line.left - scroll.dx, frame.width);
  final right = into(line.right - scroll.dx, frame.width);
  final top = into(line.top - scroll.dy, frame.height);
  final bottom = into(line.bottom - scroll.dy, frame.height);
  return Rect.fromLTRB(left, top, right, bottom);
}

// Porthole's PLACE_PAGE and PLACE_HASH (shared artifactCommentPlace.ts), character for character.
final _placePage = RegExp(r'^\./[!$-;=@-_a-~]*$');
final _placeHash = RegExp(r'^#[!#-;=?-_a-~]+$');

/// A place as the web sends it (shared `keepArtifactCommentPlace`): its `page` and `hash`, each
/// only in Porthole's shape and within its limit, the scroll left out; null when neither is left.
Map<String, Object?>? keptArtifactCommentPlace(Object? value) {
  if (value is! Map) return null;
  final page = value['page'], hash = value['hash'];
  final keptPage =
      page is String && page.length <= 2048 && _placePage.hasMatch(page)
      ? page
      : null;
  final keptHash =
      hash is String && hash.length <= 256 && _placeHash.hasMatch(hash)
      ? hash
      : null;
  if (keptPage == null && keptHash == null) return null;
  return {'page': ?keptPage, 'hash': ?keptHash};
}

/// The file of the version a comment written at [place] is on (Web `placedFilePath`): the one
/// its page names; null when it names none of [files].
String? artifactPlacedFilePath(
  List<ArtifactFile> files,
  Map<String, Object?>? place,
) {
  var page = place?['page'];
  if (page is! String || !page.startsWith('./')) return null;
  if (page.length > 2 && page.endsWith('/')) page = '${page}index.html';
  final String path;
  try {
    path = Uri.decodeComponent(page.substring(2));
  } catch (_) {
    return null;
  }
  bool has(String name) => files.any((file) => file.path == name);
  if (path.isEmpty) {
    // Web `entryFileOf`: the file marked entry, else the first (an older answer marks none).
    return (files.where((file) => file.entry).firstOrNull ?? files.firstOrNull)
        ?.path;
  }
  if (has(path)) return path;
  if (has('$path.html')) return '$path.html';
  if (path.endsWith('.html')) {
    final framed = path.substring(0, path.length - '.html'.length);
    if (has(framed)) return framed;
  }
  return null;
}

/// Words the page gave, isolated from Raft's around them (Web `PageText`, `<bdi dir="auto">`):
/// the first strong character in them decides their direction, and a bidi control the page left
/// in the selection (a `U+202E`) turns nothing around them.
String artifactPageText(String text) => '\u2068$text\u2069';

/// The words a selection quotes, on one line (Web `selectionQuoteText`): its quote, else its
/// label; null when nothing visible is left.
String? artifactSelectionQuote(Map<String, Object?> anchor) {
  final raw = _quote(anchor) ?? (anchor['label'] as String? ?? '');
  final collapsed = raw.replaceAll(_whitespace, ' ').trim();
  return collapsed.isEmpty ? null : collapsed;
}

final _whitespace = RegExp(r'\s+');

String? _quote(Map<String, Object?> anchor) {
  final selectors = anchor['selectors'];
  if (selectors is! List) return null;
  for (final selector in selectors) {
    if (selector is Map && selector['type'] == 'TextQuoteSelector') {
      return selector['exact'] as String?;
    }
  }
  return null;
}

/// What the comment box says it is on (Web `DraftPlace`): a text selection by its quote,
/// “quoted”; a picked block by its label.
String artifactSelectionPlace(Map<String, Object?> anchor) {
  final quote = anchor['kind'] == 'text' ? _quote(anchor) : null;
  // Raft's quotation marks around the page's own words, which are isolated inside them (Web's
  // `artifacts.review.quote`, `“{quote}”`, with the quote in a `PageText`).
  if (quote != null && quote.isNotEmpty) {
    return '“${artifactPageText(quote)}”';
  }
  return artifactPageText(anchor['label'] as String? ?? '');
}

/// Web `ArtifactReviewStatus` without `reviewing` (the app has no review screen).
enum ArtifactCommentMode { browsing, commenting }

/// What the person pointed at in one run of one frame ([frame]), and whether the comment box is
/// open on it ([writing]).
@immutable
final class ArtifactPageSelection {
  const ArtifactPageSelection({
    required this.frame,
    required this.report,
    required this.key,
    required this.writing,
  });

  final String frame;
  final ArtifactSelectedReport report;
  final int key;
  final bool writing;
}

/// Comment mode and the selection, for one Artifact in the viewer (Web `ReviewProvider`'s
/// selection part). [takePageSelection] takes the page's own selection away (Porthole
/// `clearSelection`) once the comment it was for is sent, saved or dropped.
class ArtifactSelectionComments extends ChangeNotifier {
  ArtifactSelectionComments({required this.takePageSelection});

  final VoidCallback takePageSelection;

  ArtifactCommentMode _mode = ArtifactCommentMode.browsing;
  ArtifactCommentMode get mode => _mode;

  ArtifactPageSelection? _selection;
  bool _ownText = false;
  int _keys = 0;

  /// The text selection last reported, and the one already used (closed or sent): the page
  /// says a selection again (a scroll, a re-render), and a used one doesn't come back.
  String? _heard, _spent;

  /// The selection made in [frame]; one from another frame (another version, file or run) is
  /// none.
  ArtifactPageSelection? selectionIn(String frame) =>
      _selection?.frame == frame ? _selection : null;

  /// What the frame is asked to report (Web `askFor`). Null: nothing, where the person can't
  /// comment. A touch screen keeps the system's long-press selection and never picks blocks.
  static ArtifactAnnotateMode? ask({
    required bool canComment,
    required ArtifactKind kind,
    required bool touch,
    required ArtifactCommentMode mode,
    required bool writing,
  }) {
    if (!canComment || !kind.framed) return null;
    final picking =
        kind == ArtifactKind.html &&
        !touch &&
        mode == ArtifactCommentMode.commenting;
    if (!picking) return ArtifactAnnotateMode.textOnly;
    return writing ? null : ArtifactAnnotateMode.pick;
  }

  ArtifactAnnotateMode? annotating({
    required bool canComment,
    required ArtifactKind kind,
    required bool touch,
    required String frame,
  }) => ask(
    canComment: canComment,
    kind: kind,
    touch: touch,
    mode: _mode,
    writing: selectionIn(frame)?.writing ?? false,
  );

  /// A report from [frame] (Web `onAnnotation`).
  void report(
    ArtifactAnnotationReport report, {
    required String frame,
    required bool canComment,
  }) {
    switch (report) {
      case ArtifactSelectedReport():
        final heard = report.textKey;
        _heard = heard;
        if (heard != null && heard == _spent) return;
        _spent = null;
        if (!canComment) return;
        final open = selectionIn(frame);
        if (open != null && open.writing && (_ownText || report.element)) {
          return;
        }
        _ownText = false;
        _selection = ArtifactPageSelection(
          frame: frame,
          report: report,
          key: ++_keys,
          writing: report.element,
        );
        notifyListeners();
      case ArtifactUnselectedReport():
        _heard = _spent = null;
        if (_selection == null || _selection!.writing) return;
        _selection = null;
        notifyListeners();
      case ArtifactCancelledReport():
        handleEscape(frame);
    }
  }

  /// The selection's Comment: the box opens on it.
  void commentNow() {
    final open = _selection;
    if (open == null || open.writing) return;
    _ownText = false;
    _selection = ArtifactPageSelection(
      frame: open.frame,
      report: open.report,
      key: open.key,
      writing: true,
    );
    notifyListeners();
  }

  /// Whether the open box holds the person's own words: a new selection then leaves it be.
  set composerHasOwnText(bool own) => _ownText = own;

  /// The box sent or saved its comment, or was dropped (Web `commentSent`): it goes, and so
  /// does the page's selection it was for.
  void commentSent() {
    _heard = _spent = null;
    takePageSelection();
    clearSelection();
  }

  /// The selection goes; the page keeps its own (Web `clearSelection`).
  void clearSelection() {
    _ownText = false;
    if (_selection == null) return;
    _selection = null;
    _spent = _heard;
    notifyListeners();
  }

  /// The frame the selection was made in is gone: another version, another file, a retry, or a
  /// new run of the page (Porthole `initialized`). What was pointed at went with the page that
  /// reported it, and the new page's own report is new: the same words selected in it are not
  /// the ones already used here. Comment mode stays, as Web's `status` does across a file.
  void frameGone() {
    final had =
        _selection != null || _ownText || _heard != null || _spent != null;
    _heard = _spent = null;
    _selection = null;
    _ownText = false;
    if (had) notifyListeners();
  }

  void enterCommenting() => _setMode(ArtifactCommentMode.commenting);

  void done() => _setMode(ArtifactCommentMode.browsing);

  void _setMode(ArtifactCommentMode next) {
    if (_selection != null) _spent = _heard;
    _selection = null;
    _ownText = false;
    if (_mode == next) {
      notifyListeners();
      return;
    }
    _mode = next;
    notifyListeners();
  }

  /// Escape, in Raft or in the page (Web `handleEscape`), with [frame] the one on screen: an open
  /// box keeps it for itself (the viewer closes the box before it comes here, as Web's
  /// `escapeTopCard` does); a selection goes; then comment mode. True when it did something.
  ///
  /// A selection made in a frame that is no longer there is nobody's: it goes without taking the
  /// key, which is then the file panel's, the discussion's or the viewer's, as if nothing were
  /// selected.
  bool handleEscape(String frame) {
    if (_selection != null && _selection!.frame != frame) frameGone();
    final open = _selection;
    if (open != null && open.writing) return false;
    if (open != null) {
      clearSelection();
      return true;
    }
    if (_mode == ArtifactCommentMode.commenting) {
      done();
      return true;
    }
    return false;
  }
}
