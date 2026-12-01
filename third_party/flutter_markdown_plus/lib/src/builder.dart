// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:markdown/markdown.dart' as md;

import '_functions_io.dart' if (dart.library.js_interop) '_functions_web.dart';
import 'style_sheet.dart';
import 'widget.dart';

final List<String> _kBlockTags = <String>[
  'p',
  'h1',
  'h2',
  'h3',
  'h4',
  'h5',
  'h6',
  'li',
  'blockquote',
  'pre',
  'ol',
  'ul',
  'hr',
  'table',
  'thead',
  'tbody',
  'tr',
  'section',
];
const List<String> _kListTags = <String>['ul', 'ol'];
bool _isBlockTag(String? tag) => _kBlockTags.contains(tag);
bool _isListTag(String tag) => _kListTags.contains(tag);

class _BlockElement {
  _BlockElement(this.tag);
  final String? tag;
  final List<Widget> children = <Widget>[];
  int nextListIndex = 0;
}

class _TableElement {
  final List<TableRow> rows = <TableRow>[];
}

class _InlineElement {
  _InlineElement(this.tag, {this.style});
  final String? tag;
  final TextStyle? style;
  final List<Widget> children = <Widget>[];
}

/// A delegate used by [MarkdownBuilder] to control the widgets it creates.
abstract class MarkdownBuilderDelegate {
  /// Returns the [BuildContext] of the [MarkdownWidget].
  BuildContext get context;

  /// Returns a gesture recognizer for an `a` element.
  GestureRecognizer createLink(String text, String? href, String title);

  /// Returns formatted text for a `pre` element.
  TextSpan formatText(MarkdownStyleSheet styleSheet, String code);
}

/// Builds a [Widget] tree from parsed Markdown.
class MarkdownBuilder implements md.NodeVisitor {
  /// Creates an object that builds a [Widget] tree from parsed Markdown.
  MarkdownBuilder({
    required this.delegate,
    required this.selectable,
    required this.styleSheet,
    required this.imageDirectory,
    required this.imageBuilder,
    required this.checkboxBuilder,
    required this.bulletBuilder,
    required this.builders,
    required this.paddingBuilders,
    required this.listItemCrossAxisAlignment,
    this.fitContent = false,
    this.blockWrapper,
    this.inlineTextWrapper,
    this.onSelectionChanged,
    this.onTapText,
    this.contextMenuBuilder,
    this.softLineBreak = false,
    this.scrollbarBuilder,
  });

  /// Delegate that controls link and `pre` elements.
  final MarkdownBuilderDelegate delegate;

  /// Boolean builder options.
  final bool selectable, fitContent, softLineBreak;

  /// Styles for Markdown elements.
  final MarkdownStyleSheet styleSheet;

  /// Base directory for image paths.
  final String? imageDirectory;

  /// Custom image widget builder.
  final MarkdownImageBuilder? imageBuilder;

  /// Custom checkbox widget builder.
  final MarkdownCheckboxBuilder? checkboxBuilder;

  /// Custom bullet widget builder.
  final MarkdownBulletBuilder? bulletBuilder;

  /// Optional decoration for embedded horizontal table and code scroll views.
  final MarkdownScrollbarBuilder? scrollbarBuilder;

  /// Custom element widget builders.
  final Map<String, MarkdownElementBuilder> builders;

  /// Custom element padding builders.
  final Map<String, MarkdownPaddingBuilder> paddingBuilders;

  /// Optional layout-neutral annotation of a completed top-level block.
  final Widget Function(md.Element element, Widget child)? blockWrapper;

  /// Wraps a completed, merged inline text run.
  final Widget Function(Text child)? inlineTextWrapper;

  /// Cross axis alignment for bullet and list item content.
  final MarkdownListItemCrossAxisAlignment listItemCrossAxisAlignment;

  /// Selection change callback when [selectable] is true.
  final MarkdownOnSelectionChangedCallback? onSelectionChanged;

  /// Tap handler when [selectable] is true.
  final VoidCallback? onTapText;

  /// Context menu builder when [selectable] is true.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  final List<String> _listIndents = <String>[];
  final List<_BlockElement> _blocks = <_BlockElement>[];
  final List<_TableElement> _tables = <_TableElement>[];
  final List<_InlineElement> _inlines = <_InlineElement>[];
  final List<GestureRecognizer> _linkHandlers = <GestureRecognizer>[];
  String? _currentBlockTag, _lastVisitedTag;
  bool _isInBlockquote = false;

