import 'markdown_comment_anchors.dart';

import 'package:flutter/material.dart';

import 'raft_selection_area.dart';

import 'localization.dart';
import 'lazy_markdown_document.dart';
import 'attachment_comment_scope.dart';
import 'document_anchors.dart';
import 'markdown_outline.dart';
import 'message_body.dart';
import 'message_content_tokens.dart';
import 'text_measure.dart';
import 'theme.dart';
import 'raft/tabs.dart';
import 'recipe_surface.dart';
import 'recipes/web_xlsx_tabs_layout.g.dart';

const raftLazyMarkdownChars = 4 * 1024;

const raftLazyTextLines = 1000;

const raftLazyCsvRows = 200;

class RaftDocumentPreview extends StatefulWidget {
  const RaftDocumentPreview({
    super.key,
    required this.data,
    this.truncated = false,
    @visibleForTesting this.lazyMarkdownChars = raftLazyMarkdownChars,
  });
  final Map<String, dynamic> data;
  final int lazyMarkdownChars;
  final bool truncated;
  @override
  State<RaftDocumentPreview> createState() => _RaftDocumentPreviewState();
}

class _RaftDocumentPreviewState extends State<RaftDocumentPreview> {
  int sheet = 0;

  final markdownScroll = ScrollController();

  final lazyTextScroll = ScrollController(), lazyCsvScroll = ScrollController();
  double lazyCsvRowHeight = 0;
  final markdownBody = GlobalKey();
  final lazyMarkdown = RaftLazyMarkdownHandle();
  String? _outlineSource;
  List<RaftMarkdownOutlineItem> _outline = const [];

  List<RaftMarkdownOutlineItem> outlineOf(String source) {
    if (_outlineSource != source) {
      _outline = raftExtractMarkdownOutline(source);
      _outlineSource = source;
    }
    return _outline;
  }

  @override
  void dispose() {
    markdownScroll.dispose();
    lazyTextScroll.dispose();
    lazyCsvScroll.dispose();
    super.dispose();
  }

  Future<void> revealHeading(RaftMarkdownOutlineItem item) async {
    await lazyMarkdown.expandAll?.call();
    await WidgetsBinding.instance.endOfFrame;
    final root = markdownBody.currentContext?.findRenderObject();
    if (!mounted || root == null || !markdownScroll.hasClients) return;
    final paragraph = raftFindHeadingParagraph(
      root,
      item,
      raftHeadingOccurrence(_outline, item),
    );
    if (paragraph != null) {
      raftScrollToParagraph(markdownScroll.position, paragraph);
    }
  }

  Widget _xlsxTabs(List<Map> sheets) {
    final t = RaftTokens.of(context);
    final rt = t.recipeTokens;
    final root = RaftWebXlsxTabsLayoutRecipe.resolve(tokens: rt).root;
    return Padding(
      padding: root.margin,
      child: RaftRecipeBox(
        style: root,
        tokens: rt,
        child: RaftTabsList<int>(
          tabs: [
            for (var i = 0; i < sheets.length; i++)
              RaftTabItem(value: i, label: '${sheets[i]['name'] ?? ''}'),
          ],
          value: sheet,
          onChanged: (next) => setState(() => sheet = next),
        ),
      ),
    );
  }

