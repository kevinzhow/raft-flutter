import 'markdown_comment_anchors.dart';
import 'markdown_outline.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show
        ClearSelectionEvent,
        ScrollCacheExtent,
        SelectAllSelectionEvent,
        SelectionEvent,
        SelectionResult;
import 'package:flutter/scheduler.dart';

import 'localization.dart';
import 'markdown_blocks.dart';
import 'message_body.dart';
import 'message_content_tokens.dart';
import 'raft_selection_area.dart';

class RaftParsedMarkdown {
  const RaftParsedMarkdown(this.blocks, this.bodies);
  final List<String> blocks;
  final List<RaftPreparedBody> bodies;
}

const raftLazyMarkdownBlockChars = 2500;

RaftParsedMarkdown raftParseMarkdownDocument(String source) {
  final blocks = raftSplitMarkdownBlocks(
    source,
    target: raftLazyMarkdownBlockChars,
  );
  return RaftParsedMarkdown(blocks, [
    for (final block in blocks) raftPrepareBody(block),
  ]);
}

@visibleForTesting
Future<RaftParsedMarkdown> Function(String source) raftMarkdownDocumentParser =
    (source) => compute(raftParseMarkdownDocument, source);

final _parsedDocuments = <String, RaftParsedMarkdown>{};
const _parsedDocumentsKept = 4;

@visibleForTesting
void clearParsedMarkdownDocuments() => _parsedDocuments.clear();

class RaftLazyMarkdownHandle {
  Future<void> Function()? expandAll;
}

class RaftLazyMarkdownDocument extends StatefulWidget {
  const RaftLazyMarkdownDocument({
    super.key,
    required this.source,
    required this.recipe,
    required this.truncated,
    required this.shadow,
    this.controller,
    this.handle,
  });
  final String source;

  final ScrollController? controller;
  final RaftLazyMarkdownHandle? handle;
  final DocumentAttachmentRecipe recipe;
  final bool truncated;
  final List<BoxShadow> shadow;

  @override
  State<RaftLazyMarkdownDocument> createState() =>
      _RaftLazyMarkdownDocumentState();
}

const _wholeDocument = 200000.0;

const _blockGap = 16.0;

String firstMarkdownBlock(String source) {
  var length = raftLazyMarkdownBlockChars * 2;
  while (true) {
    if (length >= source.length) {
      return raftSplitMarkdownBlocks(
        source,
        target: raftLazyMarkdownBlockChars,
      ).first;
    }
    final blocks = raftSplitMarkdownBlocks(
      source.substring(0, length),
      target: raftLazyMarkdownBlockChars,
    );
    if (blocks.length > 1) return blocks.first;
    length *= 2;
  }
}

class _RaftLazyMarkdownDocumentState extends State<RaftLazyMarkdownDocument> {
  RaftParsedMarkdown? parsed;

  String? firstBlock;

  var expanded = false, selectAllPending = false;

  var pinned = false;
  BuildContext? insideArea;

  @override
  void initState() {
    super.initState();
    widget.handle?.expandAll = expandAll;
    load();
  }

  @override
  void didUpdateWidget(RaftLazyMarkdownDocument old) {
    super.didUpdateWidget(old);
    if (!identical(old.handle, widget.handle)) {
      old.handle?.expandAll = null;
      widget.handle?.expandAll = expandAll;
    }
    if (old.source != widget.source) {
      expanded = pinned = selectAllPending = false;
      insideArea = null;
      load();
    }
  }

  @override
  void dispose() {
    widget.handle?.expandAll = null;
    super.dispose();
  }

  Future<void> expandAll() async {
    for (var frames = 0; mounted && parsed == null && frames < 300; frames++) {
      await SchedulerBinding.instance.endOfFrame;
    }
    pinned = true;
    if (!expanded && mounted) setState(() => expanded = true);
    await SchedulerBinding.instance.endOfFrame;
    await SchedulerBinding.instance.endOfFrame;
  }

  void adopt(String source, RaftParsedMarkdown value) {
    for (var i = 0; i < value.blocks.length; i++) {
      raftAdoptPreparedBody(value.blocks[i], value.bodies[i]);
    }
    _parsedDocuments.remove(source);
    _parsedDocuments[source] = value;
    if (_parsedDocuments.length > _parsedDocumentsKept) {
      _parsedDocuments.remove(_parsedDocuments.keys.first);
    }
  }

  void load() {
    final source = widget.source;
    final known = _parsedDocuments[source];
    if (known != null) {
      adopt(source, known);
      parsed = known;
      firstBlock = null;
      return;
    }
    parsed = null;
    firstBlock = firstMarkdownBlock(source);
    raftMarkdownDocumentParser(source).then(
      (value) {
        if (!mounted || widget.source != source) return;
        adopt(source, value);
        setState(() {
          parsed = value;
          firstBlock = null;
        });
      },
      onError: (Object error, StackTrace stack) {
        if (!mounted || widget.source != source) return;
        final value = raftParseMarkdownDocument(source);
        adopt(source, value);
        setState(() {
          parsed = value;
          firstBlock = null;
        });
      },
    );
  }

