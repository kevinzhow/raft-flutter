import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import 'design_primitives.dart';
import 'inline_badge_editor.dart' show RaftTouchTargetExpander;
import 'interaction.dart';
import 'popover_anchor.dart';
import 'popover_surface.dart';
import 'presentation.dart';
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tap_slop.dart';
import 'tokens/tokens.dart' show RaftTypeScale;
import 'tooltip.dart';
import 'working_agents.dart';

class RaftFailedTurnRow {
  const RaftFailedTurnRow({
    required this.agent,
    required this.sentence,
    this.othersHint,
    this.actionLabel,
    this.retryAriaLabel,
    this.detail,
    this.retrying = false,
    this.showViewLogs = false,
    this.keepOpenOnAction = false,
    this.onAction,
    this.onViewLogs,
  });
  final RaftWorkingAgent agent;
  final String sentence;
  final String? othersHint, actionLabel, retryAriaLabel, detail;
  final bool retrying, showViewLogs, keepOpenOnAction;
  final VoidCallback? onAction, onViewLogs;
}

String _hintSeparator(String sentence) =>
    const ['。', '！', '？'].any(sentence.trimRight().endsWith) ? '' : ' ';

/// Working-line presentation. The app supplies authorized names, localized
/// copy and actions; this component owns wrapping, targets and the popup.
class RaftFailedTurnLine extends StatefulWidget {
  const RaftFailedTurnLine({
    super.key,
    required this.rows,
    required this.title,
    required this.multipleLabel,
    required this.viewLogsLabel,
    this.working,
    this.changes,
    this.readRows,
  });
  final List<RaftFailedTurnRow> rows;
  final String title, multipleLabel, viewLogsLabel;
  final Widget? working;
  final Listenable? changes;
  final List<RaftFailedTurnRow> Function()? readRows;
  @override
  State<RaftFailedTurnLine> createState() => _RaftFailedTurnLineState();
}

class _RaftFailedTurnLineState extends State<RaftFailedTurnLine> {
  final popup = MenuController();
  final anchor = GlobalKey();
  RaftPresentedRoute<void>? drawer;
  bool active = true;
  void closeDrawer() {
    final route = drawer;
    drawer = null;
    if (route != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (route.isActive) route.navigator?.removeRoute(route);
      });
    }
  }

  @override
  void didUpdateWidget(RaftFailedTurnLine old) {
    super.didUpdateWidget(old);
    if (widget.rows.length < 2) closeDrawer();
  }

  @override
  void dispose() {
    active = false;
    closeDrawer();
    super.dispose();
  }

  void openDrawer() {
    if (drawer?.isActive == true) return;
    late final RaftPresentedRoute<void> route;
    route = raftPresentedRoute<void>(
      context,
      policy: const RaftPresentationPolicy(
        compact: RaftSurfaceForm.sheet,
        medium: RaftSurfaceForm.sheet,
        wide: RaftSurfaceForm.sheet,
      ),
      label: widget.title,
      content: (c, _) => KeyedSubtree(
        key: const ValueKey('failed-turn-drawer'),
        child: RaftTapSlopHost(
          child: liveList(c, () {
            if (route.isActive) route.navigator?.removeRoute(route);
          }),
        ),
      ),
    );
    drawer = route;
    Navigator.of(context, rootNavigator: true).push(route).whenComplete(() {
      if (drawer == route) drawer = null;
    });
  }

  Widget liveList(BuildContext context, VoidCallback close) =>
      ListenableBuilder(
        listenable: widget.changes ?? const AlwaysStoppedAnimation(0),
        builder: (context, _) {
          if (!active) return const SizedBox.shrink();
          final rows = widget.readRows?.call() ?? widget.rows;
          if (rows.length < 2) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted) close();
            });
            return const SizedBox.shrink();
          }
          return list(context, close, rows);
        },
      );
  Widget link(String label, VoidCallback? action, {String? semantics}) {
    final child = Semantics(
      container: true,
      button: true,
      enabled: action != null,
      label: semantics ?? label,
      onTap: action,
      excludeSemantics: true,
      child: RaftTextLink(
        label: label,
        semanticLabel: semantics,
        onPressed: action,
        variant: RaftTextLinkVariant.strong,
        scale: RaftTypeScale.footnote,
      ),
    );
    if (!RaftInteraction.of(context).touch) return child;
    return RaftTapSlopAnchor(
      includePointerRelease: true,
      minSize: const Size(44, 44),
      child: RaftTouchTargetExpander(
        minSize: const Size(44, 44),
        child: RaftInteractive(
          onPressed: action,
          button: false,
          builder: (context, state) =>
              ExcludeFocus(child: IgnorePointer(child: child)),
        ),
      ),
    );
  }

  Widget row(
    BuildContext context,
    RaftFailedTurnRow row, {
    bool expanded = false,
    VoidCallback? close,
  }) => _FailedTurnRow(
    row: row,
    expanded: expanded,
    close: close,
    link: link,
    viewLogsLabel: widget.viewLogsLabel,
    working: widget.working,
  );

  Widget list(
    BuildContext context,
    VoidCallback close,
    List<RaftFailedTurnRow> rows,
  ) => Semantics(
    namesRoute: true,
    label: widget.title,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(padding: const EdgeInsets.all(16), child: Text(widget.title)),
        Flexible(
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: rows.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: row(context, rows[index], expanded: true, close: close),
            ),
          ),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) {
    if (widget.rows.isEmpty) return const SizedBox.shrink();
    final label = widget.multipleLabel;
    Widget multiple(BuildContext context, VoidCallback open) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        RaftWorkingFaces(
          agents: [for (final r in widget.rows) r.agent],
          still: true,
        ),
        const SizedBox(width: 6),
        Flexible(child: link(label, open)),
      ],
    );
    final touch = RaftInteraction.of(context).touch;
    final segment = widget.rows.length == 1
        ? row(context, widget.rows.first)
        : touch
        ? multiple(context, openDrawer)
        : RaftPopoverAnchor(
            controller: popup,
            above: true,
            scrollChild: false,
            anchorKey: anchor,
            builder: (context, controller, _) => KeyedSubtree(
              key: anchor,
              child: multiple(
                context,
                () =>
                    controller.isOpen ? controller.close() : controller.open(),
              ),
            ),
            popup: RaftPopoverSurface(
              child: SizedBox(
                key: const ValueKey('failed-turn-popover'),
                width: 360,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: math.min(
                      420,
                      MediaQuery.sizeOf(context).height * .6,
                    ),
                  ),
                  child: liveList(context, popup.close),
                ),
              ),
            ),
          );
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        color: RaftTokens.of(context).canvas,
        constraints: const BoxConstraints(minHeight: 24),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
        child: widget.rows.length == 1
            ? segment
            : Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 2,
                children: [
                  segment,
                  if (widget.working != null) const Text('·'),
                  ?widget.working,
                ],
              ),
      ),
    );
  }
}

