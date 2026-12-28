import 'markdown_comment_anchors.dart';
import 'composer_editing.dart' show raftSafeEditingOffset;
import 'markdown_math.dart';
import 'math_formula.dart';
import 'interaction.dart';
import 'idle_work.dart';
import 'hover_region.dart';
import 'mermaid_toolbar_recipe.dart';
import 'message_block_layout.dart';
import 'message_content_family.dart';
import 'message_markdown.dart';
import 'message_touch_taps.dart';
import 'markdown_scrollbar.dart';
import 'message_tokens.dart';
import 'tokens/tokens.dart' show RaftScale;
import 'message_reference_chip.dart';
import 'message_row_recipe.dart' show RaftMessageSizeTier;

import 'dart:async';
import 'dart:convert';
import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/foundation.dart'
    show compute, defaultTargetPlatform, kIsWeb, listEquals;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show SelectedContent, SelectionEdgeUpdateEvent, SelectionResult;
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:mermaid_flutter/mermaid_flutter.dart';
import 'package:mermaid_core/mermaid_core.dart' as core;

import 'package:re_highlight/re_highlight.dart';

import 'panel_layout.dart' show RaftCssLineBox, raftTextMetricsCache;
import 'raft/button.dart';
import 'raft_selectable_paragraph.dart';
import 'raft_selection_area.dart';
import 'recipe_surface.dart';
import 'recipes/message_item.g.dart';
import 'text_selection_toolbar.dart';
import 'viewport_breakpoints.dart';

import 'package:re_highlight/styles/github.dart';
import 'package:re_highlight/styles/github-dark.dart';
import 'package:re_highlight/languages/bash.dart';
import 'package:re_highlight/languages/c.dart';
import 'package:re_highlight/languages/clojure.dart';
import 'package:re_highlight/languages/cpp.dart';
import 'package:re_highlight/languages/csharp.dart';
import 'package:re_highlight/languages/css.dart';
import 'package:re_highlight/languages/dart.dart';
import 'package:re_highlight/languages/diff.dart';
import 'package:re_highlight/languages/dockerfile.dart';
import 'package:re_highlight/languages/elixir.dart';
import 'package:re_highlight/languages/go.dart';
import 'package:re_highlight/languages/graphql.dart';
import 'package:re_highlight/languages/haskell.dart';
import 'package:re_highlight/languages/java.dart';
import 'package:re_highlight/languages/javascript.dart';
import 'package:re_highlight/languages/json.dart';
import 'package:re_highlight/languages/kotlin.dart';
import 'package:re_highlight/languages/lua.dart';
import 'package:re_highlight/languages/markdown.dart';
import 'package:re_highlight/languages/perl.dart';
import 'package:re_highlight/languages/php.dart';
import 'package:re_highlight/languages/python.dart';
import 'package:re_highlight/languages/ruby.dart';
import 'package:re_highlight/languages/rust.dart';
import 'package:re_highlight/languages/scala.dart';
import 'package:re_highlight/languages/sql.dart';
import 'package:re_highlight/languages/swift.dart';
import 'package:re_highlight/languages/typescript.dart';
import 'package:re_highlight/languages/xml.dart';
import 'package:re_highlight/languages/yaml.dart';

import 'icons.dart';
import 'lru_cache.dart';
import 'message_list_marker.dart';
import 'message_content_tokens.dart';
export 'message_tokens.dart' show RaftTextReference, raftResolveMentionHandle;
import 'raft_underline.dart';
import 'sized_image.dart';
import 'mermaid_fullscreen.dart';
import 'diagram_theme.dart';
import 'design_primitives.dart';
import 'link_scope.dart';
import 'localization.dart';
import 'message_semantics.dart';
import 'selected_text_quote.dart';
import 'theme.dart';

part 'message_body_preparation.dart';

/// Inputs of the reference pass that change its output. Task closures
/// are reduced to their answers for the numbers this text can reference.
@immutable
class _ReferencesKey {
  _ReferencesKey(
    this.source,
    List<RaftTextReference> references,
    String Function(int number)? taskHref,
    bool Function(int number)? knownTaskNumber,
  ) : references = [
        for (final r in references) (r.text, r.href, r.identityBacked, r.label),
      ],
      tasks = taskHref == null
          ? null
          : [
              for (final n in raftTaskReferenceNumbers(source).toSet())
                (n, taskHref(n), knownTaskNumber?.call(n) ?? false),
            ];
  final String source;
  final List<(String, String, bool, String?)> references;
  final List<(int, String, bool)>? tasks;
  @override
  bool operator ==(Object other) =>
      other is _ReferencesKey &&
      other.source == source &&
      listEquals(other.references, references) &&
      listEquals(other.tasks, tasks);
  @override
  int get hashCode => Object.hash(
    source,
    Object.hashAll(references),
    tasks == null ? null : Object.hashAll(tasks!),
  );
}

final _taskNumberPattern = RegExp(r'#([1-9][0-9]*)');

Iterable<int> raftTaskReferenceNumbers(String source) sync* {
  for (final match in _taskNumberPattern.allMatches(source)) {
    if (int.tryParse(match[1]!) case final number?) yield number;
  }
}

/// One rendered block of a message body: a Markdown run, or a fenced code or
/// Mermaid block that the Markdown renderer does not own.
@immutable
class _BodyChunk {
  const _BodyChunk.markdown(this.text) : language = null, mermaid = false;
  const _BodyChunk.code(this.text, this.language, {required this.mermaid});
  final String text;
  final String? language;
  final bool mermaid;
  bool get markdown => language == null && !mermaid;
}

final _fenceStart = RegExp(r'^ {0,3}(`{3,}|~{3,})\s*([^\s`]*)\s*$');

List<_BodyChunk> _splitBody(String prepared) {
  final chunks = <_BodyChunk>[];
  final lines = prepared.split('\n');
  final markdown = StringBuffer();
  void flush() {
    if (markdown.isEmpty) return;
    chunks.add(_BodyChunk.markdown(markdown.toString()));
    markdown.clear();
  }

  for (var i = 0; i < lines.length; i++) {
    final start = _fenceStart.firstMatch(lines[i]);
    if (start == null) {
      markdown.writeln(lines[i]);
      continue;
    }
    final fence = start[1]!;
    final close = RegExp(
      '^ {0,3}${RegExp.escape(fence[0])}{${fence.length},}\\s*\$',
    );
    var end = i + 1;
    while (end < lines.length && !close.hasMatch(lines[end])) {
      end++;
    }
    // An unclosed fence is code to the end of the message (CommonMark; Web
    // shows it as a code block while the agent is still writing it).
    final unclosed = end == lines.length;
    var last = end;
    if (unclosed && last > i + 1 && lines[last - 1].isEmpty) last -= 1;
    flush();
    chunks.add(
      _BodyChunk.code(
        lines.sublist(i + 1, last).join('\n'),
        start[2],
        mermaid: start[2]!.toLowerCase() == 'mermaid',
      ),
    );
    i = end;
  }
  flush();
  return chunks;
}

/// Whether the last block of [content] is a fenced code block: Web's
/// `[&>:last-child>:last-child:has(pre)]:mb-px` keeps one pixel under a body
/// that ends in code even when another row follows. A Mermaid diagram is not
/// a `pre`.
bool raftBodyEndsInCode(String content) {
  final chunks = _splitBody(content);
  for (final chunk in chunks.reversed) {
    if (chunk.markdown && chunk.text.trim().isEmpty) continue;
    return chunk.language != null && !chunk.mermaid;
  }
  return false;
}

/// Block splitting is a pure function of the message text, so a row that is
/// scrolled away and back (or rebuilt by an unrelated update) does not redo it.
final _bodyChunkCache = RaftLruCache<String, List<_BodyChunk>>(1024);

/// Capacities cover a full 500-message channel window (two Markdown runs
/// per message) so scrolling it end to end does not evict what the next
/// pass needs.
///
/// Parsed Markdown trees keyed by their exact source, parser mode and the
/// reference projection the message passes ran with. A tree is shared only
/// when MarkdownBuilder cannot change it: the builder appends a placeholder to
/// an empty list item after visiting it, which would alter a second build, so
/// such sources are parsed per build.
@visibleForTesting
final raftMarkdownAstCache = RaftLruCache<Object, List<md.Node>?>(1024);

@immutable
class _TreeKey {
  const _TreeKey(this.text, this.mode, this.refs);
  final String text;
  final RaftMarkdownMode mode;
  final _ReferencesKey? refs;
  @override
  bool operator ==(Object other) =>
      other is _TreeKey &&
      other.text == text &&
      other.mode == mode &&
      other.refs == refs;
  @override
  int get hashCode => Object.hash(text, mode, refs);
}

/// Everything a tree depends on besides its source.
@immutable
class _TreeInputs {
  const _TreeInputs(this.mode, this.context, this.key);
  final RaftMarkdownMode mode;
  final RaftTokenContext context;
  final _ReferencesKey? key;
}

bool _hasEmptyListItem(List<md.Node>? nodes) =>
    nodes != null &&
    nodes.any(
      (n) =>
          n is md.Element &&
          ((n.tag == 'li' && (n.children?.isEmpty ?? false)) ||
              _hasEmptyListItem(n.children)),
    );

_TreeInputs _treeInputs(
  String content, {
  required bool documentMode,
  required bool messagePipeline,
  required List<RaftTextReference> references,
  required String Function(int)? taskHref,
  required bool Function(int)? knownTaskNumber,
}) {
  final context = RaftTokenContext(
    references: references,
    taskHref: taskHref,
    knownTaskNumber: knownTaskNumber,
    message: messagePipeline,
  );
  return _TreeInputs(
    documentMode
        ? RaftMarkdownMode.document
        : messagePipeline
        ? RaftMarkdownMode.message
        : RaftMarkdownMode.compact,
    context,
    context.active
        ? _ReferencesKey(content, references, taskHref, knownTaskNumber)
        : null,
  );
}

List<md.Node> _buildTree(String text, _TreeInputs inputs) =>
    raftApplyMessageTokens(
      raftParseMarkdown(text, inputs.mode),
      inputs.context,
    );

List<md.Node> _parseMarkdown(String text, _TreeInputs inputs) =>
    raftMarkdownAstCache.putIfAbsent(
      _TreeKey(text, inputs.mode, inputs.key),
      () {
        final nodes = _buildTree(text, inputs);
        return _hasEmptyListItem(nodes) ? null : nodes;
      },
    ) ??
    _buildTree(text, inputs);

/// What [RaftMessageBody] derives from a bare Markdown string with no
/// references: its body chunks and the parsed tree of each prose chunk. Pure
/// data, so a background isolate can compute it for a large document and the
/// UI isolate adopt it ([raftAdoptPreparedBody]) instead of parsing on a frame.
class RaftPreparedBody {
  const RaftPreparedBody._(this._chunks, this._trees);
  final List<_BodyChunk> _chunks;

  /// One entry per chunk: the tree of a prose chunk (null when it must be
  /// parsed per build, see [raftMarkdownAstCache]) and null for code.
  final List<List<md.Node>?> _trees;
}

RaftPreparedBody raftPrepareBody(String content) {
  final chunks = _splitBody(content);
  return RaftPreparedBody._(chunks, [
    for (final chunk in chunks)
      if (chunk.markdown)
        () {
          final nodes = raftParseMarkdown(
            chunk.text,
            RaftMarkdownMode.document,
          );
          return _hasEmptyListItem(nodes) ? null : nodes;
        }()
      else
        null,
  ]);
}

