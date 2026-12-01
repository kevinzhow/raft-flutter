import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import 'design_primitives.dart';
import 'message_table_border.dart';
import 'message_row_recipe.dart' show RaftMessageSizeTier;
import 'raft/ui_tokens.dart' show RaftTokensUi;
import 'theme.dart';
import 'tokens/tokens.dart';

abstract final class MessageContentPrimitive {
  static const linkLight = Color(0xff1447e6), linkDark = Color(0xff8ec5ff);
  static const compactGap = 4.0, documentGap = 12.0;
  static const compactListIndent = 20.0, documentListIndent = 24.0;
  static const tableInset = EdgeInsets.symmetric(horizontal: 8, vertical: 4);
  static const inlineCodeScale = .875;
  static const collapseHeight = 320.0, collapseFadeHeight = 48.0;
  static const toggleGap = 4.0;
}

class MessageContentSemantic {
  const MessageContentSemantic(this.tokens);
  final RaftTokens tokens;
  Color get link => tokens.colors['foreground-link']!;
  Color get quote => tokens.muted;
  Color get quoteEdge => tokens.colors['line-seam']!;
  Color get collapseFade => tokens.panel;
  Color get toggleHover => tokens.colors['foreground']!;
  Color get toggle => tokens.colors['foreground-muted']!;
}

class MessageContentRecipe {
  MessageContentRecipe(
    this.tokens, {
    double? fontSize,
    this.document = false,
    this.mountedMessage = false,
    this.foreground,
    this.lineHeight,
  }) : fontSize =
           fontSize ??
           (mountedMessage && !document
               ? RaftMessageSizeTier.md.bodySizeFor(tokens)
               : 14),
       semantic = MessageContentSemantic(tokens);

  final double? lineHeight;
  final RaftTokens tokens;
  final double fontSize;
  final bool document;

  final bool mountedMessage;
  final Color? foreground;
  final MessageContentSemantic semantic;
  TextStyle get body =>
      RaftTypography.body(
        tokens,
        size: fontSize,
        line:
            lineHeight ??
            (document
                ? 24
                : mountedMessage
                ? RaftMessageSizeTier.matchingDisplay(
                        tokens,
                        fontSize,
                      )?.bodyLineFor(tokens) ??
                      fontSize * 20 / 14
                : fontSize * 20 / 14),
        color:
            foreground ??
            (mountedMessage && !document
                ? tokens.colors['foreground-message']
                : tokens.strong),
      ).copyWith(
        fontFamily: document ? tokens.headingFont : tokens.bodyFont,
        letterSpacing: mountedMessage && !document
            ? fontSize *
                  tokens.size('type.messageBody.tracking', fallback: -.01)
            : 0,
      );
  TextStyle get toggle => tokens.scale(
    RaftTypeScale.footnote,
    weight: FontWeight.w500,
    color: semantic.toggle,
  );
  TextStyle heading(int level) {
    final size = document
        ? switch (level) {
            1 => 30.0,
            2 => 24.0,
            3 => 20.0,
            _ => fontSize,
          }
        : fontSize *
              switch (level) {
                1 => 1.286,
                2 => 1.143,
                3 => 1.071,
                _ => 1.0,
              };
    return RaftTypography.body(
      tokens,
      size: size,
      line: size * 1.25,
      weight: FontWeight.w700,
      color: level == 6
          ? tokens.muted
          : foreground ??
                (mountedMessage && !document
                    ? tokens.colors['foreground-message']
                    : tokens.strong),
    ).copyWith(
      fontFamily: document ? tokens.headingFont : tokens.bodyFont,
      letterSpacing: mountedMessage && !document
          ? fontSize * tokens.size('type.messageBody.tracking', fallback: -.01)
          : 0,
    );
  }

  Map<String, MarkdownPaddingBuilder> headingPadding(String source) {
    final first = RegExp(r'^#{1,6}\s').firstMatch(source.trimLeft());
    final firstLevel = first == null ? 0 : first.group(0)!.trim().length;
    final gap = document
        ? MessageContentPrimitive.documentGap
        : MessageContentPrimitive.compactGap;
    return {
      for (var level = 1; level <= 6; level++)
        'h$level': _HeadingPadding(
          first: firstLevel == level,
          firstTop: document
              ? switch (level) {
                  1 => 24.0,
                  2 => 20.0,
                  3 => 16.0,
                  _ => 4.0,
                }
              : switch (level) {
                  1 => 12.0,
                  2 || 3 => 8.0,
                  _ => 4.0,
                },
          precedingGap: gap,
        ),
      'hr': _RulePadding(
        first: source.trimLeft().startsWith(
          RegExp(r'(-{3,}|\*{3,}|_{3,})\s*(\n|$)'),
        ),
        margin: 8,
        blockGap: gap,
      ),
    };
  }