class _FailedTurnRow extends StatefulWidget {
  const _FailedTurnRow({
    required this.row,
    required this.expanded,
    required this.close,
    required this.link,
    required this.viewLogsLabel,
    required this.working,
  });
  final RaftFailedTurnRow row;
  final bool expanded;
  final VoidCallback? close;
  final Widget Function(String, VoidCallback?, {String? semantics}) link;
  final String viewLogsLabel;
  final Widget? working;
  @override
  State<_FailedTurnRow> createState() => _FailedTurnRowState();
}

class _FailedTurnRowState extends State<_FailedTurnRow> {
  final paragraphKey = GlobalKey();
  bool overSentence = false;
  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final f = row;
    final style = RaftTokens.of(context).scale(
      RaftTypeScale.footnote,
      color: RaftTokens.of(context).colors['foreground'],
    );
    final text = buildParagraph(context, style, f);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RaftWorkingFaces(agents: [row.agent], still: true),
        const SizedBox(width: 6),
        Expanded(child: text),
      ],
    );
  }

  Widget buildParagraph(
    BuildContext context,
    TextStyle style,
    RaftFailedTurnRow f,
  ) {
    final row = widget.row;
    void act(bool logs) {
      if (logs || !row.keepOpenOnAction) widget.close?.call();
      (logs ? row.onViewLogs : row.onAction)?.call();
    }

    final paragraph = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: f.sentence),
          if (f.othersHint case final hint?)
            TextSpan(
              text: '${_hintSeparator(f.sentence)}$hint',
              style: style.copyWith(color: RaftTokens.of(context).muted),
            ),
          if (f.actionLabel != null) ...[
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: widget.link(
                f.actionLabel!,
                row.retrying ? null : () => act(false),
                semantics: f.retryAriaLabel,
              ),
            ),
          ],
          if (f.showViewLogs) ...[
            const TextSpan(text: ' · '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: widget.link(widget.viewLogsLabel, () => act(true)),
            ),
          ],
          if (!widget.expanded && widget.working != null) ...[
            const TextSpan(text: ' · '),
            WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: widget.working!,
            ),
          ],
        ],
      ),
      style: style,
      key: paragraphKey,
    );
    return !RaftInteraction.of(context).touch && row.detail?.isNotEmpty == true
        ? MouseRegion(
            onExit: (_) => setState(() => overSentence = false),
            onHover: (event) {
              final render = paragraphKey.currentContext?.findRenderObject();
              if (render is! RenderParagraph) return;
              final local = render.globalToLocal(event.position);
              final inside = render
                  .getBoxesForSelection(
                    TextSelection(
                      baseOffset: 0,
                      extentOffset: f.sentence.length,
                    ),
                  )
                  .any((box) => box.toRect().contains(local));
              if (inside != overSentence) setState(() => overSentence = inside);
            },
            child: RaftTooltip(
              key: ValueKey(overSentence),
              message: row.detail!,
              enabled: overSentence,
              child: paragraph,
            ),
          )
        : paragraph;
  }
}
