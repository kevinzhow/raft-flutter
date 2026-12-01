import 'markdown_comment_anchors.dart';
import 'markdown_math.dart';
import 'math_formula.dart';
import 'interaction.dart';
import 'idle_work.dart';
import 'hover_region.dart';
import 'mermaid_toolbar_recipe.dart';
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
import 'tooltip.dart' show RaftTooltip;

part 'message_body_preparation.dart';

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
              for (final n in {
                for (final m in _taskNumberPattern.allMatches(source))
                  int.parse(m[1]!),
              })
                (n, taskHref(n), knownTaskNumber?.call(n) ?? false),
            ];
  static final _taskNumberPattern = RegExp(r'#([1-9][0-9]*)');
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

bool raftBodyEndsInCode(String content) {
  final chunks = _splitBody(content);
  for (final chunk in chunks.reversed) {
    if (chunk.markdown && chunk.text.trim().isEmpty) continue;
    return chunk.language != null && !chunk.mermaid;
  }
  return false;
}

final _bodyChunkCache = RaftLruCache<String, List<_BodyChunk>>(1024);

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

class RaftPreparedBody {
  const RaftPreparedBody._(this._chunks, this._trees);
  final List<_BodyChunk> _chunks;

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

class RaftMessageBody extends StatelessWidget {
  const RaftMessageBody({
    super.key,
    required this.content,
    this.onLink,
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
    this.permalinkAppearance,
    this.permalinkKey,
    this.inlineLinkBuilder,
    this.afterLinkBlockBuilder,
    this.messagePipeline = false,
  });

  final bool messagePipeline;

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

  final RaftReferenceAppearance? Function(String href)? permalinkAppearance;

  final String? searchHighlight;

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

  final bool compactSemantics;

  final double? lineHeight;

  final bool enableProseSelection;

  final bool joinsAmbientSelection;
  final String content;

  final RaftReferenceAppearance? Function(String href)? referenceAppearance;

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

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final fontSize =
        this.fontSize ??
        (mountedMessage && !documentMode
            ? RaftMessageSizeTier.md.bodySizeFor(t)
            : 14.0);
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
    final highlight = raftNormalizeSearchHighlight(searchHighlight);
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
    final builders = <String, MarkdownElementBuilder>{
      'a': _MessageLinkBuilder(
        onLink,
        referenceAppearance,
        permalinkAppearance: permalinkAppearance,
        inlineLinkBuilder: inlineLinkBuilder,
      ),
      'code': _MessageInlineCodeBuilder(highlight: highlight),
      raftMathDisplayTag: _DisplayMathBuilder(recipe.body),
      if (highlight.isNotEmpty) 'mark': _SearchMarkBuilder(t),
    };
    final bulletStyle = recipe.body;
    final indent = documentMode
        ? MessageContentPrimitive.documentListIndent
        : MessageContentPrimitive.compactListIndent;
    Widget compactProse(String markdown, Widget block) => compactSemantics
        ? RaftMessageProseSemantics(
            links: raftTreeSemanticsLinks(_parseMarkdown(markdown, inputs)),
            onLink: onLink,
            child: block,
          )
        : block;
    final proseSelection =
        enableProseSelection && chunks.any((c) => c.markdown);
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
                    ),
                  ),
                ),
    ];
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
    if (!proseSelection) return column;
    final body = _JoinedSelection(separator: '\n', child: column);
    if (joinsAmbientSelection) return body;

    final quote = mountedMessage
        ? RaftSelectionShortcutScope.maybeOf(context)
        : null;
    return RaftSelectionArea(
      onSelectionChanged: documentMode
          ? RaftMarkdownAnchorFragment.of(context)?.selectionChanged
          : null,
      contextMenuBuilder: RaftSelectionArea.touchToolbarOnly,
      shortcut: quote == null
          ? null
          : RaftSelectionShortcut(onQuote: quote.onQuote),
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

const _listItemGap = 2.0;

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
    return Column(
      key: widget.key,
      mainAxisAlignment: widget.mainAxisAlignment,
      mainAxisSize: widget.mainAxisSize,
      crossAxisAlignment: widget.crossAxisAlignment,
      textDirection: widget.textDirection,
      verticalDirection: widget.verticalDirection,
      textBaseline: widget.textBaseline,
      children: [
        for (var i = 0; i < kids.length; i++)
          if (list && i.isOdd)
            const SizedBox(height: _listItemGap)
          else
            _tightenListItemGaps(kids[i], blockSpacing),
      ],
    );
  }
  if (widget is Row && isItem(widget)) {
    final content = widget.children.last;
    return Row(
      key: widget.key,
      mainAxisAlignment: widget.mainAxisAlignment,
      mainAxisSize: widget.mainAxisSize,
      crossAxisAlignment: widget.crossAxisAlignment,
      textDirection: widget.textDirection,
      verticalDirection: widget.verticalDirection,
      textBaseline: widget.textBaseline,
      children: [
        widget.children.first,
        content is Flexible
            ? Flexible(
                key: content.key,
                flex: content.flex,
                fit: content.fit,
                child: _tightenListItemGaps(content.child, blockSpacing),
              )
            : content,
      ],
    );
  }
  return widget;
}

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
    final inverse = Matrix4.tryInvert(getTransformTo(null));
    if (inverse == null) return result;
    final point = MatrixUtils.transformPoint(inverse, event.globalPosition);
    if (point.dy < 0) return SelectionResult.previous;
    if (point.dy > containerSize.height) return SelectionResult.next;
    return result;
  }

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

