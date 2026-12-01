// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

/// Defines which [TextStyle] objects to use for which Markdown elements.
class MarkdownStyleSheet {
  /// Creates an explicit mapping of [TextStyle] objects to Markdown elements.
  MarkdownStyleSheet({
    this.a,
    this.p,
    this.pPadding,
    this.code,
    this.h1,
    this.h1Padding,
    this.h2,
    this.h2Padding,
    this.h3,
    this.h3Padding,
    this.h4,
    this.h4Padding,
    this.h5,
    this.h5Padding,
    this.h6,
    this.h6Padding,
    this.em,
    this.strong,
    this.del,
    this.blockquote,
    this.img,
    this.checkbox,
    this.blockSpacing,
    this.listIndent,
    this.listBullet,
    this.listBulletPadding,
    this.tableHead,
    this.tableBody,
    this.tableHeadAlign,
    this.tablePadding,
    this.tableBorder,
    this.tableColumnWidth,
    this.tableScrollbarThumbVisibility,
    this.tableCellsPadding,
    this.tableCellsDecoration,
    this.tableHeadCellsPadding,
    this.tableHeadCellsDecoration,
    this.tableVerticalAlignment = TableCellVerticalAlignment.middle,
    this.blockquotePadding,
    this.blockquoteDecoration,
    this.codeblockPadding,
    this.codeblockDecoration,
    this.horizontalRuleDecoration,
    this.textAlign = WrapAlignment.start,
    this.h1Align = WrapAlignment.start,
    this.h2Align = WrapAlignment.start,
    this.h3Align = WrapAlignment.start,
    this.h4Align = WrapAlignment.start,
    this.h5Align = WrapAlignment.start,
    this.h6Align = WrapAlignment.start,
    this.unorderedListAlign = WrapAlignment.start,
    this.orderedListAlign = WrapAlignment.start,
    this.blockquoteAlign = WrapAlignment.start,
    this.codeblockAlign = WrapAlignment.start,
    this.superscriptFontFeatureTag,
    @Deprecated('Use textScaler instead.') this.textScaleFactor,
    TextScaler? textScaler,
  })  : assert(
          textScaler == null || textScaleFactor == null,
          'textScaleFactor is deprecated and cannot be specified when textScaler is specified.',
        ),
        textScaler = textScaler ?? (textScaleFactor == null ? null : TextScaler.linear(textScaleFactor)),
        _styles = <String, TextStyle?>{
          'a': a,
          'p': p,
          'li': p,
          'code': code,
          'pre': p,
          'h1': h1,
          'h2': h2,
          'h3': h3,
          'h4': h4,
          'h5': h5,
          'h6': h6,
          'em': em,
          'strong': strong,
          'del': del,
          'blockquote': blockquote,
          'img': img,
          'table': p,
          'th': tableHead,
          'tr': tableBody,
          'td': tableBody,
        };

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided [ThemeData].
  factory MarkdownStyleSheet.fromTheme(ThemeData theme) {
    assert(theme.textTheme.bodyMedium?.fontSize != null);
    return _fromTheme(theme, large: false);
  }