/// A copy keeps the line break between the bodies of a list that share one
/// selection area (see [RaftMessageBody.joinsAmbientSelection]).
class RaftJoinedSelection extends StatelessWidget {
  const RaftJoinedSelection({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      _JoinedSelection(separator: '\n', child: child);
}

/// Seeds the caches [RaftMessageBody] reads, so building [content] parses
/// nothing.
void raftAdoptPreparedBody(String content, RaftPreparedBody body) {
  _bodyChunkCache.putIfAbsent(content, () => body._chunks);
  for (var i = 0; i < body._chunks.length; i++) {
    final tree = body._trees[i];
    if (tree != null) {
      raftMarkdownAstCache.putIfAbsent(
        _TreeKey(body._chunks[i].text, RaftMarkdownMode.document, null),
        () => tree,
      );
    }
  }
}

/// Exactly the style sheet MarkdownBody resolves (its Material fallback
/// merged with the message recipe), computed once per theme and text scale.
@immutable
class _StyleSheetKey {
  const _StyleSheetKey(
    this.theme,
    this.scaler,
    this.fontSize,
    this.lineHeight,
    this.document,
    this.mountedMessage,
    this.foreground,
  );
  final ThemeData theme;
  final TextScaler scaler;
  final double fontSize;
  final double? lineHeight;
  final bool document, mountedMessage;
  final Color? foreground;
  @override
  bool operator ==(Object other) =>
      other is _StyleSheetKey &&
      identical(other.theme, theme) &&
      other.scaler == scaler &&
      other.fontSize == fontSize &&
      other.lineHeight == lineHeight &&
      other.document == document &&
      other.mountedMessage == mountedMessage &&
      other.foreground == foreground;
  @override
  int get hashCode => Object.hash(
    identityHashCode(theme),
    scaler,
    fontSize,
    lineHeight,
    document,
    mountedMessage,
    foreground,
  );
}

final _styleSheetCache =
    RaftLruCache<_StyleSheetKey, (MarkdownStyleSheet, MarkdownStyleSheet)>(32);

typedef RaftMessageWebLinkActions = ({
  VoidCallback openExternal,
  ValueChanged<Offset> openMenu,
});

/// Markdown and native Mermaid rendering. HTML is kept as text by the Markdown
/// parser. Diagram callbacks, scripts and remote resources are never executed.
class RaftMessageBody extends StatelessWidget {
  const RaftMessageBody({
    super.key,
    required this.content,
    this.onLink,
    this.webLinkActions,
    this.references = const [],
    this.taskHref,
    this.fontSize,
    this.foregroundColor,
    this.documentMode = false,
    this.mountedMessage = false,
    this.onCopyCode,
    this.onExportDiagram,
    this.exportMode = false,
    this.referenceAppearance,
    this.knownTaskNumber,
    this.lineHeight,
    this.enableProseSelection = true,
    this.joinsAmbientSelection = false,
    this.compactSemantics = false,
    this.searchHighlight,
    this.quotePassage,
    this.permalinkAppearance,
    this.permalinkKey,
    this.inlineLinkBuilder,
    this.afterLinkBlockBuilder,
    this.messagePipeline = false,
  });

  /// Web `MessageItem`: the body goes through the message passes (tokens,
  /// `<target>` refs, repair of generated Markdown), not just the shared
  /// Markdown renderer.
  final bool messagePipeline;

  /// Changes whenever [permalinkAppearance] would answer differently (the
  /// markdown subtree only rebuilds on a changed key).
  final Object? permalinkKey;
  final Widget? Function(BuildContext, String)? inlineLinkBuilder;
  final Widget? Function(BuildContext, String)? afterLinkBlockBuilder;

  static Iterable<String> bareLinks(String content) sync* {
    final inputs = _treeInputs(
      content,
      documentMode: false,
      messagePipeline: true,
      references: const [],
      taskHref: null,
      knownTaskNumber: null,
    );
    for (final chunk in _splitBody(content)) {
      if (!chunk.markdown) continue;
      for (final node in _parseMarkdown(chunk.text, inputs)) {
        yield* _markdownBareLinks(node, eligibleBlockOnly: false);
      }
    }
  }

  static List<List<RaftMessageSemanticsLink>> semanticsLinkGroups(
    String content, {
    required List<RaftTextReference> references,
    required String Function(int)? taskHref,
    required bool Function(int)? knownTaskNumber,
  }) {
    final inputs = _treeInputs(
      content,
      documentMode: false,
      messagePipeline: true,
      references: references,
      taskHref: taskHref,
      knownTaskNumber: knownTaskNumber,
    );
    final chunks = _bodyChunkCache.putIfAbsent(
      content,
      () => _splitBody(content),
    );
    return [
      for (final chunk in chunks)
        if (chunk.markdown)
          if (raftTreeSemanticsLinks(_parseMarkdown(chunk.text, inputs))
              case final links when links.isNotEmpty)
            links,
    ];
  }

  /// Web MessageItem `a` renderer for Raft message permalinks: the chip for a
  /// link to a message of this server (label, tap), or null for an ordinary
  /// link.
  final RaftReferenceAppearance? Function(String href)? permalinkAppearance;

  /// Web `threadSearchHighlightQuery`: prose and inline-code occurrences of this
  /// (trimmed, case-insensitive) query get the `<mark>` treatment; links,
  /// mentions and fenced code stay as they are.
  final String? searchHighlight;

  /// A verified excerpt from a quote jump. Marks only an unambiguous passage
  /// in rendered prose and yields to an active search.
  final String? quotePassage;

  /// Prepares immutable Markdown and code caches without mounting widgets.
  ///
  /// Callers should schedule one message at a time while input is idle.
  /// [references], [taskHref], and [knownTaskNumber] must be the same accepted
  /// projections used for rendering; they never initiate reads or translations.
  static void prepareCache({
    required String content,
    required RaftTokens tokens,
    List<RaftTextReference> references = const [],
    String Function(int)? taskHref,
    bool Function(int)? knownTaskNumber,
    double fontSize = 14,
    bool messagePipeline = false,
  }) {
    final inputs = _treeInputs(
      content,
      documentMode: false,
      messagePipeline: messagePipeline,
      references: references,
      taskHref: taskHref,
      knownTaskNumber: knownTaskNumber,
    );
    final chunks = _bodyChunkCache.putIfAbsent(
      content,
      () => _splitBody(content),
    );
    final style = raftCodeSpanStyle(tokens, fontSize);
    for (final chunk in chunks) {
      if (chunk.markdown) {
        _parseMarkdown(chunk.text, inputs);
      } else if (!chunk.mermaid) {
        raftCodeSpan(chunk.text, chunk.language, style, dark: tokens.dark);
      }
    }
  }

  /// Inside a compact timeline row whose label already announces the text:
  /// prose contributes only its links (see [RaftMessageProseSemantics]).
  final bool compactSemantics;

  /// Optional prose line height (px) for non-message surfaces.
  final double? lineHeight;

  /// Interactive containers such as an anchored comment button own taps.
  /// Ordinary message/document bodies retain their selection region.
  final bool enableProseSelection;

  /// Joins the selection area above instead of opening its own, so a list of
  /// bodies (the blocks of a long document) selects and copies as one.
  final bool joinsAmbientSelection;
  final String content;

  /// Chip/text treatment for an identity-backed reference href (Web
  /// MessageItem markdown `a` renderer); null keeps a plain link.
  final RaftReferenceAppearance? Function(String href)? referenceAppearance;

  /// Web `knownTaskNumbers`: bare `#N` links only for loaded tasks.
  final bool Function(int number)? knownTaskNumber;
  final Future<void> Function(String)? onCopyCode;
  final Future<void> Function(String, Uint8List)? onExportDiagram;
  final double? fontSize;
  final Color? foregroundColor;
  final bool documentMode;
  final bool mountedMessage;
  final bool exportMode;
  final List<RaftTextReference> references;
  final String Function(int)? taskHref;
  final ValueChanged<String>? onLink;
  final RaftMessageWebLinkActions? Function(String href)? webLinkActions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fontSize =
        this.fontSize ??
        (mountedMessage && !documentMode
            ? RaftMessageSizeTier.md.bodySizeFor(t)
            : 14.0);
    // A host without its own handler gets the app's (Web `MarkdownLink`); an
    // export render stays inert.
    final onLink =
        this.onLink ?? (exportMode ? null : RaftLinkScope.handlerOf(context));
    final inputs = _treeInputs(
      content,
      documentMode: documentMode,
      messagePipeline: messagePipeline,
      references: references,
      taskHref: taskHref,
      knownTaskNumber: knownTaskNumber,
    );
    final chunks = _bodyChunkCache.putIfAbsent(
      content,
      () => _splitBody(content),
    );
    final blockLimit =
        mountedMessage &&
            !documentMode &&
            !exportMode &&
            chunks.length == 1 &&
            Directionality.of(context) == TextDirection.ltr
        ? RaftMessageBlockLimit.maybeOf(context)
        : null;
    final search = raftNormalizeSearchHighlight(searchHighlight);
    final highlight = switch ((search, quotePassage, chunks)) {
      ('', final String passage, [final chunk]) when chunk.markdown =>
        _quotePassageQuery(passage, _parseMarkdown(chunk.text, inputs)),
      _ => search,
    };
    final recipe = MessageContentRecipe(
      t,
      fontSize: fontSize,
      lineHeight: lineHeight,
      document: documentMode,
      mountedMessage: mountedMessage,
      foreground: foregroundColor,
    );
    (MarkdownStyleSheet, MarkdownStyleSheet)? styleSheets;
    (MarkdownStyleSheet, MarkdownStyleSheet) resolveStyleSheets() =>
        styleSheets ??= _styleSheetCache.putIfAbsent(
          _StyleSheetKey(
            Theme.of(context),
            MediaQuery.textScalerOf(context),
            fontSize,
            lineHeight,
            documentMode,
            mountedMessage,
            foregroundColor,
          ),
          () {
            final own = recipe.stylesheet(context);
            // MarkdownBody: kFallbackStyle(context).merge(styleSheet).
            return (
              own,
              MarkdownStyleSheet.fromTheme(Theme.of(context))
                  .copyWith(textScaler: MediaQuery.textScalerOf(context))
                  .merge(own),
            );
          },
        );
    final anchorBuilder = documentMode
        ? RaftMarkdownAnchorFragment.of(context)?.builder()
        : null;
    final delegateTouch =
        compactSemantics &&
        RaftMessageSemanticsScope.maybeOf(context)?.mergeInlineActions == true;
    final builders = <String, MarkdownElementBuilder>{
      'a': _MessageLinkBuilder(
        onLink,
        referenceAppearance,
        permalinkAppearance: permalinkAppearance,
        inlineLinkBuilder: inlineLinkBuilder,
        delegateTouch: delegateTouch,
        webLinkActions: webLinkActions,
      ),
      'code': _MessageInlineCodeBuilder(highlight: highlight),
      raftMathDisplayTag: _DisplayMathBuilder(recipe.body),
      if (highlight.isNotEmpty) 'mark': _SearchMarkBuilder(t),
    };
    final bulletStyle = recipe.body;
    final indent = documentMode
        ? MessageContentPrimitive.documentListIndent
        : MessageContentPrimitive.compactListIndent;
    // A compact row's label announces the prose; only its links stay.
    Widget compactProse(String markdown, Widget block) => compactSemantics
        ? RaftMessageProseSemantics(
            links: raftTreeSemanticsLinks(_parseMarkdown(markdown, inputs)),
            onLink: onLink,
            child: block,
          )
        : block;
    final proseSelection =
        enableProseSelection && chunks.any((c) => c.markdown || !c.mermaid);
    Widget selectable(Widget block) =>
        proseSelection ? SelectionContainer.disabled(child: block) : block;
    Widget anchoredOther(String text, Widget child) =>
        anchorBuilder?.wrapOther(
          text,
          _JoinedSelection(separator: '', child: child),
        ) ??
        child;
    final blocks = <Widget>[
      for (final chunk in chunks)
        if (chunk.markdown)
          compactProse(
            chunk.text,
            _RaftMarkdown(
              data: chunk.text,
              blockWrapper: anchorBuilder?.wrap(chunk.text),
              afterLinkBlockBuilder: afterLinkBlockBuilder,
              blockLimit: blockLimit,
              treeInputs: inputs,
              styleSheet: resolveStyleSheets().$1,
              resolvedStyleSheet: resolveStyleSheets().$2,
              joinSelection: proseSelection,
              searchHighlight: highlight,
              builderKey: permalinkKey,
              builders: builders,
              paddingBuilderFactory: () => recipe.headingPadding(chunk.text),
              onTapLink: (_, href, _) {
                if (href != null) onLink?.call(href);
              },
              // Web copies a list without its markers.
              bulletBuilder: (parameters) => SelectionContainer.disabled(
                child: RaftMarkdownListMarker(
                  orderedIndex: parameters.style == BulletStyle.orderedList
                      ? parameters.index
                      : null,
                  indent: indent,
                  style: bulletStyle,
                ),
              ),
            ),
          )
        else
          // A code block's text joins the message selection (Web selects
          // through it); a diagram's labels never do. Both keep their copy
          // and export controls out of the selection.
          chunk.mermaid
              ? selectable(
                  raftMessageTapControlRegion(
                    RaftMermaidBlock(
                      source: chunk.text,
                      onCopy: onCopyCode,
                      onExport: onExportDiagram,
                      exportMode: exportMode,
                    ),
                  ),
                )
              : anchoredOther(
                  chunk.text,
                  raftMessageTapControlRegion(
                    RaftCodeBlock(
                      code: chunk.text,
                      language: chunk.language,
                      onCopy: onCopyCode,
                      exportMode: exportMode,
                      fontSize: fontSize,
                      lineHeight: recipe.body.height == null
                          ? null
                          : recipe.body.height! * recipe.body.fontSize!,
                      joinsSelection: proseSelection,
                      collapseHeight:
                          mountedMessage && !documentMode && !exportMode
                          ? RaftMessageBlockLimit.maybeOf(context)?.height
                          : null,
                    ),
                  ),
                ),
    ];
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
    if (!proseSelection) return column;
    // A copy keeps the line break between the message's blocks.
    final body = _JoinedSelection(separator: '\n', child: column);
    if (joinsAmbientSelection) return body;
    // One selection region per message: prose blocks before and after a
    // code block share it, and a row mounts one region instead of several.

    final quote = mountedMessage
        ? RaftSelectionShortcutScope.maybeOf(context)
        : null;
    return RaftSelectionArea(
      onSelectionChanged: documentMode
          ? RaftMarkdownAnchorFragment.of(context)?.selectionChanged
          : null,
      // Desktop context menus belong to the message host; a touch selection
      // keeps the platform Copy / Select all toolbar.
      contextMenuBuilder: RaftSelectionArea.touchToolbarOnly,
      // Web MessageSelectionShortcut: a mouse selection offers Quote / Copy.
      shortcut: quote == null
          ? null
          : RaftSelectionShortcut(onQuote: quote.onQuote),
      // The region is its child's box and the body is as wide as its widest
      // line, so a mouse drag starting in the blank space beside a short
      // message (a lone link) began outside any selectable region. On desktop
      // fill the width like a Web block (`Align` only expands when the width
      // is bounded). Phones keep the blank space for the row: a long press
      // there opens the message menu, a long press on text selects.
      child: switch (defaultTargetPlatform) {
        TargetPlatform.macOS ||
        TargetPlatform.windows ||
        TargetPlatform.linux => Align(
          alignment: Alignment.topLeft,
          heightFactor: 1,
          child: body,
        ),
        _ => body,
      },
    );
  }
}

/// Web `li` carries `mb-0.5` (2px) while MarkdownBuilder separates every block
/// child, list items included, by `blockSpacing`. Rewrites the spacer between
/// two list-item rows (a Column of `[li, spacer, li, ...]`, li = Row whose
/// first child is the bullet slot) to [listItemGap], through nested lists.
const _listItemGap = 2.0;

/// Rebuilds a Markdown row or column without changing its widget type or layout.
Widget _withMarkdownFlexChildren(Flex widget, List<Widget> children) {
  final create = widget is Row ? Row.new : Column.new;
  return create(
    key: widget.key,
    mainAxisAlignment: widget.mainAxisAlignment,
    mainAxisSize: widget.mainAxisSize,
    crossAxisAlignment: widget.crossAxisAlignment,
    textDirection: widget.textDirection,
    verticalDirection: widget.verticalDirection,
    textBaseline: widget.textBaseline,
    children: children,
  );
}

Widget _tightenListItemGaps(Widget widget, double blockSpacing) {
  if (widget is RaftMarkdownAnchorBlock)
    return widget.withChild(_tightenListItemGaps(widget.child, blockSpacing));
  bool isSpacer(Widget w) => w is SizedBox && w.height == blockSpacing;
  bool isItem(Widget w) =>
      w is Row && w.children.length == 2 && w.children.first is SizedBox;
  if (widget is Column) {
    final kids = widget.children;
    final list =
        kids.length >= 3 &&
        kids.length.isOdd &&
        [
          for (var i = 0; i < kids.length; i++)
            i.isEven ? isItem(kids[i]) : isSpacer(kids[i]),
        ].every((ok) => ok);
    return _withMarkdownFlexChildren(widget, [
      for (var i = 0; i < kids.length; i++)
        if (list && i.isOdd)
          const SizedBox(height: _listItemGap)
        else
          _tightenListItemGaps(kids[i], blockSpacing),
    ]);
  }
  if (widget is Row && isItem(widget)) {
    final content = widget.children.last;
    return _withMarkdownFlexChildren(widget, [
      widget.children.first,
      content is Flexible
          ? Flexible(
              key: content.key,
              flex: content.flex,
              fit: content.fit,
              child: _tightenListItemGaps(content.child, blockSpacing),
            )
          : content,
    ]);
  }
  return widget;
}

/// Selection container whose children's copied text is joined by [separator].
///
/// A plain selection area concatenates what its selectables copy, so two
/// paragraphs (or two list items) came out glued together ("Heading textPlain
/// ..."); a browser copies a line break between blocks.
class _JoinedSelection extends StatefulWidget {
  const _JoinedSelection({required this.separator, required this.child});
  final String separator;
  final Widget child;