  Widget withOutline(
    BuildContext context,
    List<RaftMarkdownOutlineItem> outline,
    Widget document,
    double top,
  ) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1152),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: raftMarkdownOutlineWidth,
            child: ListenableBuilder(
              listenable: markdownScroll,
              builder: (context, _) {
                final scrolled = markdownScroll.hasClients
                    ? markdownScroll.offset
                    : 0.0;
                return SingleChildScrollView(
                  padding: EdgeInsets.only(
                    top: (top - scrolled).clamp(24.0, top),
                    bottom: 24,
                  ),
                  child: RaftMarkdownOutlineNav(
                    outline: outline,
                    onSelect: (item) => revealHeading(item),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 24),
          Expanded(child: document),
        ],
      ),
    ),
  );

  String? _linesSource;
  List<String> _lines = const [];

  List<String> linesOf(String source) {
    if (!identical(_linesSource, source)) {
      final lines = source.split(RegExp(r'\r?\n'));
      if (lines.length > 1 && lines.last.isEmpty) lines.removeLast();
      _lines = lines;
      _linesSource = source;
    }
    return _lines;
  }

  static String plural(int count, String one, String other) =>
      '$count ${count == 1 ? one : other}';

  static Map<int, TableColumnWidth> _columnWidths(
    BuildContext context,
    DocumentAttachmentRecipe recipe,
    List<String> headers,
    List<List> rows,
    double available,
  ) {
    double measure(String text, TextStyle style) =>
        raftTextWidth(TextSpan(text: text, style: style), maxLines: 1);
    final inset = recipe.cellInset.horizontal;
    final bold = recipe.tableText.copyWith(fontWeight: FontWeight.w700);
    final intrinsic = <double>[
      for (var i = 0; i < headers.length; i++)
        () {
          var width = measure(headers[i], bold);
          for (final row in rows) {
            if (i < row.length) {
              width = width > measure('${row[i]}', recipe.tableText)
                  ? width
                  : measure('${row[i]}', recipe.tableText);
            }
          }
          return (width.ceilToDouble() < recipe.maxColumnWidth
                  ? width.ceilToDouble()
                  : recipe.maxColumnWidth) +
              inset +
              1;
        }(),
    ];
    final total = intrinsic.fold<double>(0, (a, b) => a + b);
    final grow = available > total + 1 ? available / (total + 1) : 1.0;
    return {
      for (var i = 0; i < intrinsic.length; i++)
        i: FixedColumnWidth(intrinsic[i] * grow),
    };
  }

  Widget _lazyText(
    BuildContext context,
    DocumentAttachmentRecipe recipe,
    TextStyle label,
    List<String> lines,
    bool truncated,
    List<BoxShadow> shadow,
  ) => ColoredBox(
    color: recipe.background,
    child: Padding(
      padding: recipe.inset,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(raftText(context, 'Plain text preview'), style: label),
                if (truncated)
                  Text(raftText(context, 'Truncated'), style: label),
              ],
            ),
          ),
          Expanded(
            child: _PaneBox(
              clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
              decoration: BoxDecoration(
                borderRadius: recipe.radius,
                color: recipe.paper,
                border: Border.fromBorderSide(recipe.border),
                boxShadow: shadow,
              ),
              child: RaftSelectionArea(
                child: ListView.builder(
                  key: const ValueKey('lazy-text-lines'),
                  controller: lazyTextScroll,
                  padding: recipe.textInset,
                  itemCount: lines.length,
                  itemBuilder: (_, index) => RaftAnchorRow(
                    kind: 'lines',
                    number: index + 1,
                    text: lines[index],
                    child: Text(
                      lines[index].isEmpty ? ' ' : lines[index],
                      style: recipe.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _lazyCsv(
    BuildContext context,
    DocumentAttachmentRecipe recipe,
    TextStyle label,
    List<BoxShadow> shadow, {
    required List<String> headers,
    required List<List> rows,
    required String summary,
    required String footer,
  }) {
    final t = RaftTokens.of(context);
    final rowHeight =
        recipe.tableText.fontSize! * (recipe.tableText.height ?? 1.5) +
        recipe.cellInset.vertical +
        1;
    lazyCsvRowHeight = rowHeight;
    return ColoredBox(
      color: recipe.background,
      child: Padding(
        padding: recipe.inset,
        child: LayoutBuilder(
          builder: (context, bounds) {
            final widths = _columnWidths(
              context,
              recipe,
              headers,
              rows.take(raftLazyCsvRows).toList(),
              bounds.maxWidth - recipe.border.width * 2 - 2,
            );
            final sizes = [
              for (final width in widths.values)
                (width as FixedColumnWidth).value,
            ];
            final total = sizes.fold<double>(0, (a, b) => a + b);
            Widget cells(List cells, TextStyle style, Color? stripe) =>
                SizedBox(
                  height: rowHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: stripe,
                      border: Border(bottom: recipe.cellBorder),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < sizes.length; i++)
                          SizedBox(
                            width: sizes[i],
                            child: Padding(
                              padding: recipe.cellInset.copyWith(
                                top: 0,
                                bottom: 0,
                              ),
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  i < cells.length ? '${cells[i]}' : '',
                                  style: style,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
            return DefaultTextStyle.merge(
              style: recipe.tableText,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      runSpacing: 12,
                      children: [
                        Text(
                          raftText(context, 'CSV data preview'),
                          style: label.copyWith(fontFamily: t.monoFont),
                        ),
                        Text(
                          summary,
                          style: label.copyWith(fontFamily: t.monoFont),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: _PaneBox(
                      clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
                      decoration: BoxDecoration(
                        borderRadius: recipe.radius,
                        color: recipe.paper,
                        border: Border.fromBorderSide(recipe.border),
                        boxShadow: shadow,
                      ),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: SizedBox(
                          width: total > bounds.maxWidth - 2
                              ? total
                              : bounds.maxWidth - recipe.border.width * 2,
                          child: Column(
                            children: [
                              cells(
                                [
                                  for (var i = 0; i < headers.length; i++)
                                    headers[i].isEmpty
                                        ? raftFormat(
                                            context,
                                            'Column {index}',
                                            {'index': i + 1},
                                          )
                                        : headers[i],
                                ],
                                recipe.tableText.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: t.strong,
                                ),
                                recipe.tableHeader,
                              ),
                              Expanded(
                                child: ListView.builder(
                                  key: const ValueKey('lazy-csv-rows'),
                                  controller: lazyCsvScroll,
                                  itemExtent: rowHeight,
                                  itemCount: rows.length,
                                  itemBuilder: (_, index) => RaftAnchorRow(
                                    kind: 'csv-rows',
                                    number: index + 1,
                                    text: rows[index].join('\t'),
                                    child: cells(
                                      rows[index],
                                      recipe.tableText,
                                      index.isEven ? recipe.rowStripe : null,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(footer, style: label),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final kind = data['kind'];
    final sheets = (data['sheets'] as List? ?? []).whereType<Map>().toList();
    final selected = sheets.isEmpty
        ? data
        : sheets[sheet.clamp(0, sheets.length - 1)];
    final tabular = kind == 'csv' || kind == 'xlsx';
    final lineCount = kind == 'markdown' || tabular
        ? 0
        : linesOf('${data['text'] ?? ''}').length;
    final rowCount = tabular ? (selected['rows'] as List? ?? []).length : 0;
    if (kind == 'markdown') {
      return RaftMarkdownCommentAnchorHost(
        outline: outlineOf('${data['markdown'] ?? ''}'),
        expand: () async {
          await lazyMarkdown.expandAll?.call();
        },
        child: Builder(builder: buildPane),
      );
    }
    return RaftDocumentAnchorHost(
      totals: {'lines': lineCount, 'csv-rows': rowCount},
      scrollNear: scrollLazyNear,
      child: buildPane(context),
    );
  }

  void scrollLazyNear(String kind, int number) {
    final controller = kind == 'lines' ? lazyTextScroll : lazyCsvScroll;
    if (!controller.hasClients) return;
    final extent = kind == 'lines'
        ? (DocumentAttachmentRecipe(RaftTokens.of(context)).text.fontSize ??
                  12) *
              (DocumentAttachmentRecipe(RaftTokens.of(context)).text.height ??
                  1.6)
        : lazyCsvRowHeight;
    final target = ((number - 1) * extent).clamp(
      0.0,
      controller.position.maxScrollExtent,
    );
    controller.jumpTo(target);
  }

  Widget buildPane(BuildContext context) {
    final data = widget.data;
    final t = RaftTokens.of(context);
    final recipe = DocumentAttachmentRecipe(t);
    final sheets = (data['sheets'] as List? ?? []).whereType<Map>().toList();
    final selected = sheets.isEmpty
        ? data
        : sheets[sheet.clamp(0, sheets.length - 1)];
    final kind = data['kind'];
    final tabular = ['csv', 'xlsx'].contains(kind);
    final headers = (selected['headers'] as List? ?? [])
        .map((v) => '$v')
        .toList();
    final rows = (selected['rows'] as List? ?? []).whereType<List>().toList();
    final truncated =
        widget.truncated ||
        data['truncated'] == true ||
        selected['truncated'] == true;
    final label = TextStyle(
      fontFamily: t.headingFont,
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w700,
      color: t.muted,
    );
    final shadow = t.themeShadows.sm.outer;
    Widget pane(Widget child) => ColoredBox(
      color: kind == 'markdown' ? recipe.background : recipe.background,
      child: SingleChildScrollView(
        child: Padding(padding: recipe.inset, child: child),
      ),
    );
    final markdownSource = '${data['markdown'] ?? ''}';
    final outline = kind == 'markdown'
        ? outlineOf(markdownSource)
        : const <RaftMarkdownOutlineItem>[];
    final showOutline =
        outline.isNotEmpty &&
        MediaQuery.sizeOf(context).width >= raftMarkdownOutlineBreakpoint;
    if (kind == 'markdown' &&
        markdownSource.length > widget.lazyMarkdownChars) {
      final lazy = RaftLazyMarkdownDocument(
        key: markdownBody,
        source: markdownSource,
        recipe: recipe,
        truncated: truncated,
        shadow: shadow,
        controller: markdownScroll,
        handle: lazyMarkdown,
      );
      return showOutline
          ? ColoredBox(
              color: recipe.background,
              child: withOutline(
                context,
                outline,
                lazy,
                recipe.markdownInset(MediaQuery.sizeOf(context).width).top,
              ),
            )
          : lazy;
    }
    if (kind == 'markdown') {
      final width = MediaQuery.sizeOf(context).width;
      final document = ColoredBox(
        color: recipe.background,
        child: SingleChildScrollView(
          controller: markdownScroll,
          child: Padding(
            key: markdownBody,
            padding: recipe.markdownInset(width),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (truncated)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      raftText(
                        context,
                        'Preview truncated. Download the full file.',
                      ),
                    ),
                  ),
                _PaneBox(
                  clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
                  decoration: BoxDecoration(
                    borderRadius: recipe.radius,
                    color: recipe.paper,
                    border: Border.fromBorderSide(recipe.border),
                    boxShadow: shadow,
                  ),
                  child: Padding(
                    padding: width >= 768
                        ? const EdgeInsets.symmetric(
                            horizontal: 40,
                            vertical: 48,
                          )
                        : const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 32,
                          ),
                    child: RaftMessageBody(
                      key: ValueKey(markdownSource),
                      content: '${data['markdown'] ?? ''}',
                      fontSize: 16,
                      documentMode: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      return showOutline
          ? ColoredBox(
              color: recipe.background,
              child: withOutline(
                context,
                outline,
                document,
                recipe.markdownInset(width).top,
              ),
            )
          : document;
    }
    if (!tabular && '${data['text'] ?? ''}'.length > raftLazyTextLines) {
      final lines = linesOf('${data['text']}');
      if (lines.length > raftLazyTextLines) {
        return _lazyText(context, recipe, label, lines, truncated, shadow);
      }
    }
    if (!tabular) {
      final lines = '${data['text'] ?? ''}'.split(RegExp(r'\r?\n'));
      return pane(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(raftText(context, 'Plain text preview'), style: label),
                  if (truncated)
                    Text(raftText(context, 'Truncated'), style: label),
                ],
              ),
            ),
            _PaneBox(
              clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
              decoration: BoxDecoration(
                borderRadius: recipe.radius,
                color: recipe.paper,
                border: Border.fromBorderSide(recipe.border),
                boxShadow: shadow,
              ),
              child: Padding(
                padding: recipe.textInset,
                child:
                    RaftAttachmentCommentScope.maybeOf(context)?.commentMode ==
                        true
                    ? RaftSelectionArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < lines.length; i++)
                              RaftAnchorRow(
                                kind: 'lines',
                                number: i + 1,
                                text: lines[i],
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    lines[i].isEmpty ? ' ' : lines[i],
                                    style: recipe.text,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )
                    : SelectableText(
                        lines
                            .map((line) => line.isEmpty ? ' ' : line)
                            .join('\n'),
                        style: recipe.text,
                      ),
              ),
            ),
          ],
        ),
      );
    }
    final isXlsx = kind == 'xlsx';
    final rowCount = (selected['rowCount'] as num?)?.toInt() ?? rows.length;
    final columnCount =
        (selected['columnCount'] as num?)?.toInt() ?? headers.length;
    final empty = headers.isEmpty && rows.isEmpty;
    final footer = isXlsx
        ? (truncated
              ? raftFormat(
                  context,
                  'Preview truncated for performance. Showing the first {count} rows of this sheet.',
                  {'count': rows.length},
                )
              : raftFormat(context, 'Showing {shown} of {total} rows', {
                  'shown': rows.length,
                  'total': rowCount,
                }))
        : (truncated
              ? raftFormat(
                  context,
                  'Preview truncated for performance. Showing first {count} rows from the file prefix.',
                  {'count': rows.length},
                )
              : raftFormat(context, 'Showing {shown} of {total} rows', {
                  'shown': rows.length,
                  'total': rowCount,
                }));
    final summary = isXlsx
        ? plural(
            (data['sheetCount'] as num?)?.toInt() ?? sheets.length,
            'sheet',
            'sheets',
          )
        : '${truncated ? raftFormat(context, 'First {count} rows', {'count': rows.length}) : plural(rowCount, 'row', 'rows')} · ${plural(columnCount, 'column', 'columns')}';
    if (!isXlsx && rows.length > raftLazyCsvRows && headers.isNotEmpty) {
      return _lazyCsv(
        context,
        recipe,
        label,
        shadow,
        headers: headers,
        rows: rows,
        summary: summary,
        footer: footer,
      );
    }
    return pane(
      DefaultTextStyle.merge(
        style: recipe.tableText,
        child: LayoutBuilder(
          builder: (context, bounds) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: isXlsx ? 12 : 8),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      raftText(
                        context,
                        isXlsx ? 'XLSX data preview' : 'CSV data preview',
                      ),
                      style: label.copyWith(fontFamily: t.monoFont),
                    ),
                    Text(
                      summary,
                      style: label.copyWith(fontFamily: t.monoFont),
                    ),
                  ],
                ),
              ),
              if (isXlsx && sheets.length > 1) _xlsxTabs(sheets),
              if (empty)
                _PaneBox(
                  clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
                  decoration: BoxDecoration(
                    borderRadius: recipe.radius,
                    color: recipe.paper,
                    border: Border.fromBorderSide(recipe.border),
                    boxShadow: shadow,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      raftText(context, 'This spreadsheet is empty'),
                      style: TextStyle(
                        fontFamily: t.headingFont,
                        fontSize: 14,
                        height: 20 / 14,
                        fontWeight: FontWeight.w700,
                        color: t.strong,
                      ),
                    ),
                  ),
                )
              else
                _PaneBox(
                  clipBehavior: recipe.raft ? Clip.antiAlias : Clip.none,
                  decoration: BoxDecoration(
                    borderRadius: recipe.radius,
                    color: recipe.paper,
                    border: Border.fromBorderSide(recipe.border),
                    boxShadow: shadow,
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minWidth: bounds.maxWidth - recipe.border.width * 2,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.fromBorderSide(recipe.cellBorder),
                        ),
                        child: Table(
                          columnWidths: _columnWidths(
                            context,
                            recipe,
                            headers,
                            rows,
                            bounds.maxWidth - recipe.border.width * 2 - 2,
                          ),
                          border: TableBorder(
                            horizontalInside: recipe.cellBorder,
                            verticalInside: recipe.cellBorder,
                          ),
                          children: [
                            if (headers.isNotEmpty)
                              TableRow(
                                decoration: BoxDecoration(
                                  color: recipe.tableHeader,
                                ),
                                children: [
                                  for (var i = 0; i < headers.length; i++)
                                    Padding(
                                      padding: recipe.cellInset,
                                      child: ConstrainedBox(
                                        constraints: BoxConstraints(
                                          maxWidth: recipe.maxColumnWidth,
                                        ),
                                        child: Text(
                                          headers[i].isEmpty
                                              ? raftFormat(
                                                  context,
                                                  'Column {index}',
                                                  {'index': i + 1},
                                                )
                                              : headers[i],
                                          style: recipe.tableText.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: t.strong,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            for (
                              var rowIndex = 0;
                              rowIndex < rows.length;
                              rowIndex++
                            )
                              if (headers.isNotEmpty)
                                TableRow(
                                  decoration: BoxDecoration(
                                    color: rowIndex.isEven
                                        ? recipe.rowStripe
                                        : null,
                                  ),
                                  children: [
                                    for (var i = 0; i < headers.length; i++)
                                      RaftAnchorRow(
                                        kind: 'csv-rows',
                                        number: rowIndex + 1,
                                        text: rows[rowIndex].join('\t'),
                                        child: Padding(
                                          padding: recipe.cellInset,
                                          child: ConstrainedBox(
                                            constraints: BoxConstraints(
                                              maxWidth: recipe.maxColumnWidth,
                                            ),
                                            child: Semantics(
                                              label: i < rows[rowIndex].length
                                                  ? '${rows[rowIndex][i]}'
                                                  : '',
                                              excludeSemantics: true,
                                              child: SelectableText(
                                                i < rows[rowIndex].length
                                                    ? '${rows[rowIndex][i]}'
                                                    : '',
                                                style: recipe.tableText,
                                                maxLines: 1,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              if (!empty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(footer, style: label),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaneBox extends StatelessWidget {
  const _PaneBox({
    required this.clipBehavior,
    required this.decoration,
    required this.child,
  });

  final Clip clipBehavior;
  final BoxDecoration decoration;
  final Widget child;

  @override
  Widget build(BuildContext context) => clipBehavior == Clip.none
      ? DecoratedBox(decoration: decoration, child: child)
      : Container(
          clipBehavior: clipBehavior,
          decoration: decoration,
          child: child,
        );
}