  void selectAllBlocks() {
    if (expanded) return;
    selectAllPending = true;
    setState(() => expanded = true);
    void select() {
      final region = insideArea
          ?.findAncestorStateOfType<SelectableRegionState>();
      if (!mounted || region == null) return;
      region.selectAll(SelectionChangedCause.toolbar);
    }

    void after(int frames) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (frames > 1) {
          after(frames - 1);
        } else {
          select();
        }
      });
      // ignore: raft_lints/avoid_unreviewed_idle_work -- four frames, once per user Select All; ends in select()
      SchedulerBinding.instance.scheduleFrame();
    }

    after(4);
  }

  void selectionCleared() {
    if (!expanded || selectAllPending || pinned) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (mounted && expanded && !selectAllPending) {
        setState(() => expanded = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final recipe = widget.recipe;
    final complete = parsed != null;
    final blocks = parsed?.blocks ?? [firstBlock!];
    final anchors = RaftMarkdownAnchorFragment.of(context);
    final headingCounts = anchors == null
        ? const <int>[]
        : [
            for (final block in blocks)
              raftExtractMarkdownOutline(block).length,
          ];
    final truncated = widget.truncated;
    final width = MediaQuery.sizeOf(context).width;
    final wide = width >= 768;
    final edge = wide ? 40.0 : 24.0, vertical = wide ? 48.0 : 32.0;
    final side = recipe.border;
    final notice = truncated ? 1 : 0;
    return ColoredBox(
      color: recipe.background,
      child: RaftSelectionArea(
        key: ValueKey(widget.source),
        onSelectionChanged: anchors?.selectionChanged,
        child: _SheetSelection(
          onSelectAll: complete && !expanded ? selectAllBlocks : null,
          onClear: selectionCleared,
          onSelectAllHandled: () => selectAllPending = false,
          child: Builder(
            builder: (context) {
              insideArea = context;
              return CustomScrollView(
                controller: widget.controller,
                scrollCacheExtent: expanded
                    ? const ScrollCacheExtent.pixels(_wholeDocument)
                    : null,
                slivers: [
                  SliverPadding(
                    padding: recipe
                        .markdownInset(width)
                        .copyWith(top: 0, bottom: 0),
                    sliver: SliverList.builder(
                      itemCount: blocks.length + notice,
                      itemBuilder: (context, index) {
                        if (index < notice) {
                          return Padding(
                            padding: EdgeInsets.only(top: vertical, bottom: 16),
                            child: Text(
                              raftText(
                                context,
                                'Preview truncated. Download the full file.',
                              ),
                            ),
                          );
                        }
                        final at = index - notice;
                        final first = at == 0,
                            last = complete && at == blocks.length - 1;
                        return Padding(
                          padding: EdgeInsets.only(
                            top: first && !truncated ? vertical : 0,
                            bottom: last ? vertical : 0,
                          ),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: recipe.paper,
                              border: Border(
                                left: side,
                                right: side,
                                top: first ? side : BorderSide.none,
                                bottom: last ? side : BorderSide.none,
                              ),
                              boxShadow: widget.shadow,
                            ),
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                edge,
                                first ? vertical : 0,
                                edge,
                                last ? vertical : _blockGap - _BlockBreak.reach,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  anchoredBlock(
                                    anchors,
                                    headingCounts,
                                    at,
                                    RaftMessageBody(
                                      content: blocks[at],
                                      fontSize: 16,
                                      documentMode: true,
                                      joinsAmbientSelection: true,
                                    ),
                                  ),
                                  if (!last) const _BlockBreak(),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BlockBreak extends StatelessWidget {
  const _BlockBreak();
  static const gap = 4.0, height = 1.0;

  static const reach = gap + height;

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(top: gap),
    // ignore: raft_lints/avoid_fixed_height_text -- invisible 1px selection anchor, not content
    child: SizedBox(
      height: height,
      child: ExcludeSemantics(
        child: Text(
          '\n',
          textScaler: TextScaler.noScaling,
          style: TextStyle(fontSize: 1, height: 1, color: Color(0x00000000)),
        ),
      ),
    ),
  );
}

class _SheetSelection extends StatefulWidget {
  const _SheetSelection({
    required this.onSelectAll,
    required this.onClear,
    required this.onSelectAllHandled,
    required this.child,
  });
  final VoidCallback? onSelectAll, onClear, onSelectAllHandled;
  final Widget child;

  @override
  State<_SheetSelection> createState() => _SheetSelectionState();
}

class _SheetSelectionState extends State<_SheetSelection> {
  late final _SheetDelegate delegate = _SheetDelegate(() => widget);

  @override
  void dispose() {
    delegate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SelectionContainer(delegate: delegate, child: widget.child);
}

class _SheetDelegate extends StaticSelectionContainerDelegate {
  _SheetDelegate(this.widget);
  final _SheetSelection Function() widget;

  @override
  SelectionResult dispatchSelectionEvent(SelectionEvent event) {
    final sheet = widget();
    if (event is SelectAllSelectionEvent) {
      final ask = sheet.onSelectAll;
      if (ask != null) {
        ask();
        return SelectionResult.end;
      }
      sheet.onSelectAllHandled?.call();
    } else if (event is ClearSelectionEvent) {
      sheet.onClear?.call();
    }
    return super.dispatchSelectionEvent(event);
  }
}

Widget anchoredBlock(
  RaftMarkdownAnchorFragment? anchors,
  List<int> counts,
  int at,
  Widget child,
) => anchors == null
    ? child
    : anchors.slice(
        counts.take(at).fold(0, (a, b) => a + b),
        counts[at],
        child,
      );