  /// Returns widgets that display the given Markdown nodes.
  List<Widget> build(List<md.Node> nodes) {
    _listIndents.clear();
    _blocks.clear();
    _tables.clear();
    _inlines.clear();
    _linkHandlers.clear();
    _isInBlockquote = false;
    builders.forEach((String k, MarkdownElementBuilder v) {
      if (v.isBlockElement()) _kBlockTags.add(k);
    });
    _blocks.add(_BlockElement(null));
    for (final md.Node node in nodes) {
      assert(_blocks.length == 1);
      node.accept(this);
    }
    _addAnonymousBlockIfNeeded();
    assert(_tables.isEmpty && _inlines.isEmpty && !_isInBlockquote);
    return _blocks.single.children;
  }

  @override
  bool visitElementBefore(md.Element element) {
    final String tag = element.tag;
    _currentBlockTag ??= tag;
    _lastVisitedTag = tag;
    builders[tag]?.visitElementBefore(element);
    paddingBuilders[tag]?.visitElementBefore(element);

    int? start;
    if (_isBlockTag(tag) || (builders[tag]?.isBlockElement() ?? false)) {
      _addAnonymousBlockIfNeeded();
      if (_isListTag(tag)) {
        _listIndents.add(tag);
        if (element.attributes['start'] != null) start = int.parse(element.attributes['start']!) - 1;
      } else if (tag == 'blockquote') {
        _isInBlockquote = true;
      } else if (tag == 'table') {
        _tables.add(_TableElement());
      } else if (tag == 'tr') {
        final int length = _tables.single.rows.length;
        final Decoration? decoration = length == 0
            ? (styleSheet.tableHeadCellsDecoration ?? styleSheet.tableCellsDecoration)
            : (length.isEven ? styleSheet.tableCellsDecoration : null);
        _tables.single.rows.add(TableRow(
          decoration: decoration,
          // ignore: prefer_const_literals_to_create_immutables
          children: <Widget>[],
        ));
      }
      final _BlockElement bElement = _BlockElement(tag);
      if (start != null) bElement.nextListIndex = start;
      _blocks.add(bElement);
    } else {
      if (tag == 'a' && !builders.containsKey('a')) {
        final String? text = extractTextFromElement(element);
        if (text == null) return false;
        _linkHandlers.add(delegate.createLink(text, element.attributes['href'], element.attributes['title'] ?? ''));
      }
      _addParentInlineIfNeeded(_blocks.last.tag);
      if (element.tag == 'td' && element.children != null && element.children!.isEmpty) {
        element.children!.add(md.Text(''));
      }
      final TextStyle? parentStyle = _inlines.last.style;
      final TextStyle? tagStyle = styleSheet.styles[tag];
      _inlines.add(_InlineElement(tag, style: parentStyle != null ? parentStyle.merge(tagStyle) : tagStyle));
    }
    return true;
  }

  /// Returns the text, if any, from [element] and its descendants.
  String? extractTextFromElement(md.Node element) => element is md.Element && (element.children?.isNotEmpty ?? false)
      ? element.children!.map((md.Node e) => e is md.Text ? e.text : extractTextFromElement(e)).join()
      : (element is md.Element && element.attributes.isNotEmpty ? element.attributes['alt'] : '');

  @override
  void visitText(md.Text text) {
    if (_blocks.last.tag == null) return;
    _addParentInlineIfNeeded(_blocks.last.tag);
    String trimText(String t) {
      if (const <String>['ul', 'ol', 'li', 'p', 'br'].contains(_lastVisitedTag)) {
        t = t.replaceAll(RegExp(r'^ *'), '');
      }
      return softLineBreak ? t : t.replaceAll(RegExp(r' ?\n *'), ' ');
    }

    final Widget? child;
    if (_blocks.isNotEmpty && builders.containsKey(_blocks.last.tag)) {
      child = builders[_blocks.last.tag!]!.visitText(text, styleSheet.styles[_blocks.last.tag!]);
    } else if (_blocks.last.tag == 'pre') {
      child = _ScrollControllerBuilder(
        builder: (BuildContext context, ScrollController sc, Widget? c) => _buildScrollbar(
          context,
          sc,
          SingleChildScrollView(
              controller: sc, scrollDirection: Axis.horizontal, padding: styleSheet.codeblockPadding, child: c),
        ),
        child: _buildRichText(delegate.formatText(styleSheet, text.text)),
      );
    } else {
      child = _buildRichText(
        TextSpan(
          style: _inlines.last.style,
          text: trimText(text.text),
          recognizer: _linkHandlers.isNotEmpty ? _linkHandlers.last : null,
        ),
        textAlign: _textAlignForBlockTag(_currentBlockTag),
      );
    }
    if (child != null) _inlines.last.children.add(child);
    _lastVisitedTag = null;
  }

