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
import 'dart:ui' show Rect;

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
    this.place,
  });

  /// [anchor] as Raft stores it (Web `storedAnchor`): `kind`, `label`, `selectors` and, where
  /// the page gave one, `context` with its `headings` and `region`; null for anything that isn't
  /// in Porthole's shape.
  static ArtifactSelectedReport? parse(Map<String, Object?> detail) {
    final anchor = storedArtifactAnchor(detail['anchor']);
    final rect = _rect(detail['rect']);
    if (anchor == null || rect == null) return null;
    return ArtifactSelectedReport(
      anchor: anchor,
      rect: rect,
      place: keptArtifactCommentPlace(detail['place']),
    );
  }

  /// The `data` of an `annotation` comment anchor.
  final Map<String, Object?> anchor;

  /// Where it is in the frame's viewport, CSS px.
  final Rect rect;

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

Rect? _rect(Object? value) {
  if (value is! Map) return null;
  final x = value['x'], y = value['y'];
  final width = value['width'], height = value['height'];
  if (x is! num || y is! num || width is! num || height is! num) return null;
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
  if (label is! String || selectors is! List) return null;
  final kept = <Map<String, Object?>>[];
  for (final selector in selectors) {
    final copy = _selector(selector);
    if (copy == null) return null;
    kept.add(copy);
  }
  final context = value['context'];
  final headings = context is Map ? context['headings'] : null;
  final region = context is Map ? context['region'] : null;
  return {
    'kind': kind,
    'label': label,
    'selectors': kept,
    if (context is Map)
      'context': {
        if (headings is List) 'headings': [...headings.whereType<String>()],
        if (region is String) 'region': region,
      },
  };
}

Map<String, Object?>? _selector(Object? value) {
  if (value is! Map) return null;
  return switch (value['type']) {
    'CssSelector' when value['value'] is String => {
      'type': 'CssSelector',
      'value': value['value'],
    },
    'TextQuoteSelector' when value['exact'] is String => {
      'type': 'TextQuoteSelector',
      'exact': value['exact'],
      if (value['prefix'] case final String prefix) 'prefix': prefix,
      if (value['suffix'] case final String suffix) 'suffix': suffix,
    },
    'TextPositionSelector' when value['start'] is int && value['end'] is int =>
      {
        'type': 'TextPositionSelector',
        'start': value['start'],
        'end': value['end'],
      },
    _ => null,
  };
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
    return files.where((file) => file.entry).firstOrNull?.path;
  }
  if (has(path)) return path;
  if (has('$path.html')) return '$path.html';
  if (path.endsWith('.html')) {
    final framed = path.substring(0, path.length - '.html'.length);
    if (has(framed)) return framed;
  }
  return null;
}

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
  if (quote != null && quote.isNotEmpty) return '“$quote”';
  return anchor['label'] as String? ?? '';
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
        handleEscape();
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

  /// Escape, in Raft or in the page (Web `handleEscape`): an open box keeps it for itself; a
  /// selection goes; then comment mode. True when it did something.
  bool handleEscape() {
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