  double get collapsedTableHalfStroke => tokens.border / 2;
  EdgeInsets get tableCellInset =>
      MessageContentPrimitive.tableInset +
      EdgeInsets.all(collapsedTableHalfStroke);
  EdgeInsets get tableOuterInset =>
      const EdgeInsets.symmetric(vertical: 4) +
      EdgeInsets.all(collapsedTableHalfStroke);
  MarkdownStyleSheet stylesheet(
    BuildContext context,
  ) => MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
    p: body,
    horizontalRuleDecoration: BoxDecoration(
      border: Border(top: BorderSide(color: tokens.colors['line-muted']!)),
    ),
    blockSpacing: document
        ? MessageContentPrimitive.documentGap
        : MessageContentPrimitive.compactGap,
    listIndent: document
        ? MessageContentPrimitive.documentListIndent
        : MessageContentPrimitive.compactListIndent,
    listBulletPadding: EdgeInsets.zero,
    listBullet: body,
    h1: heading(1),
    h2: heading(2),
    h3: heading(3),
    h4: heading(4),
    h5: heading(5),
    h6: heading(6),
    h1Padding: EdgeInsets.only(top: document ? 12 : 8, bottom: 0),
    h2Padding: EdgeInsets.only(top: document ? 8 : 4, bottom: 0),
    h3Padding: EdgeInsets.only(top: 4, bottom: 0),
    h4Padding: const EdgeInsets.only(top: 0, bottom: 0),
    h5Padding: const EdgeInsets.only(top: 0, bottom: 0),
    h6Padding: const EdgeInsets.only(top: 0, bottom: 0),
    blockquote: body.copyWith(
      color: semantic.quote,
      fontStyle: FontStyle.normal,
    ),
    blockquotePadding: const EdgeInsets.only(left: 10),
    blockquoteDecoration: BoxDecoration(
      border: Border(left: BorderSide(color: semantic.quoteEdge, width: 2)),
    ),
    tableHead: body.copyWith(fontWeight: FontWeight.w700, color: tokens.strong),
    tableHeadAlign: TextAlign.left,
    tableBody: body,
    tableColumnWidth: const IntrinsicColumnWidth(),
    tablePadding: tableOuterInset,
    tableHeadCellsDecoration: BoxDecoration(color: tokens.colors['fill-muted']),
    tableCellsPadding: tableCellInset,
    tableHeadCellsPadding: tableCellInset,
    tableBorder: MessageCollapsedTableBorder(
      color: tokens.colors['line-muted']!,
      width: tokens.border,
    ),
    a: body.copyWith(color: semantic.link),
    code: RaftTypography.mono(
      tokens,
      size: fontSize * MessageContentPrimitive.inlineCodeScale,
      line: fontSize * MessageContentPrimitive.inlineCodeScale * 1.3,
      color: tokens.strong,
    ).copyWith(backgroundColor: tokens.colors['fill-muted']),
  );
}

class DocumentAttachmentRecipe {
  const DocumentAttachmentRecipe(this.tokens);
  final RaftTokens tokens;
  EdgeInsets get inset => const EdgeInsets.all(16);
  EdgeInsets markdownInset(double viewportWidth) => EdgeInsets.symmetric(
    horizontal: viewportWidth >= 768 ? 40 : 24,
    vertical: viewportWidth >= 768 ? 48 : 32,
  );
  EdgeInsets get textInset => const EdgeInsets.all(16);

  bool get raft => true;
  BorderRadius get radius =>
      BorderRadius.circular(tokens.size('radius.container', fallback: 10));
  Color get background => tokens.colors['layer-sidebar']!;
  Color get paper => tokens.colors['layer-card']!;
  double get maxColumnWidth => 220;
  TextStyle get tableText => RaftTypography.mono(
    tokens,
    size: 12,
    line: 16,
    color: tokens.colors['foreground'],
  );
  TextStyle get text =>
      RaftTypography.mono(tokens, size: 12, line: 20, color: tokens.strong);
  TextStyle get heading => RaftTypography.body(
    tokens,
    size: 12,
    line: 16,
    weight: FontWeight.w700,
    color: tokens.muted,
  );
  Color get tableHeader => tokens.colors['fill-muted']!;
  Color get rowStripe => tokens.colors['fill-muted']!.withValues(
    alpha: tokens.colors['fill-muted']!.a * .5,
  );
  BorderSide get border =>
      BorderSide(color: tokens.colors['line-hairline']!, width: tokens.border);
  EdgeInsets get cellInset =>
      // ds-allow: Web MarkdownContent.tsx td `py-1` under border-collapse (4px + 0.25px measured row growth)
      const EdgeInsets.symmetric(horizontal: 8, vertical: 4.25);

  BorderSide get cellBorder =>
      BorderSide(color: tokens.colors['line-hairline']!, width: 1);
}

class _RulePadding extends MarkdownPaddingBuilder {
  _RulePadding({
    required this.first,
    required this.margin,
    required this.blockGap,
  });
  bool first;
  final double margin, blockGap;
  EdgeInsets current = EdgeInsets.zero;
  @override
  void visitElementBefore(dynamic element) {
    final collapsed = (margin - blockGap).clamp(0.0, margin).toDouble();
    current = EdgeInsets.only(
      top: first ? margin : collapsed,
      bottom: collapsed,
    );
    first = false;
  }

  @override
  EdgeInsets getPadding() => current;
}

class _HeadingPadding extends MarkdownPaddingBuilder {
  _HeadingPadding({
    required this.first,
    required this.firstTop,
    required this.precedingGap,
  });
  bool first;
  final double firstTop, precedingGap;
  EdgeInsets current = EdgeInsets.zero;
  @override
  void visitElementBefore(dynamic element) {
    current = EdgeInsets.only(
      top: first
          ? firstTop
          : (firstTop - precedingGap).clamp(0.0, double.infinity).toDouble(),
    );
    first = false;
  }

  @override
  EdgeInsets getPadding() => current;
}