  static MarkdownStyleSheet _fromTheme(ThemeData theme, {required bool large}) {
    final TextTheme tt = theme.textTheme;
    final TextStyle body = tt.bodyMedium!;
    return MarkdownStyleSheet(
      a: const TextStyle(color: Colors.blue),
      p: body,
      pPadding: EdgeInsets.zero,
      code: body.copyWith(
          backgroundColor: theme.cardTheme.color, fontFamily: 'monospace', fontSize: body.fontSize! * 0.85),
      h1: large ? tt.displayMedium : tt.headlineSmall,
      h1Padding: EdgeInsets.zero,
      h2: large ? tt.displaySmall : tt.titleLarge,
      h2Padding: EdgeInsets.zero,
      h3: large ? tt.headlineMedium : tt.titleMedium,
      h3Padding: EdgeInsets.zero,
      h4: large ? tt.headlineSmall : tt.bodyLarge,
      h4Padding: EdgeInsets.zero,
      h5: large ? tt.titleLarge : tt.bodyLarge,
      h5Padding: EdgeInsets.zero,
      h6: large ? tt.titleMedium : tt.bodyLarge,
      h6Padding: EdgeInsets.zero,
      em: const TextStyle(fontStyle: FontStyle.italic),
      strong: const TextStyle(fontWeight: FontWeight.bold),
      del: const TextStyle(decoration: TextDecoration.lineThrough),
      blockquote: body,
      img: body,
      checkbox: body.copyWith(color: theme.primaryColor),
      blockSpacing: 8.0,
      listIndent: 24.0,
      listBullet: body,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: const TextStyle(fontWeight: FontWeight.w600),
      tableBody: body,
      tableHeadAlign: TextAlign.center,
      tablePadding: const EdgeInsets.only(bottom: 4.0),
      tableBorder: TableBorder.all(color: theme.dividerColor),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      tableCellsDecoration: const BoxDecoration(),
      blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      blockquoteDecoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(3),
        border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 3)),
      ),
      codeblockPadding: const EdgeInsets.all(8.0),
      codeblockDecoration: BoxDecoration(
        color: theme.cardTheme.color ?? theme.cardColor,
        borderRadius: BorderRadius.circular(2.0),
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(width: 5.0, color: theme.dividerColor)),
      ),
    );
  }

  /// Creates a [MarkdownStyleSheet] from the [TextStyle]s in the provided [CupertinoThemeData].
  factory MarkdownStyleSheet.fromCupertinoTheme(CupertinoThemeData theme) {
    final TextStyle base = theme.textTheme.textStyle;
    assert(base.fontSize != null);
    final bool dark = theme.brightness == Brightness.dark;
    Color pick(CupertinoDynamicColor c) => dark ? c.darkColor : c.color;
    final Color grey6 = pick(CupertinoColors.systemGrey6);
    final Color grey4 = pick(CupertinoColors.systemGrey4);
    TextStyle h(double delta) =>
        base.copyWith(fontWeight: FontWeight.w500, fontSize: delta == 0 ? null : base.fontSize! + delta);
    return MarkdownStyleSheet(
      a: base.copyWith(color: pick(CupertinoColors.link)),
      p: base,
      pPadding: EdgeInsets.zero,
      code: base.copyWith(fontFamily: 'monospace', fontSize: base.fontSize! * 0.85),
      h1: h(10),
      h1Padding: EdgeInsets.zero,
      h2: h(8),
      h2Padding: EdgeInsets.zero,
      h3: h(6),
      h3Padding: EdgeInsets.zero,
      h4: h(4),
      h4Padding: EdgeInsets.zero,
      h5: h(2),
      h5Padding: EdgeInsets.zero,
      h6: h(0),
      h6Padding: EdgeInsets.zero,
      em: base.copyWith(fontStyle: FontStyle.italic),
      strong: base.copyWith(fontWeight: FontWeight.bold),
      del: base.copyWith(decoration: TextDecoration.lineThrough),
      blockquote: base,
      img: base,
      checkbox: base.copyWith(color: theme.primaryColor),
      blockSpacing: 8,
      listIndent: 24,
      listBullet: base,
      listBulletPadding: const EdgeInsets.only(right: 4),
      tableHead: base.copyWith(fontWeight: FontWeight.w600),
      tableBody: base,
      tableHeadAlign: TextAlign.center,
      tablePadding: const EdgeInsets.only(bottom: 8),
      tableBorder: TableBorder.all(color: CupertinoColors.separator, width: 0),
      tableColumnWidth: const FlexColumnWidth(),
      tableCellsPadding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      tableCellsDecoration: BoxDecoration(color: grey6),
      blockquotePadding: const EdgeInsets.all(16),
      blockquoteDecoration: BoxDecoration(color: grey6, border: Border(left: BorderSide(color: grey4, width: 4))),
      codeblockPadding: const EdgeInsets.all(8),
      codeblockDecoration: BoxDecoration(color: grey6),
      horizontalRuleDecoration: BoxDecoration(border: Border(top: BorderSide(color: grey4))),
    );
  }

  /// Creates a [MarkdownStyleSheet] from [ThemeData] using larger heading styles.
  factory MarkdownStyleSheet.largeFromTheme(ThemeData theme) => _fromTheme(theme, large: true);

  /// Creates a [MarkdownStyleSheet] based on the current style with overrides.
  MarkdownStyleSheet copyWith({
    TextStyle? a,
    TextStyle? p,
    EdgeInsets? pPadding,
    TextStyle? code,
    TextStyle? h1,
    EdgeInsets? h1Padding,
    TextStyle? h2,
    EdgeInsets? h2Padding,
    TextStyle? h3,
    EdgeInsets? h3Padding,
    TextStyle? h4,
    EdgeInsets? h4Padding,
    TextStyle? h5,
    EdgeInsets? h5Padding,
    TextStyle? h6,
    EdgeInsets? h6Padding,
    TextStyle? em,
    TextStyle? strong,
    TextStyle? del,
    TextStyle? blockquote,
    TextStyle? img,
    TextStyle? checkbox,
    double? blockSpacing,
    double? listIndent,
    TextStyle? listBullet,
    EdgeInsets? listBulletPadding,
    TextStyle? tableHead,
    TextStyle? tableBody,
    TextAlign? tableHeadAlign,
    EdgeInsets? tablePadding,
    TableBorder? tableBorder,
    TableColumnWidth? tableColumnWidth,
    bool? tableScrollbarThumbVisibility,
    EdgeInsets? tableCellsPadding,
    Decoration? tableCellsDecoration,
    EdgeInsets? tableHeadCellsPadding,
    Decoration? tableHeadCellsDecoration,
    TableCellVerticalAlignment? tableVerticalAlignment,
    EdgeInsets? blockquotePadding,
    Decoration? blockquoteDecoration,
    EdgeInsets? codeblockPadding,
    Decoration? codeblockDecoration,
    Decoration? horizontalRuleDecoration,
    WrapAlignment? textAlign,
    WrapAlignment? h1Align,
    WrapAlignment? h2Align,
    WrapAlignment? h3Align,
    WrapAlignment? h4Align,
    WrapAlignment? h5Align,
    WrapAlignment? h6Align,
    WrapAlignment? unorderedListAlign,
    WrapAlignment? orderedListAlign,
    WrapAlignment? blockquoteAlign,
    WrapAlignment? codeblockAlign,
    String? superscriptFontFeatureTag,
    @Deprecated('Use textScaler instead.') double? textScaleFactor,
    TextScaler? textScaler,
  }) {
    assert(
      textScaler == null || textScaleFactor == null,
      'textScaleFactor is deprecated and cannot be specified when textScaler is specified.',
    );
    return MarkdownStyleSheet(
      a: a ?? this.a,
      p: p ?? this.p,
      pPadding: pPadding ?? this.pPadding,
      code: code ?? this.code,
      h1: h1 ?? this.h1,
      h1Padding: h1Padding ?? this.h1Padding,
      h2: h2 ?? this.h2,
      h2Padding: h2Padding ?? this.h2Padding,
      h3: h3 ?? this.h3,
      h3Padding: h3Padding ?? this.h3Padding,
      h4: h4 ?? this.h4,
      h4Padding: h4Padding ?? this.h4Padding,
      h5: h5 ?? this.h5,
      h5Padding: h5Padding ?? this.h5Padding,
      h6: h6 ?? this.h6,
      h6Padding: h6Padding ?? this.h6Padding,
      em: em ?? this.em,
      strong: strong ?? this.strong,
      del: del ?? this.del,
      blockquote: blockquote ?? this.blockquote,
      img: img ?? this.img,
      checkbox: checkbox ?? this.checkbox,
      blockSpacing: blockSpacing ?? this.blockSpacing,
      listIndent: listIndent ?? this.listIndent,
      listBullet: listBullet ?? this.listBullet,
      listBulletPadding: listBulletPadding ?? this.listBulletPadding,
      tableHead: tableHead ?? this.tableHead,
      tableBody: tableBody ?? this.tableBody,
      tableHeadAlign: tableHeadAlign ?? this.tableHeadAlign,
      tablePadding: tablePadding ?? this.tablePadding,
      tableBorder: tableBorder ?? this.tableBorder,
      tableColumnWidth: tableColumnWidth ?? this.tableColumnWidth,
      tableScrollbarThumbVisibility: tableScrollbarThumbVisibility,
      tableCellsPadding: tableCellsPadding ?? this.tableCellsPadding,
      tableCellsDecoration: tableCellsDecoration ?? this.tableCellsDecoration,
      tableHeadCellsPadding: tableHeadCellsPadding ?? this.tableHeadCellsPadding,
      tableHeadCellsDecoration: tableHeadCellsDecoration ?? this.tableHeadCellsDecoration,
      tableVerticalAlignment: tableVerticalAlignment ?? this.tableVerticalAlignment,
      blockquotePadding: blockquotePadding ?? this.blockquotePadding,
      blockquoteDecoration: blockquoteDecoration ?? this.blockquoteDecoration,
      codeblockPadding: codeblockPadding ?? this.codeblockPadding,
      codeblockDecoration: codeblockDecoration ?? this.codeblockDecoration,
      horizontalRuleDecoration: horizontalRuleDecoration ?? this.horizontalRuleDecoration,
      textAlign: textAlign ?? this.textAlign,
      h1Align: h1Align ?? this.h1Align,
      h2Align: h2Align ?? this.h2Align,
      h3Align: h3Align ?? this.h3Align,
      h4Align: h4Align ?? this.h4Align,
      h5Align: h5Align ?? this.h5Align,
      h6Align: h6Align ?? this.h6Align,
      unorderedListAlign: unorderedListAlign ?? this.unorderedListAlign,
      orderedListAlign: orderedListAlign ?? this.orderedListAlign,
      blockquoteAlign: blockquoteAlign ?? this.blockquoteAlign,
      codeblockAlign: codeblockAlign ?? this.codeblockAlign,
      superscriptFontFeatureTag: superscriptFontFeatureTag ?? this.superscriptFontFeatureTag,
      textScaler: textScaler ?? (textScaleFactor == null ? this.textScaler : null),
      textScaleFactor: textScaleFactor ?? (textScaler == null ? this.textScaleFactor : null),
    );
  }

  /// Returns a new style sheet combining this style with [other].
  MarkdownStyleSheet merge(MarkdownStyleSheet? other) {
    if (other == null) return this;
    return copyWith(
      a: a!.merge(other.a),
      p: p!.merge(other.p),
      pPadding: other.pPadding,
      code: code!.merge(other.code),
      h1: h1!.merge(other.h1),
      h1Padding: other.h1Padding,
      h2: h2!.merge(other.h2),
      h2Padding: other.h2Padding,
      h3: h3!.merge(other.h3),
      h3Padding: other.h3Padding,
      h4: h4!.merge(other.h4),
      h4Padding: other.h4Padding,
      h5: h5!.merge(other.h5),
      h5Padding: other.h5Padding,
      h6: h6!.merge(other.h6),
      h6Padding: other.h6Padding,
      em: em!.merge(other.em),
      strong: strong!.merge(other.strong),
      del: del!.merge(other.del),
      blockquote: blockquote!.merge(other.blockquote),
      img: img!.merge(other.img),
      checkbox: checkbox!.merge(other.checkbox),
      blockSpacing: other.blockSpacing,
      listIndent: other.listIndent,
      listBullet: listBullet!.merge(other.listBullet),
      listBulletPadding: other.listBulletPadding,
      tableHead: tableHead!.merge(other.tableHead),
      tableBody: tableBody!.merge(other.tableBody),
      tableHeadAlign: other.tableHeadAlign,
      tablePadding: other.tablePadding,
      tableBorder: other.tableBorder,
      tableColumnWidth: other.tableColumnWidth,
      tableScrollbarThumbVisibility: other.tableScrollbarThumbVisibility,
      tableCellsPadding: other.tableCellsPadding,
      tableCellsDecoration: other.tableCellsDecoration,
      tableHeadCellsPadding: other.tableHeadCellsPadding,
      tableHeadCellsDecoration: other.tableHeadCellsDecoration,
      tableVerticalAlignment: other.tableVerticalAlignment,
      blockquotePadding: other.blockquotePadding,
      blockquoteDecoration: other.blockquoteDecoration,
      codeblockPadding: other.codeblockPadding,
      codeblockDecoration: other.codeblockDecoration,
      horizontalRuleDecoration: other.horizontalRuleDecoration,
      textAlign: other.textAlign,
      h1Align: other.h1Align,
      h2Align: other.h2Align,
      h3Align: other.h3Align,
      h4Align: other.h4Align,
      h5Align: other.h5Align,
      h6Align: other.h6Align,
      unorderedListAlign: other.unorderedListAlign,
      orderedListAlign: other.orderedListAlign,
      blockquoteAlign: other.blockquoteAlign,
      codeblockAlign: other.codeblockAlign,
      textScaleFactor: other.textScaleFactor,
      superscriptFontFeatureTag: other.superscriptFontFeatureTag,
      textScaler: other.textScaleFactor == null ? other.textScaler : null,
    );
  }

  /// Text styles for Markdown elements.
  final TextStyle? a,
      p,
      code,
      h1,
      h2,
      h3,
      h4,
      h5,
      h6,
      em,
      strong,
      del,
      blockquote,
      img,
      checkbox,
      listBullet,
      tableHead,
      tableBody;

  /// Paddings for Markdown elements.
  final EdgeInsets? pPadding,
      h1Padding,
      h2Padding,
      h3Padding,
      h4Padding,
      h5Padding,
      h6Padding,
      listBulletPadding,
      tablePadding,
      tableCellsPadding,
      tableHeadCellsPadding,
      blockquotePadding,
      codeblockPadding;

  /// Spacing and indentation amounts.
  final double? blockSpacing, listIndent;

  /// The [TextAlign] to use for `th` elements.
  final TextAlign? tableHeadAlign;

  /// The [TableBorder] to use for `table` elements.
  final TableBorder? tableBorder;

  /// The [TableColumnWidth] to use for `th` and `td` elements.
  final TableColumnWidth? tableColumnWidth;

  /// The scrollbar thumbVisibility when the table is scrollable.
  final bool? tableScrollbarThumbVisibility;

  /// Decorations for tables, blockquotes, code blocks, and horizontal rules.
  final Decoration? tableCellsDecoration,
      tableHeadCellsDecoration,
      blockquoteDecoration,
      codeblockDecoration,
      horizontalRuleDecoration;

  /// The [TableCellVerticalAlignment] to use for `th` and `td` elements.
  final TableCellVerticalAlignment tableVerticalAlignment;

  /// Block alignments for Markdown elements.
  final WrapAlignment textAlign,
      h1Align,
      h2Align,
      h3Align,
      h4Align,
      h5Align,
      h6Align,
      unorderedListAlign,
      orderedListAlign,
      blockquoteAlign,
      codeblockAlign;

  /// The text scaler to use in textual elements.
  final TextScaler? textScaler;

  /// Deprecated text scale factor.
  @Deprecated('Use textScaler instead.')
  final double? textScaleFactor;

  /// Custom font feature tag for superscripts in footnotes.
  final String? superscriptFontFeatureTag;

  /// A [Map] from element name to the corresponding [TextStyle] object.
  Map<String, TextStyle?> get styles => _styles;
  final Map<String, TextStyle?> _styles;

  List<Object?> get _eqProps => <Object?>[
        a,
        p,
        pPadding,
        code,
        h1,
        h1Padding,
        h2,
        h2Padding,
        h3,
        h3Padding,
        h4,
        h4Padding,
        h5,
        h5Padding,
        h6,
        h6Padding,
        em,
        strong,
        del,
        blockquote,
        img,
        checkbox,
        blockSpacing,
        listIndent,
        listBullet,
        listBulletPadding,
        tableHead,
        tableBody,
        tableHeadAlign,
        tablePadding,
        tableBorder,
        tableColumnWidth,
        tableCellsPadding,
        tableCellsDecoration,
        tableHeadCellsPadding,
        tableHeadCellsDecoration,
        tableVerticalAlignment,
        blockquotePadding,
        blockquoteDecoration,
        codeblockPadding,
        codeblockDecoration,
        horizontalRuleDecoration,
        textAlign,
        h1Align,
        h2Align,
        h3Align,
        h4Align,
        h5Align,
        h6Align,
        unorderedListAlign,
        orderedListAlign,
        blockquoteAlign,
        codeblockAlign,
        superscriptFontFeatureTag,
        textScaler,
      ];

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other.runtimeType == MarkdownStyleSheet && other is MarkdownStyleSheet && listEquals(_eqProps, other._eqProps));

  @override
  // ignore: avoid_equals_and_hash_code_on_mutable_classes
  int get hashCode => Object.hashAll(<Object?>[..._eqProps, textScaleFactor]);
}