  @override
  State<_JoinedSelection> createState() => _JoinedSelectionState();
}

class _JoinedSelectionState extends State<_JoinedSelection> {
  late _JoinedDelegate delegate = _JoinedDelegate(widget.separator);
  Set<SelectionContainerDelegate>? tracked;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    tracked?.remove(delegate);
    tracked = RaftMarkdownAnchorBlock.delegatesOf(context)?..add(delegate);
  }

  @override
  void didUpdateWidget(_JoinedSelection old) {
    super.didUpdateWidget(old);
    delegate.separator = widget.separator;
  }

  @override
  void dispose() {
    tracked?.remove(delegate);
    delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionContainer(delegate: delegate, child: widget.child);
}

class _JoinedDelegate extends StaticSelectionContainerDelegate {
  _JoinedDelegate(this.separator);
  String separator;

  @override
  SelectionResult handleSelectionEdgeUpdate(SelectionEdgeUpdateEvent event) {
    final result = super.handleSelectionEdgeUpdate(event);
    if (!hasSize) return result;
    // A horizontal Scrollable classifies an outside edge by x even when it
    // belongs to a later paragraph. Respect this block's vertical position so
    // the parent can clear inactive code selections. Keep normal child event
    // dispatch for cross-block selection and horizontal edge scrolling.
    // A kept-alive off-screen sliver child or zero-scaled ancestor reports a
    // singular paint transform; fall back to super's result when uninvertible.
    final inverse = Matrix4.tryInvert(getTransformTo(null));
    if (inverse == null) return result;
    final point = MatrixUtils.transformPoint(inverse, event.globalPosition);
    if (point.dy < 0) return SelectionResult.previous;
    if (point.dy > containerSize.height) return SelectionResult.next;
    return result;
  }

  /// A container with no selection reports null (the region treats that as
  /// "nothing here"); one whose children report an empty selection reports an
  /// empty one, so only non-empty parts take a separator.
  @override
  SelectedContent? getSelectedContent() {
    final parts = [
      for (final selectable in selectables)
        if (selectable.getSelectedContent()?.plainText case final text?) text,
    ];
    return selectables.isEmpty || parts.isEmpty
        ? null
        : SelectedContent(
            plainText: parts.where((p) => p.isNotEmpty).join(separator),
          );
  }
}

/// Wraps the paragraphs of a Markdown build so a copy keeps its line
/// structure: each paragraph (heading, list item text, cell, quote line) is
/// one flat '' container (its inline runs and reference chips copy side by
/// side) inside the message's '\n' container. Flat on purpose: Flutter 3.47
/// stops dispatching long-press word selection through three nested
/// containers. Layout is untouched.
Widget _joinBlock(Widget w) {
  if (w is RaftMarkdownAnchorBlock) return w.withChild(_joinBlock(w.child));
  if (_isSpacer(w)) return w;
  // Structure without text of its own: its blocks sit one level down.
  if (w is Column || w is Row || w is Padding || w is DecoratedBox) {
    return _joinBlocks(w);
  }
  // A paragraph: its inline runs and reference chips copy side by side.
  if (w is Text ||
      w is RichText ||
      w is Wrap ||
      w is SizedBox ||
      w is RaftSelectableParagraph ||
      w is RaftCssLineBox) {
    return _JoinedSelection(separator: '', child: w);
  }
  // Tables and anything else: every cell on its own line.
  return _JoinedSelection(separator: '\n', child: w);
}

/// A gap between blocks: no text, so no selection container (an empty
/// container among the blocks breaks the selection edge dispatch).
bool _isSpacer(Widget w) => w is SizedBox && w.child == null;

Widget _joinBlocks(Widget widget) {
  if (widget is Column) {
    return _withMarkdownFlexChildren(widget, [
      for (final child in widget.children) _joinBlock(child),
    ]);
  }
  if (widget is Row) {
    // A list item: marker slot, then its content (blocks of its own).
    return _withMarkdownFlexChildren(widget, [
      for (final child in widget.children)
        if (child is Flexible)
          Flexible(
            key: child.key,
            flex: child.flex,
            fit: child.fit,
            child: _joinBlock(child.child),
          )
        else
          child,
    ]);
  }
  if (widget is Padding) {
    return Padding(
      key: widget.key,
      padding: widget.padding,
      child: widget.child == null ? null : _joinBlock(widget.child!),
    );
  }
  if (widget is DecoratedBox) {
    return DecoratedBox(
      key: widget.key,
      decoration: widget.decoration,
      position: widget.position,
      child: widget.child == null ? null : _joinBlock(widget.child!),
    );
  }
  return widget;
}

/// MarkdownBody with the parse step memoised: same builder, style sheet,
/// defaults and widget output; only [md.Document.parseLines] is shared.
class _RaftMarkdown extends MarkdownBody {
  const _RaftMarkdown({
    required super.data,
    required this.treeInputs,
    required MarkdownStyleSheet super.styleSheet,
    required this.resolvedStyleSheet,
    required this.searchHighlight,
    required this.builderKey,
    required Map<String, MarkdownElementBuilder> super.builders,
    required this.paddingBuilderFactory,
    required MarkdownTapLinkCallback super.onTapLink,
    required MarkdownBulletBuilder super.bulletBuilder,
    this.joinSelection = false,
    this.blockWrapper,
    this.afterLinkBlockBuilder,
    this.blockLimit,
  }) : super(softLineBreak: true);

