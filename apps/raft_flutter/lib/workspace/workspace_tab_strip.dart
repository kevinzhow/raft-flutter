import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';

import 'workspace_drag.dart';

/// TabBar's measured overflow: partially clipped tabs belong in More too.
class WorkspaceTabStrip extends StatefulWidget {
  const WorkspaceTabStrip({
    super.key,
    this.paneId,
    this.canMove = true,
    required this.ids,
    required this.selected,
    required this.label,
    required this.select,
    required this.close,
    required this.moves,
  });
  final List<RaftMenuEntry> Function(BuildContext, String) moves;
  final String? paneId;
  final bool canMove;
  final List<String> ids;
  final String? selected;
  final String Function(String) label;
  final ValueChanged<String> select, close;
  @override
  State<WorkspaceTabStrip> createState() => _WorkspaceTabStripState();
}

class _WorkspaceTabStripState extends State<WorkspaceTabStrip> {
  final _scroll = ScrollController();
  final _viewport = GlobalKey();
  final _moreKey = GlobalKey();
  final _tabs = <String, GlobalKey>{};
  List<String> _hidden = [];
  bool _pending = false;
  bool _reveal = true;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_measureLater);
  }

  @override
  void didUpdateWidget(WorkspaceTabStrip old) {
    super.didUpdateWidget(old);
    _reveal = _reveal || old.selected != widget.selected;
    _tabs.removeWhere((id, _) => !widget.ids.contains(id));
    // A closed tab leaves the More list at once (an open menu included).
    _hidden = [
      for (final id in _hidden)
        if (widget.ids.contains(id)) id,
    ];
    _measureLater();
  }

  void _measureLater() {
    if (_pending) return;
    _pending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pending = false;
      if (!mounted || !_scroll.hasClients) return;
      final viewport =
          _viewport.currentContext?.findRenderObject() as RenderBox?;
      if (viewport == null || !viewport.hasSize) return;
      final front = _tabs[widget.selected]?.currentContext?.findRenderObject();
      if (_reveal && front != null) {
        _reveal = false;
        _scroll.position.ensureVisible(front, alignment: 0.5);
      }
      final left = viewport.localToGlobal(Offset.zero).dx;
      final right = left + viewport.size.width;
      // Web fit-tabs: the More button's own width counts as room. When every
      // tab fits in the strip plus that width, the button goes away (and the
      // strip gets the width back), so widening or closing never leaves it.
      final more = _moreKey.currentContext?.findRenderObject() as RenderBox?;
      final moreWidth = more != null && more.hasSize ? more.size.width : 0.0;
      final content =
          _scroll.position.maxScrollExtent + _scroll.position.viewportDimension;
      final hidden = <String>[];
      if (content <= viewport.size.width + moreWidth + 0.5) {
        if (_hidden.isNotEmpty) setState(() => _hidden = const []);
        return;
      }
      for (final id in widget.ids) {
        final box = _tabs[id]?.currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.hasSize) continue;
        final x = box.localToGlobal(Offset.zero).dx;
        if (x < left - 0.5 || x + box.size.width > right + 0.5) hidden.add(id);
      }
      if (hidden.join('\n') != _hidden.join('\n')) {
        setState(() => _hidden = hidden);
      }
    });
  }

  @override
  void dispose() {
    _scroll.removeListener(_measureLater);
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _measureLater();
    final more = raftText(context, 'More workspace tabs');
    return Row(
      children: [
        Expanded(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (_) {
              _measureLater();
              return false;
            },
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                key: _viewport,
                controller: _scroll,
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final id in widget.ids)
                      IntrinsicWidth(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: constraints.maxWidth,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            key: _tabs.putIfAbsent(id, GlobalKey.new),
                            children: [
                              Flexible(
                                child: WorkspaceDragRegion(
                                  tab: id,
                                  pane: widget.paneId,
                                  viewport: () {
                                    final box =
                                        _viewport.currentContext
                                                ?.findRenderObject()
                                            as RenderBox?;
                                    return box != null && box.hasSize
                                        ? box.localToGlobal(Offset.zero) &
                                              box.size
                                        : null;
                                  },
                                  child: RaftDropdownMenu(
                                    label: raftText(
                                      context,
                                      'Move to another pane',
                                    ),
                                    kind: RaftMenuKind.dropdownMenu,
                                    entries: [
                                      RaftMenuEntry(
                                        label: raftText(
                                          context,
                                          'Move to another pane',
                                        ),
                                        submenu: widget.canMove
                                            ? widget.moves(context, id)
                                            : const [],
                                      ),
                                    ],
                                    triggerBuilder: (context, focus, press) =>
                                        CallbackShortcuts(
                                          bindings: {
                                            const SingleActivator(
                                              LogicalKeyboardKey.f10,
                                              shift: true,
                                            ): () =>
                                                press?.call(),
                                          },
                                          child: GestureDetector(
                                            onSecondaryTap: () => press?.call(),
                                            child: RaftTabButton(
                                              focusNode: focus,
                                              fitLabel: true,
                                              label: widget.label(id),
                                              selected: widget.selected == id,
                                              onPressed: () {
                                                if (!WorkspaceDragRegion.consumed(
                                                  context,
                                                )) {
                                                  widget.select(id);
                                                }
                                              },
                                            ),
                                          ),
                                        ),
                                  ),
                                ),
                              ),
                              RaftButton(
                                variant: RaftControlVariant.ghost,
                                size: RaftButtonRecipeSize.iconMd,
                                key: ValueKey('shell-close-$id'),
                                tooltip: raftText(context, 'Close'),
                                glyph: RaftGlyph.x,
                                onPressed: () => widget.close(id),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (_hidden.isNotEmpty)
          KeyedSubtree(
            key: _moreKey,
            child: RaftDropdownMenu(
              key: const ValueKey('shell-more-tabs'),
              label: more,
              surfaceKey: const ValueKey('shell-more-tabs-menu'),
              // raft-ui tab-bar: the More menu opens aligned to its end.
              align: RaftDropdownAlign.end,
              kind: RaftMenuKind.dropdownMenu,
              entries: [
                for (final id in _hidden)
                  RaftMenuEntry(
                    label: widget.label(id),
                    onPressed: () {
                      _reveal = true;
                      widget.select(id);
                    },
                  ),
              ],
              triggerBuilder: (context, focus, press) => RaftButton(
                variant: RaftControlVariant.ghost,
                size: RaftButtonRecipeSize.iconMd,
                focusNode: focus,
                tooltip: more,
                glyph: RaftGlyph.chevronDown,
                onPressed: press,
              ),
            ),
          ),
      ],
    );
  }
}