Widget _joinBlock(Widget w) {
  if (w is RaftMarkdownAnchorBlock) return w.withChild(_joinBlock(w.child));
  if (_isSpacer(w)) return w;
  if (w is Column || w is Row || w is Padding || w is DecoratedBox) {
    return _joinBlocks(w);
  }
  if (w is Text || w is RichText || w is Wrap || w is SizedBox) {
    return _JoinedSelection(separator: '', child: w);
  }
  return _JoinedSelection(separator: '\n', child: w);
}

bool _isSpacer(Widget w) => w is SizedBox && w.child == null;

Widget _joinBlocks(Widget widget) {
  if (widget is Column) {
    return Column(
      key: widget.key,
      mainAxisAlignment: widget.mainAxisAlignment,
      mainAxisSize: widget.mainAxisSize,
      crossAxisAlignment: widget.crossAxisAlignment,
      textDirection: widget.textDirection,
      verticalDirection: widget.verticalDirection,
      textBaseline: widget.textBaseline,
      children: [for (final child in widget.children) _joinBlock(child)],
    );
  }
  if (widget is Row) {
    return Row(
      key: widget.key,
      mainAxisAlignment: widget.mainAxisAlignment,
      mainAxisSize: widget.mainAxisSize,
      crossAxisAlignment: widget.crossAxisAlignment,
      textDirection: widget.textDirection,
      verticalDirection: widget.verticalDirection,
      textBaseline: widget.textBaseline,
      children: [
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
      ],
    );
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
  }) : super(softLineBreak: true);

  final bool joinSelection;
  final Widget Function(md.Element, Widget)? blockWrapper;
  final Widget? Function(BuildContext, String)? afterLinkBlockBuilder;

  final _TreeInputs treeInputs;

  final MarkdownStyleSheet resolvedStyleSheet;

  final String searchHighlight;

  final Object? builderKey;

  final Map<String, MarkdownPaddingBuilder> Function() paddingBuilderFactory;

  @override
  State<MarkdownWidget> createState() => _RaftMarkdownState();
}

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
  final underlines = GlobalKey();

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
        markdown.blockWrapper != oldWidget.blockWrapper) {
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
    final linkBuilder = widget.builders['a'];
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
              entry.key: entry.value is _MessageLinkBuilder
                  ? (entry.value as _MessageLinkBuilder).withRecognizers(
                      recognizers,
                    )
                  : entry.value,
          },
          paddingBuilders: markdown.paddingBuilderFactory(),
          inlineTextWrapper:
              linkBuilder is _MessageLinkBuilder &&
                  linkBuilder.inlineLinkBuilder != null
              ? _alignInlineLinks
              : null,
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
    final gap = markdown.resolvedStyleSheet.blockSpacing ?? 0;
    children = [
      for (final child in built)
        markdown.joinSelection
            ? _joinBlock(_tightenListItemGaps(child, gap))
            : _tightenListItemGaps(child, gap),
    ];
  }

  Widget _alignInlineLinks(Text run) {
    final span = run.textSpan;
    if (span == null ||
        span.visitChildren((child) => child is! _MessageInlineLinkSpan)) {
      return run;
    }
    return RaftCssLineBox(
      style: span.style ?? markdown.resolvedStyleSheet.p!,
      textScaler: run.textScaler ?? MediaQuery.textScalerOf(context),
      hasInlineWidgets: true,
      child: run,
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
    final body = children!.length == 1
        // ignore: raft_lints/avoid_render_single -- Inside the `children!.length == 1` branch; children is set in initState.
        ? children!.single
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: children!,
          );

    final paintsInline =
        recognizers.any((r) => r is MessageLinkRecognizer) ||
        markdown.data.contains('`') ||
        markdown.searchHighlight.isNotEmpty;
    return paintsInline
        ? NotificationListener<ScrollNotification>(
            onNotification: (_) {
              context.findRenderObject()?.markNeedsPaint();
              return false;
            },
            child:
                recognizers.any(
                  (r) => r is MessageLinkRecognizer && r.faintUnderline,
                )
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
                : RaftUnderlines(key: underlines, child: body),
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

final _mermaidCodeView = <String>{};

class _RaftMermaidBlockState extends State<RaftMermaidBlock> {
  late bool showSource = _mermaidCodeView.contains(widget.source);
  bool copied = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Mermaid toolbar message: cleared by a successful copy, at the start of every export and when the source changes.
  String? copyError;
  double zoom = 1;
  Offset pan = Offset.zero;
  core.RenderScene? scene;
  int revision = 0;
  bool? renderedDark;
  Timer? copiedTimer;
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
      copiedTimer?.cancel();
      revision++;
      scene = null;
      copied = false;
      copyError = null;
      zoom = 1;
      pan = Offset.zero;
    }
  }

  @override
  void dispose() {
    revision++;
    copiedTimer?.cancel();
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

  Future<void> copy() async {
    final current = revision, source = widget.source;
    try {
      if (widget.onCopy != null) {
        await widget.onCopy!(source);
      } else {
        await Clipboard.setData(ClipboardData(text: source));
      }
      if (!mounted || current != revision || source != widget.source) return;
      setState(() {
        copied = true;
        copyError = null;
      });
      copiedTimer?.cancel();
      copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && current == revision) setState(() => copied = false);
      });
    } catch (_) {
      if (mounted && current == revision) {
        setState(() => copyError = 'Could not copy code.');
      }
    }
  }

  Future<void> export(String extension) async {
    if (widget.onExport == null) return;
    final current = revision;
    final content = widget.source;
    final dark = RaftTokens.of(context).dark;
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
          RaftTooltip(
            message: raftText(context, 'Download Mermaid Diagram'),
            child: PopupMenuButton<String>(
              enabled: onExport != null,
              onSelected: onExport,
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'mmd',
                  child: Text('Download Source'),
                ),
                PopupMenuItem(
                  value: 'png',
                  enabled: valid,
                  child: const Text('Download PNG'),
                ),
                PopupMenuItem(
                  value: 'svg',
                  enabled: valid,
                  child: const Text('Download SVG'),
                ),
              ],
              padding: EdgeInsets.zero,
              child: IgnorePointer(
                child: control(
                  RaftGlyph.download,
                  'Download Mermaid Diagram',
                  onExport == null ? null : () {},
                  ownTooltip: false,
                ),
              ),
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

class _MessageInlineCodeBuilder extends MarkdownElementBuilder {
  _MessageInlineCodeBuilder({this.highlight = ''});

  final String highlight;
  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    dynamic element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    if (element is md.Element && raftIsInlineMath(element)) {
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
          child: SizedBox(width: 4, height: height),
        ),
      ),
    );
    final code = style.copyWith(backgroundColor: Colors.transparent);
    return Text.rich(
      RaftBackgroundSpan(
        background: style.backgroundColor ?? Colors.transparent,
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

class _MessageLinkBuilder extends MarkdownElementBuilder {
  _MessageLinkBuilder(
    this.onLink,
    this.appearanceOf, {
    this.recognizers,
    this.permalinkAppearance,
    this.inlineLinkBuilder,
  });
  final ValueChanged<String>? onLink;
  final RaftReferenceAppearance? Function(String href)? appearanceOf;
  final RaftReferenceAppearance? Function(String href)? permalinkAppearance;
  final Widget? Function(BuildContext, String)? inlineLinkBuilder;
  final List<GestureRecognizer>? recognizers;

  _MessageLinkBuilder withRecognizers(List<GestureRecognizer> owned) =>
      _MessageLinkBuilder(
        onLink,
        appearanceOf,
        recognizers: owned,
        permalinkAppearance: permalinkAppearance,
        inlineLinkBuilder: inlineLinkBuilder,
      );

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
  );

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
    if (href.startsWith('raft-ref:')) {
      return Text.rich(
        TextSpan(
          children: [_reference(context, href, label, base, preferredStyle)],
        ),
      );
    }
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
    final only = children.length == 1 ? children[0] : null;
    final tokens = RaftTokens.of(context);
    final faint = !(only is md.Element && only.tag == 'mark');
    final recognizer = MessageLinkRecognizer(faintUnderline: faint)
      ..onTap = onLink == null ? null : () => onLink!(href);
    recognizers?.add(recognizer);
    final style = linkStyle.copyWith(
      decoration: TextDecoration.none,
      color: tokens.colors['foreground-link'],
    );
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

final raftCodeSpanCache =
    RaftLruCache<(String, String?, TextStyle, bool), TextSpan>(512);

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

class _ScopedCodeRenderer implements HighlightRenderer {
  _ScopedCodeRenderer(this.base, this.theme);
  final TextStyle base;
  final Map<String, TextStyle> theme;
  final stack = <({TextStyle style, List<InlineSpan> children})>[];
  final roots = <InlineSpan>[];
  TextSpan get span => TextSpan(style: base, children: roots);
  @override
  void addText(String text) {
    final span = TextSpan(
      text: text,
      style: stack.isEmpty ? base : stack.last.style,
    );
    (stack.isEmpty ? roots : stack.last.children).add(span);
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
    stack.add((
      style: (stack.isEmpty ? base : stack.last.style).merge(style),
      children: <InlineSpan>[],
    ));
  }

  @override
  void closeNode(DataNode node) {
    final completed = stack.removeLast();
    (stack.isEmpty ? roots : stack.last.children).add(
      TextSpan(style: completed.style, children: completed.children),
    );
  }
}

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
  });
  final String code;
  final String? language;

  final double? lineHeight;

  final bool joinsSelection;
  final Future<void> Function(String)? onCopy;
  final bool exportMode;
  final double fontSize;
  @override
  State<RaftCodeBlock> createState() => _RaftCodeBlockState();
}