  /// Inside a message selection area: wrap the blocks so a copy keeps its
  /// lines ([_joinBlocks]).
  final bool joinSelection;
  final Widget Function(md.Element, Widget)? blockWrapper;
  final Widget? Function(BuildContext, String)? afterLinkBlockBuilder;
  final RaftMessageBlockLimit? blockLimit;

  /// What the tree for [data] depends on besides its source.
  final _TreeInputs treeInputs;

  /// MarkdownBody's effective sheet: Material fallback merged with
  /// [styleSheet].
  final MarkdownStyleSheet resolvedStyleSheet;

  /// Normalized thread-search query ('' when none).
  final String searchHighlight;

  /// See [RaftMessageBody.permalinkKey].
  final Object? builderKey;

  /// Heading padding builders carry per-build state, so each build gets
  /// fresh ones.
  final Map<String, MarkdownPaddingBuilder> Function() paddingBuilderFactory;

  @override
  State<MarkdownWidget> createState() => _RaftMarkdownState();
}

/// Every Markdown image goes through [RaftSizedImage]: the package default
/// (`Image.network`) decodes the whole source bitmap into the shared
/// `ImageCache`, however small the bubble that shows it is. Only `http(s)` and
/// `data:` images are shown (same as before for a message; local files and app
/// resources are not read for a remote author), and a failed load is blank.
Widget _markdownImage(Uri uri, String? title, String? alt) =>
    _MarkdownImage(uri: uri, alt: alt);

class _MarkdownImage extends StatefulWidget {
  const _MarkdownImage({required this.uri, required this.alt});
  final Uri uri;
  final String? alt;

  @override
  State<_MarkdownImage> createState() => _MarkdownImageState();
}

class _MarkdownImageState extends State<_MarkdownImage> {
  // A `data:` image is one MemoryImage per decoded payload, not per build.
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = _dataBytes();
  }

  @override
  void didUpdateWidget(_MarkdownImage old) {
    super.didUpdateWidget(old);
    if (old.uri != widget.uri) _bytes = _dataBytes();
  }

  Uint8List? _dataBytes() {
    final data = widget.uri.data;
    if (data == null || !data.mimeType.startsWith('image/')) return null;
    return data.contentAsBytes();
  }

  @override
  Widget build(BuildContext context) {
    final uri = widget.uri;
    final alt = widget.alt;
    final label = alt == null || alt.isEmpty ? null : alt;
    Widget failed(BuildContext _, Object _, StackTrace? _) =>
        const SizedBox.shrink();
    final Widget image;
    if (uri.scheme == 'http' || uri.scheme == 'https') {
      image = RaftSizedImage.network(
        uri.toString(),
        bucket: true,
        gaplessPlayback: true,
        semanticLabel: label,
        excludeFromSemantics: label == null,
        errorBuilder: failed,
      );
    } else if (_bytes != null) {
      image = RaftSizedImage.memory(
        _bytes!,
        bucket: true,
        gaplessPlayback: true,
        semanticLabel: label,
        excludeFromSemantics: label == null,
        errorBuilder: failed,
      );
    } else {
      return const SizedBox.shrink();
    }
    // An unbounded axis (a shrink-wrapped table cell) would not limit the
    // decode: bound it by the window like a bubble would be.
    return LayoutBuilder(
      builder: (context, constraints) => constraints.hasBoundedWidth
          ? image
          : ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.sizeOf(context).width,
              ),
              child: image,
            ),
    );
  }
}

class _RaftMarkdownState extends State<MarkdownWidget>
    implements MarkdownBuilderDelegate {
  _RaftMarkdown get markdown => widget as _RaftMarkdown;
  List<Widget>? children;
  final recognizers = <GestureRecognizer>[];
  late final underlines = GlobalKey();
  bool paintsDelegatedLinks = false;

  _MessageLinkBuilder? get linkBuilder =>
      widget.builders['a'] as _MessageLinkBuilder?;

  void openLink(String href) => linkBuilder?.onLink?.call(href);

  RaftMessageWebLinkActions? webLinkActionsFor(String href) =>
      linkBuilder?.webLinkActions?.call(href);

  @override
  void didChangeDependencies() {
    rebuildChildren();
    super.didChangeDependencies();
  }

  @override
  void didUpdateWidget(MarkdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data ||
        markdown.treeInputs.key !=
            (oldWidget as _RaftMarkdown).treeInputs.key ||
        widget.styleSheet != oldWidget.styleSheet ||
        markdown.searchHighlight != oldWidget.searchHighlight ||
        markdown.builderKey != oldWidget.builderKey ||
        markdown.blockWrapper != oldWidget.blockWrapper ||
        linkBuilder?.delegateTouch !=
            (oldWidget.builders['a'] as _MessageLinkBuilder?)?.delegateTouch ||
        (linkBuilder?.onLink == null) !=
            ((oldWidget.builders['a'] as _MessageLinkBuilder?)?.onLink ==
                null) ||
        (linkBuilder?.webLinkActions == null) !=
            ((oldWidget.builders['a'] as _MessageLinkBuilder?)
                    ?.webLinkActions ==
                null)) {
      rebuildChildren();
    }
  }

  @override
  void dispose() {
    disposeRecognizers();
    super.dispose();
  }

  void disposeRecognizers() {
    final current = List<GestureRecognizer>.of(recognizers);
    recognizers.clear();
    for (final recognizer in current) {
      recognizer.dispose();
    }
  }

  void rebuildChildren() {
    disposeRecognizers();
    final afterLink = markdown.afterLinkBlockBuilder;
    final seen = <String>{};
    final wrap = markdown.blockWrapper;
    final link = linkBuilder;
    final ownedLinks = link?.withRecognizers(
      recognizers,
      link.onLink == null ? null : openLink,
      link.webLinkActions == null ? null : webLinkActionsFor,
    );
    final built =
        MarkdownBuilder(
          delegate: this,
          selectable: false,
          styleSheet: markdown.resolvedStyleSheet,
          scrollbarBuilder: buildMarkdownScrollbar,
          imageDirectory: null,
          imageBuilder: _markdownImage,
          checkboxBuilder: null,
          bulletBuilder: widget.bulletBuilder,
          builders: {
            for (final entry in widget.builders.entries)
              entry.key: entry.key == 'a' && ownedLinks != null
                  ? ownedLinks
                  : entry.value,
          },
          paddingBuilders: markdown.paddingBuilderFactory(),
          inlineTextWrapper: (run) =>
              _wrapInlineText(run, alignLinks: link?.inlineLinkBuilder != null),
          blockWrapper: afterLink == null
              ? wrap
              : (element, child) {
                  final block = wrap?.call(element, child) ?? child;
                  if (!const {'p', 'ul', 'ol'}.contains(element.tag))
                    return block;
                  final cards = [
                    for (final href in _markdownBareLinks(element))
                      if (seen.add(href))
                        if (afterLink(context, href) case final card?) card,
                  ];
                  if (cards.isEmpty) return block;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: RaftScale.space(2),
                    children: [block, ...cards],
                  );
                },
          fitContent: true,
          listItemCrossAxisAlignment:
              MarkdownListItemCrossAxisAlignment.baseline,
          onSelectionChanged: null,
          onTapText: null,
          softLineBreak: true,
        ).build(
          markdown.searchHighlight.isEmpty
              ? _parseMarkdown(widget.data, markdown.treeInputs)
              : _highlightSearchNodes(
                  _parseMarkdown(widget.data, markdown.treeInputs),
                  markdown.searchHighlight,
                ),
        );
    paintsDelegatedLinks = ownedLinks?.paintsDelegatedLinks ?? false;
    final gap = markdown.resolvedStyleSheet.blockSpacing ?? 0;
    children = [
      for (final child in built)
        markdown.joinSelection
            ? _joinBlock(_tightenListItemGaps(child, gap))
            : _tightenListItemGaps(child, gap),
    ];
  }

  Widget _wrapInlineText(Text run, {required bool alignLinks}) {
    final wrapped = RaftSelectableParagraph(text: run);
    if (!alignLinks) return wrapped;
    final span = run.textSpan;
    if (span == null ||
        span.visitChildren((child) => child is! _MessageInlineLinkSpan)) {
      return wrapped;
    }
    return RaftCssLineBox(
      style: span.style ?? markdown.resolvedStyleSheet.p!,
      textScaler: run.textScaler ?? MediaQuery.textScalerOf(context),
      hasInlineWidgets: true,
      child: wrapped,
    );
  }

  @override
  GestureRecognizer createLink(String text, String? href, String title) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () => widget.onTapLink?.call(text, href, title);
    recognizers.add(recognizer);
    return recognizer;
  }

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) => TextSpan(
    style: styleSheet.code,
    text: code.replaceAll(RegExp(r'\n$'), ''),
  );

  @override
  Widget build(BuildContext context) {
    final limit = markdown.blockLimit;
    final body = limit != null && children!.length > 1
        ? RaftMessageBlockList(limit: limit.height, blocks: children!)
        : children!.length == 1
        // ignore: raft_lints/avoid_render_single -- Inside the `children!.length == 1` branch; children is set in initState.
        ? children!.single
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children!,
          );

    // Ordinary prose has no extra render object or paint work. Link geometry
    // is cached until layout or Markdown output changes, never on scrolling.
    // Inline code and search marks paint their background in RaftUnderlines
    // (below the selection highlight), so they need it too.
    final paintsInline =
        paintsDelegatedLinks ||
        recognizers.any((r) => r is MessageLinkRecognizer) ||
        markdown.data.contains('`') ||
        markdown.searchHighlight.isNotEmpty;
    return paintsInline
        ? NotificationListener<ScrollNotification>(
            // A table's horizontal viewport owns a repaint boundary. Its
            // scrolling changes link transforms, but never their text layout.
            onNotification: (_) {
              context.findRenderObject()?.markNeedsPaint();
              return false;
            },
            child:
                recognizers.any(
                  (r) => r is MessageLinkRecognizer && r.faintUnderline,
                )
                // raft-ui `MarkdownLink`: the underline turns full under a mouse.
                ? MouseRegion(
                    opaque: false,
                    onHover: (e) => raftUpdateLinkHover(
                      underlines.currentContext?.findRenderObject(),
                      e.position,
                    ),
                    onExit: (_) => raftUpdateLinkHover(
                      underlines.currentContext?.findRenderObject(),
                      null,
                    ),
                    child: RaftUnderlines(key: underlines, child: body),
                  )
                : RaftUnderlines(child: body),
          )
        : body;
  }
}