  @override
  void visitElementAfter(md.Element element) {
    final String tag = element.tag;
    if (_isBlockTag(tag) || (builders[tag]?.isBlockElement() ?? false)) {
      _addAnonymousBlockIfNeeded();
      final _BlockElement current = _blocks.removeLast();
      Widget child = builders[tag]?.visitElementAfterWithContext(
            delegate.context,
            element,
            styleSheet.styles[tag],
            _inlines.isNotEmpty ? _inlines.last.style : null,
          ) ??
          (current.children.isNotEmpty
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: fitContent ? CrossAxisAlignment.start : CrossAxisAlignment.stretch,
                  children: current.children,
                )
              : const SizedBox());

      if (_isListTag(tag)) {
        assert(_listIndents.isNotEmpty);
        _listIndents.removeLast();
      } else if (tag == 'li' && _listIndents.isNotEmpty) {
        if (element.children!.isEmpty) element.children!.add(md.Text(''));
        final dynamic el = element.children![0];
        final Widget bullet = (el is md.Element && el.attributes['type'] == 'checkbox')
            ? _buildCheckbox(el.attributes.containsKey('checked'))
            : _buildBullet(_listIndents.last);
        final bool isStart = listItemCrossAxisAlignment == MarkdownListItemCrossAxisAlignment.start;
        child = Row(
          mainAxisSize: fitContent ? MainAxisSize.min : MainAxisSize.max,
          textBaseline: isStart ? null : TextBaseline.alphabetic,
          crossAxisAlignment: isStart ? CrossAxisAlignment.start : CrossAxisAlignment.baseline,
          children: <Widget>[
            SizedBox(
              width: styleSheet.listIndent! + styleSheet.listBulletPadding!.left + styleSheet.listBulletPadding!.right,
              child: bullet,
            ),
            Flexible(fit: fitContent ? FlexFit.loose : FlexFit.tight, child: child),
          ],
        );
      } else if (tag == 'table') {
        final bool scrollable =
            styleSheet.tableColumnWidth is FixedColumnWidth || styleSheet.tableColumnWidth is IntrinsicColumnWidth;
        child = scrollable
            ? _ScrollControllerBuilder(
                builder: (BuildContext context, ScrollController sc, Widget? c) => _buildScrollbar(
                  context,
                  sc,
                  SingleChildScrollView(
                      controller: sc, scrollDirection: Axis.horizontal, padding: styleSheet.tablePadding, child: c),
                  thumbVisibility: styleSheet.tableScrollbarThumbVisibility,
                ),
                child: _buildTable(),
              )
            : _buildTable();
      } else if (tag == 'blockquote') {
        _isInBlockquote = false;
        child = DecoratedBox(
          decoration: styleSheet.blockquoteDecoration!,
          child: Padding(padding: styleSheet.blockquotePadding!, child: child),
        );
      } else if (tag == 'pre') {
        child = Container(clipBehavior: Clip.hardEdge, decoration: styleSheet.codeblockDecoration, child: child);
      } else if (tag == 'hr' && !builders.containsKey(tag)) {
        child = Container(decoration: styleSheet.horizontalRuleDecoration);
      }
      if (tag == 'hr' && paddingBuilders.containsKey(tag)) {
        child = Padding(padding: paddingBuilders[tag]!.getPadding(), child: child);
      }
      _addBlockChild(_blocks.length == 1 ? (blockWrapper?.call(element, child) ?? child) : child);
    } else {
      final _InlineElement current = _inlines.removeLast();
      final _InlineElement parent = _inlines.last;
      final EdgeInsets padding = paddingBuilders[tag]?.getPadding() ?? EdgeInsets.zero;

      if (builders.containsKey(tag)) {
        final Widget? child = builders[tag]!.visitElementAfterWithContext(
          delegate.context,
          element,
          styleSheet.styles[tag],
          parent.style,
        );
        if (child != null) {
          current.children
            ..clear()
            ..add(child);
        }
      } else if (tag == 'img') {
        current.children.add(_buildPadding(
          padding,
          _buildImage(element.attributes['src']!, element.attributes['title'], element.attributes['alt']),
        ));
      } else if (tag == 'br') {
        current.children.add(_buildRichText(const TextSpan(text: '\n')));
      } else if (tag == 'th' || tag == 'td') {
        final TextAlign? align = switch (element.attributes['align']) {
          null => tag == 'th' ? styleSheet.tableHeadAlign : TextAlign.left,
          'left' => TextAlign.left,
          'center' => TextAlign.center,
          'right' => TextAlign.right,
          _ => null,
        };
        _tables.single.rows.last.children.add(
          _buildTableCell(_mergeInlineChildren(current.children, align), textAlign: align, isHeader: tag == 'th'),
        );
      } else if (tag == 'a') {
        if (!builders.containsKey('a')) _linkHandlers.removeLast();
      } else if (tag == 'sup') {
        final Widget c = current.children.last;
        final TextSpan? textSpan = switch (c) {
          Text(textSpan: final TextSpan ts) => ts,
          SelectableText(textSpan: final TextSpan ts) => ts,
          _ => null,
        };
        if (textSpan != null) {
          current.children
            ..removeLast()
            ..add(_buildRichText(TextSpan(
              recognizer: textSpan.recognizer,
              text: element.textContent,
              style: textSpan.style?.copyWith(fontFeatures: <FontFeature>[
                const FontFeature.enable('sups'),
                if (styleSheet.superscriptFontFeatureTag != null)
                  FontFeature.enable(styleSheet.superscriptFontFeatureTag!),
              ]),
            )));
        }
      }
      if (current.children.isNotEmpty) parent.children.addAll(current.children);
    }
    if (_currentBlockTag == tag) _currentBlockTag = null;
    _lastVisitedTag = tag;
  }

  Widget _buildScrollbar(BuildContext context, ScrollController controller, Widget child, {bool? thumbVisibility}) =>
      scrollbarBuilder?.call(context, controller, child, thumbVisibility) ??
      Scrollbar(controller: controller, thumbVisibility: thumbVisibility, child: child);

  Widget _buildTable() {
    final Table table = Table(
      defaultColumnWidth: styleSheet.tableColumnWidth!,
      defaultVerticalAlignment: styleSheet.tableVerticalAlignment,
      border: styleSheet.tableBorder,
      children: _tables.removeLast().rows,
    );
    final BorderRadiusGeometry? radius = styleSheet.tableBorder?.borderRadius;
    return radius != null ? ClipRRect(borderRadius: radius, child: table) : table;
  }

  Widget _buildImage(String src, String? title, String? alt) {
    final List<String> parts = src.split('#');
    if (parts.isEmpty) return const SizedBox();
    double? width, height;
    if (parts.length == 2) {
      final List<String> dims = parts.last.split('x');
      if (dims.length == 2) {
        width = double.tryParse(dims[0]);
        height = double.tryParse(dims[1]);
      }
    }
    final Uri? uri = Uri.tryParse(parts.first);
    if (uri == null) return const SizedBox();
    final Widget child =
        imageBuilder?.call(uri, title, alt) ?? kDefaultImageBuilder(uri, imageDirectory, width, height);
    return _linkHandlers.isNotEmpty
        ? GestureDetector(onTap: (_linkHandlers.last as TapGestureRecognizer).onTap, child: child)
        : child;
  }

  Widget _buildCheckbox(bool checked) => checkboxBuilder != null
      ? checkboxBuilder!(checked)
      : Padding(
          padding: styleSheet.listBulletPadding!,
          child: Icon(
            checked ? Icons.check_box : Icons.check_box_outline_blank,
            size: styleSheet.checkbox!.fontSize,
            color: styleSheet.checkbox!.color,
          ),
        );

  Widget _buildBullet(String listTag) {
    final int index = _blocks.last.nextListIndex;
    final bool isUnordered = listTag == 'ul';
    return Padding(
      padding: styleSheet.listBulletPadding!,
      child: bulletBuilder != null
          ? bulletBuilder!(MarkdownBulletParameters(
              index: index,
              style: isUnordered ? BulletStyle.unorderedList : BulletStyle.orderedList,
              nestLevel: _listIndents.length - 1,
            ))
          : Text(
              isUnordered ? '•' : '${index + 1}.',
              textAlign: isUnordered ? TextAlign.center : TextAlign.right,
              style: styleSheet.listBullet,
            ),
    );
  }

  Widget _buildTableCell(List<Widget?> children, {TextAlign? textAlign, bool isHeader = false}) => TableCell(
        child: Padding(
          padding: isHeader && styleSheet.tableHeadCellsPadding != null
              ? styleSheet.tableHeadCellsPadding!
              : styleSheet.tableCellsPadding!,
          child: DefaultTextStyle(
            style: isHeader && styleSheet.tableHead != null ? styleSheet.tableHead! : styleSheet.tableBody!,
            textAlign: textAlign,
            child: Wrap(
              alignment: switch (textAlign) {
                TextAlign.center => WrapAlignment.center,
                TextAlign.right => WrapAlignment.end,
                _ => WrapAlignment.start,
              },
              children: children as List<Widget>,
            ),
          ),
        ),
      );

  Widget _buildPadding(EdgeInsets padding, Widget child) =>
      padding == EdgeInsets.zero ? child : Padding(padding: padding, child: child);

  void _addParentInlineIfNeeded(String? tag) {
    if (_inlines.isEmpty) {
      _inlines.add(_InlineElement(
        tag,
        style: _isInBlockquote ? styleSheet.blockquote : (tag != null ? styleSheet.styles[tag] : null),
      ));
    }
  }

  void _addBlockChild(Widget child) {
    final _BlockElement parent = _blocks.last;
    if (parent.children.isNotEmpty) parent.children.add(SizedBox(height: styleSheet.blockSpacing));
    parent.children.add(child);
    parent.nextListIndex += 1;
  }

  void _addAnonymousBlockIfNeeded() {
    if (_inlines.isEmpty) return;
    WrapAlignment blockAlignment = WrapAlignment.start;
    TextAlign textAlign = TextAlign.start;
    EdgeInsets textPadding = EdgeInsets.zero;
    if (_isBlockTag(_currentBlockTag)) {
      blockAlignment = _wrapAlignmentForBlockTag(_currentBlockTag);
      textAlign = _textAlignForBlockTag(_currentBlockTag);
      textPadding = paddingBuilders[_currentBlockTag]?.getPadding() ?? _textPaddingForBlockTag(_currentBlockTag);
    }
    final _InlineElement inline = _inlines.single;
    if (inline.children.isNotEmpty) {
      final Wrap wrap = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        alignment: blockAlignment,
        children: _mergeInlineChildren(inline.children, textAlign),
      );
      _addBlockChild(_buildPadding(textPadding, wrap));
    }
    _inlines.clear();
  }

  Iterable<InlineSpan> _getInlineSpansFromSpan(InlineSpan span) {
    if (span is! TextSpan || span.runtimeType != TextSpan || span.children == null) return <InlineSpan>[span];
    return span.children!.map((InlineSpan childSpan) => childSpan is TextSpan && childSpan.runtimeType == TextSpan
        ? TextSpan(
            text: childSpan.text,
            recognizer: childSpan.recognizer,
            semanticsLabel: childSpan.semanticsLabel,
            style: childSpan.style?.merge(span.style),
          )
        : childSpan);
  }

  InlineSpan? _getInlineSpanFromText(Widget widget) => switch (widget) {
        SelectableText() => widget.textSpan,
        Text() => widget.textSpan,
        RichText() => widget.text,
        _ => null,
      };

  List<Widget> _mergeInlineChildren(List<Widget> children, TextAlign? textAlign) {
    final List<Widget> mergedWidgets = <Widget>[];
    bool lastIsText = false;
    for (final Widget child in children) {
      final InlineSpan? currentSpan = _getInlineSpanFromText(child);
      if (currentSpan == null) {
        mergedWidgets.add(child);
        lastIsText = false;
        continue;
      }
      List<InlineSpan> spans = <InlineSpan>[
        if (lastIsText) ..._getInlineSpansFromSpan(_getInlineSpanFromText(mergedWidgets.removeLast())!),
        ..._getInlineSpansFromSpan(currentSpan),
      ];
      spans = _mergeSimilarTextSpans(spans);
      final Widget mergedWidget;
      if (spans.isEmpty) {
        mergedWidget = child;
      } else {
        final InlineSpan first = spans.first;
        mergedWidget = _buildRichText(
          (spans.length == 1 && first is TextSpan) ? first : TextSpan(children: spans),
          textAlign: textAlign,
        );
      }
      mergedWidgets.add(mergedWidget);
      lastIsText = true;
    }
    final Widget Function(Text)? wrap = inlineTextWrapper;
    return wrap == null
        ? mergedWidgets
        : <Widget>[
            for (final Widget run in mergedWidgets)
              if (run is Text) wrap(run) else run
          ];
  }

  TextAlign _textAlignForBlockTag(String? blockTag) => switch (_wrapAlignmentForBlockTag(blockTag)) {
        WrapAlignment.start => TextAlign.start,
        WrapAlignment.center => TextAlign.center,
        WrapAlignment.end => TextAlign.end,
        WrapAlignment.spaceAround || WrapAlignment.spaceBetween || WrapAlignment.spaceEvenly => TextAlign.justify,
      };

  WrapAlignment _wrapAlignmentForBlockTag(String? blockTag) => switch (blockTag) {
        'p' => styleSheet.textAlign,
        'h1' => styleSheet.h1Align,
        'h2' => styleSheet.h2Align,
        'h3' => styleSheet.h3Align,
        'h4' => styleSheet.h4Align,
        'h5' => styleSheet.h5Align,
        'h6' => styleSheet.h6Align,
        'ul' => styleSheet.unorderedListAlign,
        'ol' => styleSheet.orderedListAlign,
        'blockquote' => styleSheet.blockquoteAlign,
        'pre' => styleSheet.codeblockAlign,
        _ => WrapAlignment.start,
      };

  EdgeInsets _textPaddingForBlockTag(String? blockTag) => switch (blockTag) {
        'p' => styleSheet.pPadding!,
        'h1' => styleSheet.h1Padding!,
        'h2' => styleSheet.h2Padding!,
        'h3' => styleSheet.h3Padding!,
        'h4' => styleSheet.h4Padding!,
        'h5' => styleSheet.h5Padding!,
        'h6' => styleSheet.h6Padding!,
        _ => EdgeInsets.zero,
      };

  List<InlineSpan> _mergeSimilarTextSpans(List<InlineSpan> textSpans) {
    if (textSpans.length < 2) return textSpans;
    final List<InlineSpan> mergedSpans = <InlineSpan>[];
    for (int i = 1; i < textSpans.length; i++) {
      final InlineSpan prev = mergedSpans.isEmpty ? textSpans.first : mergedSpans.removeLast();
      final InlineSpan next = textSpans[i];
      if (prev is TextSpan &&
          prev.runtimeType == TextSpan &&
          next is TextSpan &&
          next.runtimeType == TextSpan &&
          next.recognizer == prev.recognizer &&
          next.semanticsLabel == prev.semanticsLabel &&
          next.style == prev.style) {
        mergedSpans.add(TextSpan(
          text: prev.toPlainText() + next.toPlainText(),
          recognizer: prev.recognizer,
          semanticsLabel: prev.semanticsLabel,
          style: prev.style,
        ));
      } else {
        mergedSpans
          ..add(prev)
          ..add(next);
      }
    }
    return mergedSpans;
  }

  Widget _buildRichText(TextSpan text, {TextAlign? textAlign, String? key}) {
    final Key k = key == null ? UniqueKey() : Key(key);
    final TextStyle? baseStyle = text.style ?? styleSheet.p;
    final StrutStyle? strutStyle = baseStyle != null
        ? StrutStyle(
            fontFamily: baseStyle.fontFamily,
            fontSize: baseStyle.fontSize ?? styleSheet.p?.fontSize,
            height: baseStyle.height ?? styleSheet.p?.height,
            leading: 0,
            forceStrutHeight: true,
          )
        : null;
    if (selectable) {
      return SelectableText.rich(
        text,
        textScaler: styleSheet.textScaler,
        textAlign: textAlign ?? TextAlign.start,
        strutStyle: strutStyle,
        onSelectionChanged: onSelectionChanged != null
            ? (TextSelection s, SelectionChangedCause? c) => onSelectionChanged!(text.toPlainText(), s, c)
            : null,
        onTap: onTapText,
        contextMenuBuilder: contextMenuBuilder,
        key: k,
      );
    }
    return Text.rich(text,
        textScaler: styleSheet.textScaler, textAlign: textAlign ?? TextAlign.start, strutStyle: strutStyle, key: k);
  }
}

class _ScrollControllerBuilder extends StatefulWidget {
  const _ScrollControllerBuilder({required this.builder, this.child});
  final ValueWidgetBuilder<ScrollController> builder;
  final Widget? child;
  @override
  State<_ScrollControllerBuilder> createState() => _ScrollControllerBuilderState();
}

class _ScrollControllerBuilderState extends State<_ScrollControllerBuilder> {
  final ScrollController _controller = ScrollController();
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller, widget.child);
}
