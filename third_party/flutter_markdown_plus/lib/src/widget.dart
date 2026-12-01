// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:markdown/markdown.dart' as md;

import '../flutter_markdown_plus.dart';
import '_functions_io.dart' if (dart.library.js_interop) '_functions_web.dart';

/// Callback when selection changes in selectable Markdown.
typedef MarkdownOnSelectionChangedCallback = void Function(
    String? text, TextSelection selection, SelectionChangedCause? cause);

/// Callback when a Markdown link is tapped.
typedef MarkdownTapLinkCallback = void Function(String text, String? href, String title);

/// Signature for custom image widget builders.
typedef MarkdownImageBuilder = Widget Function(Uri uri, String? title, String? alt);

/// Decoration for an embedded horizontal table or code scroll view.
typedef MarkdownScrollbarBuilder = Widget Function(
    BuildContext context, ScrollController controller, Widget child, bool? thumbVisibility);

/// Signature for custom checkbox widget builders.
typedef MarkdownCheckboxBuilder = Widget Function(bool value);

/// Signature for custom bullet widget builders.
typedef MarkdownBulletBuilder = Widget Function(MarkdownBulletParameters parameters);

/// Parameters passed to [MarkdownBulletBuilder].
class MarkdownBulletParameters {
  /// Creates a new instance of [MarkdownBulletParameters].
  const MarkdownBulletParameters({required this.index, required this.style, required this.nestLevel});

  /// Bullet index and nesting level.
  final int index, nestLevel;

  /// The style of the bullet.
  final BulletStyle style;
}

/// Bullet styling enumeration for [MarkdownBulletBuilder].
enum BulletStyle {
  /// An ordered list.
  orderedList,

  /// An unordered list.
  unorderedList,
}

/// Creates a formatted [TextSpan] for `pre` elements.
abstract class SyntaxHighlighter {
  // ignore: one_member_abstracts
  /// Returns the formatted [TextSpan] for the given string.
  TextSpan format(String source);
}

/// Interface for a custom Markdown element builder.
abstract class MarkdownElementBuilder {
  /// Returns true for block-level elements.
  bool isBlockElement() => false;

  /// Called before visiting an element's children.
  void visitElementBefore(md.Element element) {}

  /// Called when visiting a text node.
  Widget? visitText(md.Text text, TextStyle? preferredStyle) => null;

  /// Called after visiting an element's children, with [BuildContext].
  Widget? visitElementAfterWithContext(
          BuildContext context, md.Element element, TextStyle? preferredStyle, TextStyle? parentStyle) =>
      visitElementAfter(element, preferredStyle);

  /// Deprecated hook called after visiting an element's children.
  @Deprecated('Use visitElementAfterWithContext() instead.')
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) => null;
}

/// Base theme used when creating a fallback [MarkdownStyleSheet].
enum MarkdownStyleSheetBaseTheme {
  /// Material theme.
  material,

  /// Cupertino theme.
  cupertino,

  /// Platform-adaptive theme.
  platform,
}

/// Cross-axis alignment strategies for list items.
enum MarkdownListItemCrossAxisAlignment {
  /// Baseline alignment between bullet and item text.
  baseline,

  /// Top alignment supporting intrinsic height measurements.
  start,
}

/// Base class for widgets that parse and display Markdown.
abstract class MarkdownWidget extends StatefulWidget {
  /// Creates a widget that parses and displays Markdown.
  const MarkdownWidget({
    super.key,
    required this.data,
    this.selectable = false,
    this.styleSheet,
    this.styleSheetTheme = MarkdownStyleSheetBaseTheme.material,
    this.syntaxHighlighter,
    this.onSelectionChanged,
    this.onTapLink,
    this.onTapText,
    this.contextMenuBuilder = _defaultContextMenuBuilder,
    this.imageDirectory,
    this.blockSyntaxes,
    this.inlineSyntaxes,
    this.extensionSet,
    this.imageBuilder,
    this.checkboxBuilder,
    this.bulletBuilder,
    this.scrollbarBuilder,
    this.builders = const <String, MarkdownElementBuilder>{},
    this.paddingBuilders = const <String, MarkdownPaddingBuilder>{},
    this.fitContent = false,
    this.listItemCrossAxisAlignment = MarkdownListItemCrossAxisAlignment.baseline,
    this.softLineBreak = false,
  });

  /// The Markdown source text to display.
  final String data;

  /// Boolean display options.
  final bool selectable, fitContent, softLineBreak;