Iterable<String> _markdownBareLinks(
  md.Node node, {
  bool eligibleBlockOnly = true,
}) sync* {
  if (node is! md.Element) return;
  if (eligibleBlockOnly &&
      const {
        'blockquote',
        'table',
        'pre',
        'h1',
        'h2',
        'h3',
        'h4',
        'h5',
        'h6',
      }.contains(node.tag)) {
    return;
  }
  if (node.tag == 'a') {
    final href = node.attributes['href'];
    if (href == null) return;
    final uri = Uri.tryParse(href);
    final label = Uri.tryParse(node.textContent.trim());
    if (uri != null && uri == label) yield href;
    return;
  }
  for (final child in node.children ?? const <md.Node>[]) {
    yield* _markdownBareLinks(child, eligibleBlockOnly: eligibleBlockOnly);
  }
}

mixin _BlockCopyFeedback<T extends StatefulWidget> on State<T> {
  bool copied = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Block copy/export feedback is cleared by a successful copy, a source change or a new export attempt.
  String? copyError;
  int revision = 0;
  Timer? _copiedTimer;

  void invalidateCopyFeedback() {
    revision++;
    _copiedTimer?.cancel();
  }

  void resetCopyFeedback() {
    invalidateCopyFeedback();
    copied = false;
    copyError = null;
  }

  Future<void> copyText(
    String Function() currentSource,
    Future<void> Function(String)? onCopy,
  ) async {
    final current = revision, source = currentSource();
    try {
      if (onCopy != null) {
        await onCopy(source);
      } else {
        await Clipboard.setData(ClipboardData(text: source));
      }
      if (!mounted || current != revision || source != currentSource()) return;
      setState(() {
        copied = true;
        copyError = null;
      });
      _copiedTimer?.cancel();
      _copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && current == revision) setState(() => copied = false);
      });
    } catch (_) {
      if (mounted && current == revision) {
        setState(() => copyError = 'Could not copy code.');
      }
    }
  }
}

class RaftMermaidBlock extends StatefulWidget {
  const RaftMermaidBlock({
    super.key,
    required this.source,
    this.onCopy,
    this.onExport,
    this.exportMode = false,
  });
  final bool exportMode;
  final String source;
  final Future<void> Function(String)? onCopy;
  final Future<void> Function(String, Uint8List)? onExport;
  @override
  State<RaftMermaidBlock> createState() => _RaftMermaidBlockState();
}

/// Web 1.24 `mermaidViewMemory.ts`: a diagram shown as Code stays Code when
/// its row is rebuilt (scrolled away and back), for the session; only the
/// non-default view is kept, the 500 most recent.
final _mermaidCodeView = <String>{};

class _RaftMermaidBlockState extends State<RaftMermaidBlock>
    with _BlockCopyFeedback<RaftMermaidBlock> {
  late bool showSource = _mermaidCodeView.contains(widget.source);
  double zoom = 1;
  Offset pan = Offset.zero;
  core.RenderScene? scene;
  bool? renderedDark;
  DialogRoute<void>? expandedRoute;
  NavigatorState? expandedNavigator;
  void closeExpanded() {
    final route = expandedRoute, navigator = expandedNavigator;
    expandedRoute = null;
    expandedNavigator = null;
    if (route != null && navigator != null) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot deferral out of a build or notification; the callback does not schedule another microtask itself.
      scheduleMicrotask(() {
        if (navigator.mounted && route.isActive) navigator.removeRoute(route);
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = RaftTokens.of(context).dark;
    if (renderedDark != dark) {
      closeExpanded();
      revision++;
      scene = null;
      renderedDark = dark;
    }
  }

  @override
  void didUpdateWidget(RaftMermaidBlock old) {
    super.didUpdateWidget(old);
    if (old.source != widget.source) {
      closeExpanded();
      resetCopyFeedback();
      scene = null;
      zoom = 1;
      pan = Offset.zero;
    }
  }

  @override
  void dispose() {
    invalidateCopyFeedback();
    closeExpanded();
    super.dispose();
  }

  Widget sourceText() => Semantics(
    label: widget.source,
    excludeSemantics: true,
    child: SelectableText(
      widget.source,
      contextMenuBuilder: RaftTextSelectionToolbar.editableText,
      style: TextStyle(
        fontFamily: RaftTokens.of(context).monoFont,
        fontSize: 14,
        height: 20 / 14,
        color: RaftCodeRecipe(RaftTokens.of(context)).foreground,
      ),
    ),
  );
  Widget diagram() {
    final current = revision;
    final content = widget.source;
    final dark = RaftTokens.of(context).dark;
    return MermaidDiagram(
      source: widget.source,
      theme: raftMermaidTheme(dark: RaftTokens.of(context).dark),
      semanticNodes: true,
      keepLastGoodSceneOnError: false,
      onSceneChanged: (value) {
        if (mounted &&
            current == revision &&
            content == widget.source &&
            renderedDark == dark) {
          setState(() => scene = value);
        }
      },
      errorBuilder: (context, error) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          RaftIcon(
            RaftGlyph.image,
            size: 32,
            color: RaftTokens.of(context).muted,
          ),
          const SizedBox(height: 8),
          Text(
            raftText(context, "Couldn't render this diagram"),
            style: TextStyle(fontSize: 14, color: RaftTokens.of(context).muted),
          ),
        ],
      ),
    );
  }

  Future<void> copy() => copyText(() => widget.source, widget.onCopy);

  Future<void> export(String extension) async {
    if (widget.onExport == null) return;
    final current = revision;
    final content = widget.source;
    final dark = RaftTokens.of(context).dark;
    // A new attempt answers the previous failure ("Could not copy code." or
    // "Could not export diagram."); a success must not leave it showing.
    if (copyError != null) setState(() => copyError = null);
    try {
      final Uint8List bytes;
      if (extension == 'mmd') {
        bytes = Uint8List.fromList(utf8.encode(content));
      } else {
        final rendered = scene;
        if (rendered == null) return;
        bytes = extension == 'png'
            ? await renderSceneToPng(rendered)
            : Uint8List.fromList(
                utf8.encode(
                  core
                      .renderSceneToSvg(rendered)
                      .replaceAll(RegExp(r'<a\s[^>]*>|</a>'), ''),
                ),
              );
      }
      try {
        if (!mounted ||
            current != revision ||
            content != widget.source ||
            dark != RaftTokens.of(context).dark) {
          return;
        }
        await widget.onExport!(extension, bytes);
      } finally {
        bytes.fillRange(0, bytes.length, 0);
      }
    } catch (_) {
      if (mounted && current == revision) {
        setState(() => copyError = 'Could not export diagram.');
      }
    }
  }

  void expand() {
    if (expandedRoute?.isActive ?? false) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierColor: Colors.transparent,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (dialogContext) =>
          RaftMermaidFullscreen(onClose: closeExpanded, diagram: diagram()),
    );
    expandedRoute = route;
    expandedNavigator = navigator;
    navigator.push(route).whenComplete(() {
      if (identical(expandedRoute, route)) {
        expandedRoute = null;
        expandedNavigator = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftCodeRecipe(t);
    final surface = recipe.background;
    final border = t.colors['line'] ?? t.line;
    final height = (MediaQuery.sizeOf(context).height * .5).clamp(320.0, 560.0);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Container(
        key: const ValueKey('mermaid-container'),
        width: double.infinity,
        decoration: BoxDecoration(
          color: surface,
          border: Border.all(color: border, width: t.border),
          borderRadius: recipe.radius,
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.exportMode)
                _MermaidToolbar(
                  showSource: showSource,
                  copied: copied,
                  valid: scene != null,
                  onSource: (value) => setState(() {
                    showSource = value;
                    _mermaidCodeView.remove(widget.source);
                    if (value) {
                      _mermaidCodeView.add(widget.source);
                      if (_mermaidCodeView.length > 500) {
                        _mermaidCodeView.remove(_mermaidCodeView.first);
                      }
                    }
                  }),
                  onCopy: copy,
                  onExpand: expand,
                  onZoom: (factor) =>
                      setState(() => zoom = (zoom * factor).clamp(.05, 8)),
                  onExport: widget.onExport == null ? null : export,
                ),
              if (copyError != null)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(raftText(context, copyError!)),
                  ),
                ),
              if (showSource)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 48, 12),
                  child: sourceText(),
                )
              else
                SizedBox(
                  key: const ValueKey('mermaid-viewport'),
                  height: height,
                  width: double.infinity,
                  child: ClipRect(
                    child: GestureDetector(
                      onPanUpdate: (details) =>
                          setState(() => pan += details.delta),
                      child: Center(
                        child: Transform.translate(
                          offset: pan,
                          child: Transform.scale(
                            scale: zoom,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: diagram(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MermaidToolbar extends StatelessWidget {
  const _MermaidToolbar({
    required this.showSource,
    required this.copied,
    required this.valid,
    required this.onSource,
    required this.onCopy,
    required this.onExpand,
    required this.onZoom,
    this.onExport,
  });
  final bool showSource, copied, valid;
  final ValueChanged<bool> onSource;
  final VoidCallback onCopy, onExpand;
  final ValueChanged<double> onZoom;
  final ValueChanged<String>? onExport;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final tabRecipe = RaftControlRecipe(
          t,
          kind: RaftControlKind.tab,
          visualHeight: RaftMetrics.buttonXs,
        );
        double tabWidth(String label) {
          final painter = TextPainter(
            text: TextSpan(
              text: raftText(context, label),
              style: tabRecipe.textStyle,
            ),
            textDirection: Directionality.of(context),
            textScaler: MediaQuery.textScalerOf(context),
          )..layout();
          final width =
              painter.width +
              tabRecipe.padding.horizontal +
              tabRecipe.iconSize +
              4 +
              2 * tabRecipe.side().width;
          painter.dispose();
          return width;
        }

        final toolbarRecipe = RaftMermaidToolbarRecipe(
          viewportWidth: raftBreakpointWidth(context),
          availableWidth: constraints.maxWidth,
          density: RaftDensityScope.of(context),
          showSource: showSource,
          diagramTabWidth: tabWidth('Diagram'),
          sourceTabWidth: tabWidth('Code'),
        );
        final desktop = toolbarRecipe.desktop;
        final line = t.colors['line'] ?? t.line;
        Widget control(
          RaftGlyph icon,
          String tooltip,
          VoidCallback? action, {
          String? label,
          bool selected = false,
          bool ownTooltip = true,
        }) {
          if (label == null) {
            return RaftIconButton(
              glyph: icon,
              tooltip: ownTooltip ? tooltip : null,
              onPressed: action,
              // Web 1.24 MermaidToolbar: `size="icon-md"` (was icon-sm).
              visualSize: RaftMermaidToolbarRecipe.iconButton,
              minimumTargetSize: toolbarRecipe.targetSize(
                RaftMermaidToolbarRecipe.iconButton,
              ),
              glyphSize: RaftMetrics.iconMd,
              variant: RaftControlVariant.outline,
            );
          }
          return RaftControl(
            key: ValueKey((icon, desktop)),
            kind: RaftControlKind.tab,
            selected: selected,
            shadow: true,
            onPressed: action,
            tooltip: raftText(context, tooltip),
            visualHeight: toolbarRecipe.tabVisualHeight,
            visualWidth: desktop ? null : RaftMetrics.buttonSm,
            padding: desktop ? null : EdgeInsets.zero,
            minimumTargetSize: toolbarRecipe.targetSize(
              toolbarRecipe.tabVisualHeight,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RaftIcon(icon, size: 13),
                if (desktop) ...[
                  const SizedBox(width: 4),
                  Text(raftText(context, label)),
                ],
              ],
            ),
          );
        }

        final wrap = toolbarRecipe.wrap;
        final controls = <Widget>[
          control(
            RaftGlyph.image,
            'Show Diagram',
            () => onSource(false),
            label: 'Diagram',
            selected: !showSource,
          ),
          SizedBox(width: toolbarRecipe.gap),
          control(
            RaftGlyph.code2,
            'Show Source',
            () => onSource(true),
            label: 'Code',
            selected: showSource,
          ),
          if (!wrap) const Spacer(),
          if (!showSource && desktop) ...[
            control(
              RaftGlyph.zoomOut,
              'Zoom Mermaid Diagram Out',
              valid ? () => onZoom(1 / 1.2) : null,
            ),
            SizedBox(width: toolbarRecipe.gap),
            control(
              RaftGlyph.zoomIn,
              'Zoom Mermaid Diagram In',
              valid ? () => onZoom(1.2) : null,
            ),
            SizedBox(width: toolbarRecipe.gap),
          ],
          control(
            copied ? RaftGlyph.check : RaftGlyph.copy,
            copied ? 'Copied' : 'Copy Code',
            onCopy,
          ),
          SizedBox(width: toolbarRecipe.gap),
          RaftDropdownMenu(
            key: const ValueKey('mermaid-download-menu'),
            kind: RaftMenuKind.dropdownMenu,
            align: RaftDropdownAlign.end,
            enabled: onExport != null,
            label: raftText(context, 'Download Mermaid Diagram'),
            tooltip: raftText(context, 'Download Mermaid Diagram'),
            entries: [
              RaftMenuEntry(
                label: raftText(context, 'Download Source'),
                glyph: RaftGlyph.code2,
                onPressed: onExport == null ? null : () => onExport!('mmd'),
              ),
              RaftMenuEntry(
                label: raftText(context, 'Download PNG'),
                glyph: RaftGlyph.download,
                onPressed: valid && onExport != null
                    ? () => onExport!('png')
                    : null,
              ),
              RaftMenuEntry(
                label: raftText(context, 'Download SVG'),
                glyph: RaftGlyph.download,
                onPressed: valid && onExport != null
                    ? () => onExport!('svg')
                    : null,
              ),
            ],
            triggerBuilder: (context, focusNode, onPressed) => RaftButton(
              key: const ValueKey('mermaid-download-trigger'),
              focusNode: focusNode,
              uiVariant: RaftButtonVariant.outline,
              uiSize: RaftButtonSize.iconMd,
              visualHeight: RaftMermaidToolbarRecipe.iconButton,
              visualWidth: RaftMermaidToolbarRecipe.iconButton,
              minimumTargetSize: toolbarRecipe.targetSize(
                RaftMermaidToolbarRecipe.iconButton,
              ),
              glyph: RaftGlyph.download,
              glyphSize: RaftMetrics.iconMd,
              tooltip: raftText(context, 'Download Mermaid Diagram'),
              onPressed: onPressed,
            ),
          ),
          if (!showSource) ...[
            SizedBox(width: toolbarRecipe.gap),
            control(
              RaftGlyph.maximize2,
              'Expand Diagram',
              valid ? onExpand : null,
            ),
          ],
        ];
        return Container(
          key: const ValueKey('mermaid-toolbar'),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: line, width: t.border),
            ),
          ),
          padding: RaftMermaidToolbarRecipe.inset,
          child: wrap
              ? Wrap(
                  spacing: 0,
                  runSpacing: toolbarRecipe.gap,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: controls,
                )
              : Row(children: controls),
        );
      },
    );
  }
}

/// Message InlineCode is a splittable text run with CSS px-1 padding, not
/// an indivisible chip. Empty placeholders add layout space without changing
/// authored code or the text returned by selection and accessibility.
class _MessageInlineCodeBuilder extends MarkdownElementBuilder {
  _MessageInlineCodeBuilder({this.highlight = ''});

  /// Normalized thread-search query: matches in the code text get the mark.
  final String highlight;
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    dynamic element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    if (element is md.Element && raftIsInlineMath(element)) {
      // Web InlineMath: the formula sits in the prose, not in code style.
      return Text.rich(
        raftInlineMathSpan(
          element.textContent,
          parentStyle ?? DefaultTextStyle.of(context).style,
        ),
      );
    }
    final style = (parentStyle ?? DefaultTextStyle.of(context).style).merge(
      preferredStyle,
    );
    final (metrics, height) = _inlineCodeMetrics(
      style,
      Directionality.of(context),
      MediaQuery.textScalerOf(context),
    );
    InlineSpan padding() => WidgetSpan(
      alignment: PlaceholderAlignment.baseline,
      baseline: TextBaseline.alphabetic,
      child: ExcludeSemantics(
        child: Baseline(
          baseline: metrics.baseline,
          baselineType: TextBaseline.alphabetic,
          // Transparent: the run background is a [RaftBackgroundSpan]
          // (below the selection highlight).
          child: SizedBox(width: 4, height: height),
        ),
      ),
    );
    // The background is painted by RaftUnderlines below the paragraph's
    // selection highlight; TextStyle.backgroundColor would cover it.
    final code = style.copyWith(backgroundColor: Colors.transparent);
    return Text.rich(
      RaftBackgroundSpan(
        background: style.backgroundColor ?? Colors.transparent,
        // raft-ui `InlineCode`: `rounded-sticker` 4 and `py-px` (Raft look).
        radius: 4,
        verticalInset: 1,
        children: [
          padding(),
          highlight.isEmpty
              ? TextSpan(text: element.textContent as String, style: code)
              : TextSpan(
                  children: _searchSpans(
                    context,
                    element.textContent as String,
                    highlight,
                    code,
                  ),
                ),
          padding(),
        ],
      ),
    );
  }
}