class _RaftCodeBlockState extends State<RaftCodeBlock> {
  bool hovered = false, focused = false, copied = false;
  bool buttonHovered = false;
  bool overflows = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Code block copy message: cleared by a successful copy and when the code changes.
  String? error;
  int revision = 0;
  Timer? copiedTimer;
  Future<void> copy() async {
    final current = revision, source = widget.code;
    try {
      if (widget.onCopy != null) {
        await widget.onCopy!(source);
      } else {
        await Clipboard.setData(ClipboardData(text: source));
      }
      if (!mounted || current != revision || source != widget.code) return;
      setState(() {
        copied = true;
        error = null;
      });
      copiedTimer?.cancel();
      copiedTimer = Timer(const Duration(seconds: 2), () {
        if (mounted && current == revision) setState(() => copied = false);
      });
    } catch (_) {
      if (mounted && current == revision) {
        setState(() => error = 'Could not copy code.');
      }
    }
  }

  @override
  void didUpdateWidget(RaftCodeBlock old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code) {
      revision++;
      copiedTimer?.cancel();
      copied = false;
      error = null;
    }
  }

  @override
  void dispose() {
    revision++;
    copiedTimer?.cancel();
    super.dispose();
  }

  Widget? codeBox;
  Object? codeBoxKey;
  Widget buildCodeBox(RaftTokens t) {
    final touch = RaftInteraction.of(context).touch;
    final line = widget.lineHeight;
    final spanStyle = raftCodeSpanStyle(t, widget.fontSize);
    final textStyle = spanStyle.copyWith(
      height: line != null ? line / widget.fontSize : null,
    );
    final key = (
      widget.code,
      widget.language,
      textStyle,
      t,
      widget.joinsSelection,
      touch,
    );
    if (codeBox != null && key == codeBoxKey) return codeBox!;
    codeBoxKey = key;
    final span = raftCodeSpan(
      widget.code,
      widget.language,
      spanStyle,
      dark: t.dark,
    );
    final text = widget.joinsSelection || touch
        ? Text.rich(span, style: textStyle, textAlign: TextAlign.left)
        : SelectableText.rich(
            span,
            style: textStyle,
            textAlign: TextAlign.left,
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
    return codeBox = Container(
      key: const ValueKey('code-container'),
      width: double.infinity,
      constraints: !widget.exportMode
          ? const BoxConstraints(minHeight: RaftCodeBlockFrame.minHeight)
          : null,
      decoration: RaftCodeBlockFrame.decoration(t),
      padding: RaftCodeBlockFrame.padding,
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
              if (error != null)
                Semantics(
                  liveRegion: true,
                  child: Text(raftText(context, error!)),
                ),
            ],
          ),
        ),
      ),
    );
    final canCopy = !widget.exportMode && widget.code.isNotEmpty;
    return Semantics(
      container: true,
      label: raftCodeBlockSemanticsLabel(context, widget.code, widget.language),
      value: error != null
          ? raftText(context, error!)
          : copied
          ? raftText(context, 'Copied')
          : null,
      liveRegion: error != null || copied,
      onTap: canCopy ? copy : null,
      onTapHint: canCopy ? raftText(context, 'Copy Code') : null,
      excludeSemantics: !overflows,
      child: block,
    );
  }
}