  /// Styles to apply when displaying Markdown.
  final MarkdownStyleSheet? styleSheet;

  /// Base theme for the fallback stylesheet.
  final MarkdownStyleSheetBaseTheme? styleSheetTheme;

  /// Syntax highlighter for `pre` elements.
  final SyntaxHighlighter? syntaxHighlighter;

  /// Link tap callback.
  final MarkdownTapLinkCallback? onTapLink;

  /// Selection change callback when [selectable] is true.
  final MarkdownOnSelectionChangedCallback? onSelectionChanged;

  /// Tap handler when [selectable] is true.
  final VoidCallback? onTapText;

  /// Context menu builder when [selectable] is true.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  static Widget _defaultContextMenuBuilder(BuildContext context, EditableTextState editableTextState) =>
      AdaptiveTextSelectionToolbar.editableText(editableTextState: editableTextState);

  /// Base directory for relative image paths.
  final String? imageDirectory;

  /// Custom block syntaxes.
  final List<md.BlockSyntax>? blockSyntaxes;

  /// Custom inline syntaxes.
  final List<md.InlineSyntax>? inlineSyntaxes;

  /// Markdown extension set.
  final md.ExtensionSet? extensionSet;

  /// Custom image widget builder.
  final MarkdownImageBuilder? imageBuilder;

  /// Custom checkbox widget builder.
  final MarkdownCheckboxBuilder? checkboxBuilder;

  /// Custom bullet widget builder.
  final MarkdownBulletBuilder? bulletBuilder;

  /// Optional decoration for embedded table and code scroll views.
  final MarkdownScrollbarBuilder? scrollbarBuilder;

  /// Custom tag element builders.
  final Map<String, MarkdownElementBuilder> builders;

  /// Custom tag padding builders.
  final Map<String, MarkdownPaddingBuilder> paddingBuilders;

  /// Cross-axis alignment for list items.
  final MarkdownListItemCrossAxisAlignment listItemCrossAxisAlignment;

  /// Builds the widget tree for the parsed Markdown children.
  @protected
  Widget build(BuildContext context, List<Widget>? children);

  @override
  State<MarkdownWidget> createState() => _MarkdownWidgetState();
}

class _MarkdownWidgetState extends State<MarkdownWidget> implements MarkdownBuilderDelegate {
  List<Widget>? _children;
  final List<GestureRecognizer> _recognizers = <GestureRecognizer>[];

  @override
  void didChangeDependencies() {
    _parseMarkdown();
    super.didChangeDependencies();
  }

  @override
  void didUpdateWidget(MarkdownWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data ||
        widget.styleSheet != oldWidget.styleSheet ||
        widget.scrollbarBuilder != oldWidget.scrollbarBuilder) {
      _parseMarkdown();
    }
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _parseMarkdown() {
    final MarkdownStyleSheet styleSheet = kFallbackStyle(context, widget.styleSheetTheme).merge(widget.styleSheet);
    _disposeRecognizers();
    final md.Document document = md.Document(
      blockSyntaxes: widget.blockSyntaxes,
      inlineSyntaxes: widget.inlineSyntaxes,
      extensionSet: widget.extensionSet ?? md.ExtensionSet.gitHubFlavored,
      encodeHtml: false,
    );
    final List<md.Node> astNodes = document.parseLines(const LineSplitter().convert(widget.data));
    _children = MarkdownBuilder(
      delegate: this,
      selectable: widget.selectable,
      styleSheet: styleSheet,
      imageDirectory: widget.imageDirectory,
      imageBuilder: widget.imageBuilder,
      checkboxBuilder: widget.checkboxBuilder,
      bulletBuilder: widget.bulletBuilder,
      scrollbarBuilder: widget.scrollbarBuilder,
      builders: widget.builders,
      paddingBuilders: widget.paddingBuilders,
      fitContent: widget.fitContent,
      listItemCrossAxisAlignment: widget.listItemCrossAxisAlignment,
      onSelectionChanged: widget.onSelectionChanged,
      onTapText: widget.onTapText,
      contextMenuBuilder: widget.contextMenuBuilder,
      softLineBreak: widget.softLineBreak,
    ).build(astNodes);
  }

  void _disposeRecognizers() {
    if (_recognizers.isEmpty) return;
    final List<GestureRecognizer> local = List<GestureRecognizer>.from(_recognizers);
    _recognizers.clear();
    for (final GestureRecognizer r in local) {
      r.dispose();
    }
  }