/// Web DisplayMath for `$$` on its own lines (raftMathDisplayTag).
class _DisplayMathBuilder extends MarkdownElementBuilder {
  _DisplayMathBuilder(this.style);
  final TextStyle style;

  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) => raftMessageTapControlRegion(
    RaftDisplayMath(source: element.textContent, style: style),
  );
}

class _MessageInlineLinkSpan extends WidgetSpan {
  const _MessageInlineLinkSpan({required super.child})
    : super(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
      );
}

/// Inline Markdown links need an explicit focus/action widget. The upstream
/// recognizer alone is pointer-only and omits the link URL from Web semantics.
class _MessageLinkBuilder extends MarkdownElementBuilder {
  _MessageLinkBuilder(
    this.onLink,
    this.appearanceOf, {
    this.recognizers,
    this.permalinkAppearance,
    this.inlineLinkBuilder,
    this.delegateTouch = false,
    this.webLinkActions,
  });
  final ValueChanged<String>? onLink;
  final RaftReferenceAppearance? Function(String href)? appearanceOf;
  final RaftReferenceAppearance? Function(String href)? permalinkAppearance;
  final Widget? Function(BuildContext, String)? inlineLinkBuilder;
  final List<GestureRecognizer>? recognizers;
  final bool delegateTouch;
  final RaftMessageWebLinkActions? Function(String href)? webLinkActions;
  bool paintsDelegatedLinks = false;

  _MessageLinkBuilder withRecognizers(
    List<GestureRecognizer> owned,
    ValueChanged<String>? open,
    RaftMessageWebLinkActions? Function(String href)? webLinkActions,
  ) => _MessageLinkBuilder(
    open,
    appearanceOf,
    recognizers: owned,
    permalinkAppearance: permalinkAppearance,
    inlineLinkBuilder: inlineLinkBuilder,
    delegateTouch: delegateTouch,
    webLinkActions: webLinkActions,
  );

  /// A primary activation of a web link: with a platform modifier it opens
  /// the page in the system browser, otherwise through [onLink]. The actions
  /// are read now, not when the link was built.
  void _activateWebLink(String href, ValueChanged<String> open) {
    final actions = webLinkActions?.call(href);
    if (actions != null && raftLinkClickModified()) {
      actions.openExternal();
    } else {
      open(href);
    }
  }

  InlineSpan _reference(
    BuildContext context,
    String href,
    String label,
    TextStyle base,
    TextStyle? linkStyle,
  ) => raftReferenceSpan(
    context,
    label: label,
    href: href,
    base: base,
    linkStyle: linkStyle,
    appearance: appearanceOf?.call(href),
    onTap: onLink == null ? null : () => onLink!(href),
    delegateTouch: delegateTouch,
  );

  /// Returns a `Text.rich` so flutter_markdown merges the link (or the inline
  /// chip WidgetSpan) into the paragraph's single RichText; the sentence then
  /// wraps around it like CSS inline content instead of breaking the line.
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    dynamic element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final href = element.attributes['href'] as String?;
    if (href == null) return null;
    final label = element.textContent as String;
    final base = parentStyle ?? DefaultTextStyle.of(context).style;
    // Identity-backed references (`raft-ref:` hrefs) are focusable inline
    // links. An authored link label never contains one (Web v1.21.12).
    if (href.startsWith('raft-ref:')) {
      return Text.rich(
        TextSpan(
          children: [_reference(context, href, label, base, preferredStyle)],
        ),
      );
    }
    // A Raft message permalink is a reference chip, not a URL.
    final permalink = permalinkAppearance?.call(href);
    if (permalink != null) {
      return Text.rich(
        TextSpan(
          children: [
            raftReferenceSpan(
              context,
              label: label,
              href: href,
              base: base,
              linkStyle: preferredStyle,
              appearance: permalink,
              onTap:
                  onLink == null ||
                      permalink.kind == RaftReferenceKind.permalinkUnavailable
                  ? null
                  : () => onLink!(href),
              delegateTouch: delegateTouch,
            ),
          ],
        ),
      );
    }
    final inlineLink = inlineLinkBuilder?.call(context, href);
    if (inlineLink != null) {
      return Text.rich(
        _MessageInlineLinkSpan(
          child: DefaultTextStyle.merge(
            style: base,
            child: raftMessageTapControlRegion(inlineLink),
          ),
        ),
      );
    }
    final linkStyle = base.merge(preferredStyle);
    final children = (element.children as List?) ?? const [];
    // A thread-search mark is a piece of its own (see
    // [_highlightSearchNodes]); it stays a link and a single leaf span, which
    // flutter_markdown keeps as it is.
    final only = children.length == 1 ? children[0] : null;
    // raft-ui `MarkdownLink`: `text-foreground-link`, a faint
    // underline that turns full under a mouse.
    final tokens = RaftTokens.of(context);
    final faint = !(only is md.Element && only.tag == 'mark');
    final style = linkStyle.copyWith(
      decoration: TextDecoration.none,
      color: tokens.colors['foreground-link'],
    );
    if (delegateTouch) {
      final open = onLink;
      final tap = open == null
          ? null
          : RaftMessageTapLink(() => _activateWebLink(href, open));
      if (!faint) {
        return Text.rich(
          _searchMarkSpan(context, only.textContent, style, tapLink: tap),
        );
      }
      paintsDelegatedLinks = true;
      final color = style.color;
      return Text.rich(
        TextSpan(
          children: [
            for (final child in children)
              RaftMessageTapSpan(
                text: (child as md.Node).textContent,
                style: style,
                color: color?.withValues(alpha: color.a * .4),
                tapLink: tap,
              ),
          ],
        ),
      );
    }
    // A link the desktop browser can open also opens in the system browser
    // with a middle click, and a secondary click opens its web link menu.
    final webLink = webLinkActions?.call(href) != null;
    final open = onLink;
    final recognizer = MessageLinkRecognizer(faintUnderline: faint)
      ..onTap = open == null
          ? null
          : () {
              _activateWebLink(href, open);
            }
      ..onTertiaryTapUp = webLink
          ? (_) {
              webLinkActions?.call(href)?.openExternal();
            }
          : null
      ..onSecondaryTapUp = webLink
          ? (details) {
              webLinkActions?.call(href)?.openMenu(details.globalPosition);
            }
          : null;
    recognizers?.add(recognizer);
    if (only is md.Element && only.tag == 'mark') {
      return Text.rich(
        _searchMarkSpan(
          context,
          only.textContent,
          style,
          recognizer: recognizer,
        ),
      );
    }
    return Text.rich(
      TextSpan(
        children: [
          for (final child in children)
            TextSpan(
              text: (child as md.Node).textContent,
              style: style,
              recognizer: recognizer,
              mouseCursor: SystemMouseCursors.click,
              semanticsLabel: child.textContent,
            ),
        ],
      ),
    );
  }
}