final _lightCodeTokenTheme = raftCodeTokenTheme(dark: false);
final _darkCodeTokenTheme = raftCodeTokenTheme(dark: true);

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

String raftNormalizeSearchHighlight(String? query) =>
    (query ?? '').trim().toLowerCase();

List<(String, bool)>? _searchFragments(String text, String query) {
  if (query.isEmpty) return null;
  final lower = text.toLowerCase();
  if (lower.length != text.length) return null;
  var at = lower.indexOf(query);
  if (at < 0) return null;
  final out = <(String, bool)>[];
  var cursor = 0;
  while (at >= 0) {
    if (at > cursor) out.add((text.substring(cursor, at), false));
    out.add((text.substring(at, at + query.length), true));
    cursor = at + query.length;
    at = lower.indexOf(query, cursor);
  }
  if (cursor < text.length) out.add((text.substring(cursor), false));
  return out;
}

InlineSpan _searchMarkSpan(
  BuildContext context,
  String text,
  TextStyle base, {
  GestureRecognizer? recognizer,
}) {
  final t = RaftTokens.of(context);
  final tokens = t.recipeTokens;
  final style = RaftMessageItemRecipe.resolve(
    tokens: tokens,
    states: t.recipeStates(),
  ).searchMatch;
  return RaftBackgroundSpan(
    text: text,
    recognizer: recognizer,
    mouseCursor: recognizer == null ? null : SystemMouseCursors.click,
    background: style.backgroundColor?.resolve(tokens) ?? Colors.transparent,
    radius: style.borderRadius?.topLeft.x ?? 0,
    verticalInset: style.padding.top,
    style: base.copyWith(
      backgroundColor: Colors.transparent,
      color: style.text(tokens).color,
    ),
  );
}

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