  @override
  GestureRecognizer createLink(String text, String? href, String title) {
    final TapGestureRecognizer r = TapGestureRecognizer()..onTap = () => widget.onTapLink?.call(text, href, title);
    _recognizers.add(r);
    return r;
  }

  @override
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code) {
    code = code.replaceAll(RegExp(r'\n$'), '');
    return widget.syntaxHighlighter?.format(code) ?? TextSpan(style: styleSheet.code, text: code);
  }

  @override
  Widget build(BuildContext context) => widget.build(context, _children);
}

/// A non-scrolling widget that parses and displays Markdown.
class MarkdownBody extends MarkdownWidget {
  /// Creates a non-scrolling Markdown widget.
  const MarkdownBody({
    super.key,
    required super.data,
    super.selectable,
    super.styleSheet,
    super.styleSheetTheme = null,
    super.syntaxHighlighter,
    super.onSelectionChanged,
    super.onTapLink,
    super.onTapText,
    super.contextMenuBuilder,
    super.imageDirectory,
    super.blockSyntaxes,
    super.inlineSyntaxes,
    super.extensionSet,
    super.imageBuilder,
    super.checkboxBuilder,
    super.bulletBuilder,
    super.scrollbarBuilder,
    super.builders,
    super.paddingBuilders,
    super.listItemCrossAxisAlignment,
    this.shrinkWrap = true,
    super.fitContent = true,
    super.softLineBreak,
  });

  /// Whether [MarkdownBody] wraps its content height.
  final bool shrinkWrap;

  @override
  Widget build(BuildContext context, List<Widget>? children) => (children!.length == 1 && shrinkWrap)
      ? children.single
      : Column(
          mainAxisSize: shrinkWrap ? MainAxisSize.min : MainAxisSize.max,
          crossAxisAlignment: fitContent ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
          children: children,
        );
}

/// A scrolling widget that parses and displays Markdown.
class Markdown extends MarkdownWidget {
  /// Creates a scrolling Markdown widget.
  const Markdown({
    super.key,
    required super.data,
    super.selectable,
    super.styleSheet,
    super.styleSheetTheme = null,
    super.syntaxHighlighter,
    super.onSelectionChanged,
    super.onTapLink,
    super.onTapText,
    super.contextMenuBuilder,
    super.imageDirectory,
    super.blockSyntaxes,
    super.inlineSyntaxes,
    super.extensionSet,
    super.imageBuilder,
    super.checkboxBuilder,
    super.bulletBuilder,
    super.scrollbarBuilder,
    super.builders,
    super.paddingBuilders,
    super.listItemCrossAxisAlignment,
    this.padding = const EdgeInsets.all(16.0),
    this.controller,
    this.physics,
    this.shrinkWrap = false,
    this.noScroll = false,
    super.softLineBreak,
  });

  /// Padding around the Markdown content.
  final EdgeInsets padding;

  /// Scroll controller for the [ListView].
  final ScrollController? controller;

  /// Scroll physics for the [ListView].
  final ScrollPhysics? physics;

  /// Scrolling layout flags.
  final bool shrinkWrap, noScroll;

  @override
  Widget build(BuildContext context, List<Widget>? children) => noScroll
      ? Column(children: <Widget>[for (final Widget c in children ?? <Widget>[]) Padding(padding: padding, child: c)])
      : ListView(
          padding: padding, controller: controller, physics: physics, shrinkWrap: shrinkWrap, children: children!);
}

/// Deprecated task list inline syntax.
@Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
class TaskListSyntax extends md.InlineSyntax {
  /// Creates a new instance.
  @Deprecated('Use [OrderedListWithCheckBoxSyntax] or [UnorderedListWithCheckBoxSyntax]')
  TaskListSyntax() : super(r'^ *\[([ xX])\] +');

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    final md.Element el = md.Element.withTag('input')
      ..attributes['type'] = 'checkbox'
      ..attributes['disabled'] = 'true'
      ..attributes['checked'] = '${match[1]!.trim().isNotEmpty}';
    parser.addNode(el);
    return true;
  }
}

/// Interface for a custom Markdown element padding builder.
abstract class MarkdownPaddingBuilder {
  /// Called before visiting an element's children.
  void visitElementBefore(md.Element element) {}

  /// Returns the padding to apply to the rendered tag.
  EdgeInsets getPadding() => EdgeInsets.zero;
}