final _codeHighlighter = Highlight();
final _nativeCodeLanguages = <String, Mode>{
  'bash': langBash,
  'c': langC,
  'clojure': langClojure,
  'cpp': langCpp,
  'csharp': langCsharp,
  'css': langCss,
  'dart': langDart,
  'diff': langDiff,
  'dockerfile': langDockerfile,
  'elixir': langElixir,
  'go': langGo,
  'graphql': langGraphql,
  'haskell': langHaskell,
  'java': langJava,
  'javascript': langJavascript,
  'json': langJson,
  'kotlin': langKotlin,
  'lua': langLua,
  'markdown': langMarkdown,
  'perl': langPerl,
  'php': langPhp,
  'python': langPython,
  'ruby': langRuby,
  'rust': langRust,
  'scala': langScala,
  'sql': langSql,
  'swift': langSwift,
  'typescript': langTypescript,
  'xml': langXml,
  'yaml': langYaml,
};
final _codeLanguageAliases = <String, String>{
  'c++': 'cpp',
  'cc': 'cpp',
  'cjs': 'javascript',
  'clj': 'clojure',
  'cljs': 'clojure',
  'cs': 'csharp',
  'cxx': 'cpp',
  'docker': 'dockerfile',
  'ex': 'elixir',
  'exs': 'elixir',
  'gql': 'graphql',
  'hs': 'haskell',
  'js': 'javascript',
  'kt': 'kotlin',
  'kts': 'kotlin',
  'lhs': 'haskell',
  'md': 'markdown',
  'mjs': 'javascript',
  'pl': 'perl',
  'perl5': 'perl',
  'py': 'python',
  'rb': 'ruby',
  'sh': 'bash',
  'shell': 'bash',
  'ts': 'typescript',
  'yml': 'yaml',
  'zsh': 'bash',
  'html': 'xml',
  'jsonc': 'json',
  'jsx': 'javascript',
  'tsx': 'typescript',
  'shellscript': 'bash',
};

/// Highlighted code spans are immutable and depend only on these inputs, so
/// a row that remounts, rebuilds or changes hover state reuses its tokens.
final raftCodeSpanCache =
    RaftLruCache<(String, String?, TextStyle, bool), TextSpan>(512);

/// The base style of a highlighted code span: Web `text-code-foreground`
/// (#24292e / #f0f3f6) in the Raft look, the recipe's foreground in the frozen
/// looks. Prepared bodies and mounted code blocks must agree on it (the cache
/// key), so both read it here.
TextStyle raftCodeSpanStyle(RaftTokens t, double fontSize) {
  final recipe = RaftCodeRecipe(t);
  return recipe.textStyle.copyWith(
    fontSize: fontSize,
    color:
        (t.dark ? _darkCodeTokenTheme : _lightCodeTokenTheme)['root']?.color ??
        recipe.foreground,
  );
}

TextSpan raftCodeSpan(
  String code,
  String? language,
  TextStyle style, {
  required bool dark,
}) => raftCodeSpanCache.putIfAbsent((
  code,
  language,
  style,
  dark,
), () => _highlightCode(code, language, style, dark: dark));

TextSpan _highlightCode(
  String code,
  String? language,
  TextStyle style, {
  required bool dark,
}) {
  var name = (language ?? '').trim().toLowerCase().replaceFirst(
    RegExp(r'^language-'),
    '',
  );
  name = _codeLanguageAliases[name] ?? name;
  if (code.length > 50 * 1024 ||
      code.split('\n').length > 500 ||
      !_nativeCodeLanguages.containsKey(name)) {
    return TextSpan(text: code, style: style);
  }
  try {
    _codeHighlighter.registerLanguage(name, _nativeCodeLanguages[name]!);
    final renderer = _ScopedCodeRenderer(
      style,
      dark ? _darkCodeTokenTheme : _lightCodeTokenTheme,
    );
    _codeHighlighter.highlight(code: code, language: name).render(renderer);
    return renderer.span;
  } catch (_) {
    return TextSpan(text: code, style: style);
  }
}

/// highlight.js node scopes use dotted semantic names. Its generated CSS themes
/// use underscore-suffixed class selectors; normalize those separately and
/// inherit a containing scope through unscoped token-tree nodes.
class _ScopedCodeRenderer implements HighlightRenderer {
  _ScopedCodeRenderer(this.base, this.theme);
  final TextStyle base;
  final Map<String, TextStyle> theme;
  final stack = <TextStyle>[];
  final runs = <InlineSpan>[];
  final text = StringBuffer();
  TextStyle? runStyle;

  TextSpan get span {
    flush();
    return TextSpan(style: base, children: runs);
  }

  void flush() {
    if (text.isEmpty) return;
    runs.add(TextSpan(text: text.toString(), style: runStyle));
    text.clear();
  }

  @override
  void addText(String value) {
    final tokenStyle = stack.lastOrNull ?? base;
    final style = tokenStyle == base ? null : tokenStyle;
    if (runStyle != style) {
      flush();
      runStyle = style;
    }
    text.write(value);
  }

  @override
  void openNode(DataNode node) {
    var scope = node.scope;
    TextStyle? style;
    while (scope != null) {
      style = theme[scope];
      if (style != null || !scope.contains('.')) break;
      scope = scope.substring(0, scope.lastIndexOf('.'));
    }
    stack.add((stack.lastOrNull ?? base).merge(style));
  }

  @override
  void closeNode(DataNode node) => stack.removeLast();
}

/// Native tokenization uses the same supported language names as Web. The
/// tokenizer is highlight.js, so TextMate/Shiki token equivalence is audited
/// separately from typography, surfaces and copy behavior.
class RaftCodeBlock extends StatefulWidget {
  const RaftCodeBlock({
    super.key,
    required this.code,
    this.language,
    this.onCopy,
    this.exportMode = false,
    this.fontSize = 14,
    this.lineHeight,
    this.joinsSelection = false,
    this.collapseHeight,
  });
  final String code;
  final String? language;

  /// The message body's line height (Web: `[line-height:inherit]`); Raft look
  /// only, null keeps the code recipe's own line.
  final double? lineHeight;

  /// The block sits inside a message selection area: its text is a plain
  /// selectable run of that selection (Web selects through a code block with
  /// the rest of the message) instead of a [SelectableText] with a selection
  /// of its own.
  final bool joinsSelection;
  final double? collapseHeight;
  final Future<void> Function(String)? onCopy;
  final bool exportMode;
  final double fontSize;
  @override
  State<RaftCodeBlock> createState() => _RaftCodeBlockState();
}

class _RaftCodeBlockState extends State<RaftCodeBlock>
    with _BlockCopyFeedback<RaftCodeBlock> {
  bool hovered = false, focused = false;
  bool buttonHovered = false;
  // The horizontal scroller overflows: it is then a labelled Tab stop.
  bool overflows = false;
  Future<void> copy() => copyText(() => widget.code, widget.onCopy);

  @override
  void didUpdateWidget(RaftCodeBlock old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code) resetCopyFeedback();
  }

  @override
  void dispose() {
    invalidateCopyFeedback();
    super.dispose();
  }

  // The highlighted text box depends on the code, language, theme and input.
  // Hover, focus and copy feedback rebuild the copy control, never re-run
  // tokenization or replace the selectable text widget.
  Widget? codeBox;
  Object? codeBoxKey;
  Widget buildCodeBox(RaftTokens t) {
    final touch = RaftInteraction.of(context).touch;
    final line = widget.lineHeight;
    // The cached span carries the colour and size only (what a prepared body
    // also has); the line height reaches it through the Text style.
    final spanStyle = raftCodeSpanStyle(t, widget.fontSize);
    final textStyle = spanStyle.copyWith(
      height: line != null ? line / widget.fontSize : null,
    );
    final scale = MediaQuery.textScalerOf(context);
    final key = (
      widget.code,
      widget.language,
      textStyle,
      t,
      widget.joinsSelection,
      touch,
      widget.collapseHeight,
      scale,
      Directionality.of(context),
    );
    if (codeBox != null && key == codeBoxKey) return codeBox!;
    codeBoxKey = key;
    var source = widget.code;
    var language = widget.language;
    var omittedHeight = 0.0;
    if (widget.collapseHeight case final height?) {
      final painter = TextPainter(
        text: TextSpan(text: ' ', style: textStyle),
        textScaler: scale,
        textDirection: TextDirection.ltr,
      );
      final lineHeight = painter.preferredLineHeight;
      painter.dispose();
      if (lineHeight > 0) {
        final maxLines = (height / lineHeight).ceil() + 2;
        var end = -1;
        for (var count = 0; count < maxLines; count++) {
          end = source.indexOf('\n', end + 1);
          if (end == -1) break;
        }
        if (end != -1) {
          final omittedLines = '\n'.allMatches(source, end).length;
          if (source.length > 50 * 1024 || maxLines + omittedLines > 500) {
            language = null;
          }
          omittedHeight = omittedLines * lineHeight;
          source = source.substring(0, end);
        }
      }
    }
    final span = raftCodeSpan(source, language, spanStyle, dark: t.dark);
    final text = widget.joinsSelection || touch
        ? RaftSelectableParagraph(
            text: Text.rich(
              span,
              style: textStyle,
              strutStyle: line != null
                  ? StrutStyle.fromTextStyle(textStyle)
                  : null,
              textAlign: TextAlign.left,
            ),
          )
        : SelectableText.rich(
            span,
            style: textStyle,
            textAlign: TextAlign.left,
            selectionHeightStyle: BoxHeightStyle.max,
          );
    Widget scroll = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: text,
    );
    scroll = RaftCodeScrollRegion(
      onOverflowChanged: (value) {
        if (mounted) setState(() => overflows = value);
      },
      child: scroll,
    );
    if (omittedHeight > 0) {
      scroll = Padding(
        padding: EdgeInsets.only(bottom: omittedHeight),
        child: scroll,
      );
    }
    return codeBox = Container(
      key: const ValueKey('code-container'),
      width: double.infinity,
      constraints: !widget.exportMode
          ? const BoxConstraints(minHeight: RaftCodeBlockFrame.minHeight)
          : null,
      decoration: RaftCodeBlockFrame.decoration(t),
      padding: RaftCodeBlockFrame.padding,
      // Android SelectableText eagerly wins a horizontal finger drag even
      // when its read-only EditableText does nothing with the drag. A touch
      // selection region keeps long-press/copy and lets the viewport pan.
      child: touch && !widget.joinsSelection
          ? RaftSelectionArea(child: scroll)
          : scroll,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final block = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: RaftHoverRegion(
        onEnter: (_) => setState(() => hovered = true),
        onExit: (_) => setState(() => hovered = false),
        child: Focus(
          onFocusChange: (value) => setState(() => focused = value),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  buildCodeBox(t),
                  if (!widget.exportMode)
                    Positioned(
                      right: RaftCodeBlockFrame.actionInset,
                      top: RaftCodeBlockFrame.actionInset,
                      // index.css `.r-code-copy`: hidden; row hover or
                      // focus-visible .55; its own hover or copied 1;
                      // `@media (hover: none)` (touch) always .55.
                      child: ExcludeSemantics(
                        excluding: overflows,
                        child: RaftHoverRegion(
                          onEnter: (_) => setState(() => buttonHovered = true),
                          onExit: (_) => setState(() => buttonHovered = false),
                          child: Opacity(
                            opacity: copied || buttonHovered
                                ? 1
                                : hovered ||
                                      focused ||
                                      RaftDensityScope.of(context) ==
                                          RaftDensity.touch
                                ? .55
                                : 0,
                            child: RaftCodeBlockFrame.copyButton(
                              copied: copied,
                              tooltip: copied ? 'Copied' : 'Copy Code',
                              onPressed: widget.code.isEmpty ? null : copy,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (copyError != null)
                Semantics(
                  liveRegion: true,
                  child: Text(raftText(context, copyError!)),
                ),
            ],
          ),
        ),
      ),
    );
    // One short node instead of the whole source (and a nested horizontal
    // scroll node): screen readers announce "Code block, N lines, language"
    // and activation copies the code, like the hover copy button.
    final canCopy = !widget.exportMode && widget.code.isNotEmpty;
    return Semantics(
      container: true,
      label: raftCodeBlockSemanticsLabel(context, widget.code, widget.language),
      value: copyError != null
          ? raftText(context, copyError!)
          : copied
          ? raftText(context, 'Copied')
          : null,
      liveRegion: copyError != null || copied,
      onTap: canCopy ? copy : null,
      onTapHint: canCopy ? raftText(context, 'Copy Code') : null,
      // An overflowing Raft block keeps its labelled `Code` region node (the
      // text and the copy button are excluded inside it).
      excludeSemantics: !overflows,
      child: block,
    );
  }
}

final _lightCodeTokenTheme = raftCodeTokenTheme(dark: false);
final _darkCodeTokenTheme = raftCodeTokenTheme(dark: true);

/// The source Shiki Github high contrast primitives mapped to the native
/// tokenizer's semantic scopes. Scope boundaries are independently compared.
Map<String, TextStyle> raftCodeTokenTheme({required bool dark}) {
  if (!dark) {
    return {
      for (final entry in githubTheme.entries)
        entry.key
                .split('.')
                .map((scope) => scope.replaceFirst(RegExp(r'_+$'), ''))
                .join('.'):
            entry.value,
      'root': const TextStyle(color: Color(0xff24292e)),
    };
  }
  const colors = <int, int>{
    0xffc9d1d9: 0xfff0f3f6,
    0xffff7b72: 0xffff9492,
    0xffd2a8ff: 0xffdbb7ff,
    0xff79c0ff: 0xff91cbff,
    0xffa5d6ff: 0xffaddcff,
    0xffffa657: 0xffffb757,
    0xff8b949e: 0xffbdc4cc,
    0xff7ee787: 0xff72f088,
  };
  return {
    for (final entry in githubDarkTheme.entries)
      entry.key
          .split('.')
          .map((scope) => scope.replaceFirst(RegExp(r'_+$'), ''))
          .join('.'): entry.key == 'root'
          ? const TextStyle(color: Color(0xfff0f3f6))
          : entry.value.copyWith(
              color: Color(
                colors[entry.value.color?.toARGB32()] ??
                    entry.value.color?.toARGB32() ??
                    0xfff0f3f6,
              ),
            ),
  };
}

// Space-glyph metrics per style/direction/scale, shared by every inline code
// span instead of measured again on each build.
final _inlineCodeMetricsCache =
    raftTextMetricsCache<
      (TextStyle, TextDirection, TextScaler),
      (LineMetrics, double)
    >();
(LineMetrics, double) _inlineCodeMetrics(
  TextStyle style,
  TextDirection direction,
  TextScaler scaler,
) => _inlineCodeMetricsCache.putIfAbsent((style, direction, scaler), () {
  final painter = TextPainter(
    text: TextSpan(text: ' ', style: style),
    textDirection: direction,
    textScaler: scaler,
  )..layout();
  final result = (painter.computeLineMetrics().single, painter.height);
  painter.dispose();
  return result;
});

/// Web `normalizeThreadSearchQuery`: trimmed, lower-cased.
String raftNormalizeSearchHighlight(String? query) =>
    (query ?? '').trim().toLowerCase();

final _quoteLineBreak = RegExp(r'\r\n?|\n');
final _quoteEllipsis = RegExp(r'(?:\.\.\.|…)$');
final _quoteWhitespace = RegExp(r'\s+');

String _quotePassageQuery(String excerpt, List<md.Node> nodes) {
  String normalize(String text) =>
      text.replaceAll(_quoteWhitespace, ' ').trim();
  String withoutEllipsis(String text) =>
      text.trim().replaceFirst(_quoteEllipsis, '').trim();

  // These paragraphs render the parsed text without replacing any of its
  // spans. A quote receipt carries no range to disambiguate other shapes.
  final paragraphs = <String>[];
  for (final node in nodes) {
    if (node is! md.Element || node.tag != 'p') return '';
    if (node.children case [final md.Text text] when text is! RaftClaimedText) {
      paragraphs.add(text.text);
    } else {
      return '';
    }
  }
  final quoted = normalize(withoutEllipsis(excerpt));
  if (quoted.isEmpty || !normalize(paragraphs.join('\n')).contains(quoted)) {
    return '';
  }
  // Web extractPassageHighlightPhrase marks the first nonempty excerpt line.
  final line = withoutEllipsis(excerpt.trim().split(_quoteLineBreak).first);
  final query = raftNormalizeSearchHighlight(line);
  if (query.isEmpty) return '';
  var found = false;
  for (final text in paragraphs) {
    final lower = text.toLowerCase();
    if (lower.length != text.length) return '';
    final start = lower.indexOf(query);
    if (start == -1) continue;
    final end = start + query.length;
    if (found ||
        lower.indexOf(query, start + 1) != -1 ||
        !_safeFragment(text, start, end) ||
        text.substring(start, end) != line) {
      return '';
    }
    found = true;
  }
  return found ? query : '';
}

/// Splits [text] around the case-insensitive occurrences of [query]
/// (already normalized); `null` when it never occurs.
List<(String, bool)>? _searchFragments(String text, String query) {
  if (query.isEmpty) return null;
  final lower = text.toLowerCase();
  // A lower-casing that changes the length (rare scripts) cannot map back.
  if (lower.length != text.length) return null;
  var at = lower.indexOf(query);
  if (at < 0) return null;
  final out = <(String, bool)>[];
  var cursor = 0;
  while (at >= 0) {
    final end = at + query.length;
    if (_safeFragment(text, at, end)) {
      if (at > cursor) out.add((text.substring(cursor, at), false));
      out.add((text.substring(at, end), true));
      cursor = end;
    }
    at = lower.indexOf(query, end);
  }
  if (out.isEmpty) return null;
  if (cursor < text.length) out.add((text.substring(cursor), false));
  return out;
}

bool _safeFragment(String text, int start, int end) =>
    raftSafeEditingOffset(text, start) == start &&
    raftSafeEditingOffset(text, end) == end;

/// Web MessageItemSearchMatch paints the query inside the active message.
///
/// The fill is a [RaftBackgroundSpan] (painted below the selection highlight),
/// never a [TextStyle.backgroundColor].
InlineSpan _searchMarkSpan(
  BuildContext context,
  String text,
  TextStyle base, {
  GestureRecognizer? recognizer,
  RaftMessageTapLink? tapLink,
}) {
  final t = RaftTokens.of(context);
  final tokens = t.recipeTokens;
  final style = RaftMessageItemRecipe.resolve(
    tokens: tokens,
    states: t.recipeStates(),
  ).searchMatch;
  final textStyle = base.copyWith(
    backgroundColor: Colors.transparent,
    color: style.text(tokens).color,
  );
  return RaftBackgroundSpan(
    text: tapLink == null ? text : null,
    children: tapLink == null
        ? null
        : [
            RaftMessageTapSpan(
              text: text,
              style: textStyle,
              tapLink: tapLink,
              active: false,
            ),
          ],
    recognizer: recognizer,
    mouseCursor: recognizer == null ? null : SystemMouseCursors.click,
    background: style.backgroundColor?.resolve(tokens) ?? Colors.transparent,
    radius: style.borderRadius?.topLeft.x ?? 0,
    verticalInset: style.padding.top,
    style: textStyle,
  );
}

/// Web `MessageItemSearchMatch`: [text] marked as a word searched for, as a
/// message's text marks it (a list's own search, such as the comment list's).
InlineSpan raftSearchMatchSpan(
  BuildContext context,
  String text,
  TextStyle base,
) => _searchMarkSpan(context, text, base);

List<InlineSpan> _searchSpans(
  BuildContext context,
  String text,
  String query,
  TextStyle style,
) {
  final parts = _searchFragments(text, query);
  if (parts == null) return [TextSpan(text: text, style: style)];
  return [
    for (final (part, marked) in parts)
      if (marked)
        _searchMarkSpan(context, part, style)
      else
        TextSpan(text: part, style: style),
  ];
}

/// Copies [nodes] with every text occurrence of [query] wrapped in a `mark`
/// element. Mentions, refs and block code keep their text; link labels are
/// marked (Web `highlightThreadSearchInTree`); inline code is marked by its own
/// builder.
List<md.Node> _highlightSearchNodes(
  List<md.Node> nodes,
  String query, {
  bool plain = false,
}) => [
  for (final node in nodes)
    if (node is md.Text && !plain && node is! RaftClaimedText)
      ..._markText(node.text, query)
    else if (node is md.Element &&
        node.tag == 'a' &&
        !_plainSearchElement(node) &&
        !plain &&
        node.children != null)
      // flutter_markdown flattens the spans a builder nests; a link with a
      // mark in its label is one link element per piece instead.
      for (final piece in _highlightSearchNodes(node.children!, query))
        md.Element(node.tag, [piece])..attributes.addAll(node.attributes)
    else if (node is md.Element)
      md.Element(
        node.tag,
        node.children == null
            ? null
            : _highlightSearchNodes(
                node.children!,
                query,
                plain: plain || _plainSearchElement(node),
              ),
      )..attributes.addAll(node.attributes)
    else
      node,
];

/// Web `SKIP_CODE_AND_TOKENS`: code and the refs and mentions the message
/// passes made keep their text; the label of an authored link is marked like
/// any other text.
bool _plainSearchElement(md.Element node) =>
    node.tag == 'pre' ||
    node.tag == 'code' ||
    (node.tag == 'a' &&
        (node.attributes['href'] ?? '').startsWith('raft-ref:'));

List<md.Node> _markText(String text, String query) {
  final parts = _searchFragments(text, query);
  if (parts == null) return [md.Text(text)];
  return [
    for (final (part, marked) in parts)
      if (marked) md.Element('mark', [md.Text(part)]) else md.Text(part),
  ];
}

class _SearchMarkBuilder extends MarkdownElementBuilder {
  _SearchMarkBuilder(this.tokens);
  final RaftTokens tokens;
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final style = (parentStyle ?? DefaultTextStyle.of(context).style).merge(
      preferredStyle,
    );
    return Text.rich(_searchMarkSpan(context, element.textContent, style));
  }
}
