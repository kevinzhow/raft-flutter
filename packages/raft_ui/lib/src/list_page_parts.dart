import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'components.dart' show RaftAvatar, RaftAvatarKind;
import 'control_typography.dart';
import 'design_primitives.dart';
import 'page_recipes.dart' show RaftSearchHomeRecipe;
import 'icons.dart';
import 'indicators.dart';
import 'list_items.dart';
import 'localization.dart';
import 'system_inset.dart';
import 'theme.dart';

class RaftSearchHomeHeading extends StatelessWidget {
  const RaftSearchHomeHeading({
    super.key,
    required this.label,
    required this.glyph,
    this.actions = const [],
  });
  final String label;
  final RaftGlyph glyph;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Row(
        children: [
          RaftIcon(glyph, size: 12, color: t.muted),
          const SizedBox(width: 6),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: RaftSectionEyebrow(raftText(context, label)),
            ),
          ),
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const SizedBox(width: 12),
            actions[i],
          ],
        ],
      ),
    );
  }
}

class RaftSearchHomeAction extends StatelessWidget {
  const RaftSearchHomeAction({
    super.key,
    required this.label,
    required this.onPressed,
  });
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Semantics(
      button: true,
      label: raftText(context, label),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: RaftHoverRegion(
          cursor: SystemMouseCursors.click,
          child: Text(
            raftText(context, label),
            style: TextStyle(
              fontSize: 11,
              height: 16.5 / 11,
              fontWeight: FontWeight.w700,
              color: t.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class RaftTaskLoadingList extends StatelessWidget {
  const RaftTaskLoadingList({super.key});

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return ListView(
      primary: false,
      physics: const NeverScrollableScrollPhysics(),
      padding: raftScrollPadding(
        context,
        EdgeInsets.symmetric(
          horizontal:
              MediaQuery.sizeOf(context).width >=
                  RaftLayoutMetrics.desktopBreakpoint
              ? t.size('space.tasksViewportInline', fallback: 20)
              : 16,
          vertical: 16,
        ),
      ),
      children: [
        for (var i = 0; i < 5; i++)
          Padding(
            padding: EdgeInsets.only(bottom: i == 4 ? 0 : 8),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: t.card,
                borderRadius: BorderRadius.circular(
                  t.size('radius.taskLoadingCard', fallback: 10),
                ),
                border: Border.all(
                  color: t.colors['line-loading-card']!,
                  width: 1,
                ),
              ),
              child: const RaftSkeletonRow(lineFractions: [.5, .75]),
            ),
          ),
      ],
    );
  }
}

class RaftSelectionPopoverAvatarSlot extends StatelessWidget {
  const RaftSelectionPopoverAvatarSlot({
    super.key,
    this.name,
    this.agent = false,
  });
  final String? name;
  final bool agent;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 20,
    child: name == null
        ? null
        : Center(
            child: RaftAvatar(
              name: name!,
              size: 20,
              kind: agent ? RaftAvatarKind.agent : RaftAvatarKind.human,
            ),
          ),
  );
}

class RaftSearchHistoryTag extends StatefulWidget {
  const RaftSearchHistoryTag({
    super.key,
    required this.query,
    required this.touch,
    required this.editing,
    required this.onPressed,
    required this.onRemove,
  });
  final String query;

  final bool touch, editing;
  final VoidCallback onPressed, onRemove;

  @override
  State<RaftSearchHistoryTag> createState() => _RaftSearchHistoryTagState();
}

class _RaftSearchHistoryTagState extends State<RaftSearchHistoryTag> {
  bool hovering = false, focused = false;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final recipe = RaftSearchHomeRecipe(t);
    final reveal = widget.editing || hovering || focused;
    final showRemove = !widget.touch || widget.editing;
    return RaftHoverRegion(
      onEnter: (_) => setState(() => hovering = true),
      onExit: (_) => setState(() => hovering = false),
      child: Focus(
        onFocusChange: (value) => setState(() => focused = value),
        child: Container(
          decoration: BoxDecoration(
            color: reveal ? t.colors['fill-muted'] : recipe.tagBackground,
            border: Border.all(color: reveal ? t.strong : recipe.tagBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: RaftControl(
                  semanticLabel: 'Search history: ${widget.query}',
                  shadow: false,
                  variant: RaftControlVariant.ghost,
                  visualHeight: RaftSearchHomeRecipe.tagHeight,
                  flexibleHeight: true,
                  padding: RaftSearchHomeRecipe.tagInset,
                  minimumTargetSize: RaftSearchHomeRecipe.tagHeight,
                  onPressed: widget.onPressed,
                  child: ExcludeSemantics(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RaftIcon(RaftGlyph.clock3, size: 12, color: t.muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            widget.query,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: RaftControlTypography.of(
                              context,
                              recipe.historyLabel,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (showRemove)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: IgnorePointer(
                    ignoring: !reveal,
                    child: Opacity(
                      opacity: reveal ? 1 : 0,
                      child: RaftIconButton(
                        glyph: RaftGlyph.x,
                        glyphSize: 12,
                        visualSize: 20,
                        tooltip: raftFormat(
                          context,
                          'Remove "{query}" from Search History',
                          {'query': widget.query},
                        ),
                        onPressed: widget.onRemove,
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

class RaftSearchFooter extends StatelessWidget {
  const RaftSearchFooter({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: children,
    ),
  );
}

class RaftSearchNote extends StatelessWidget {
  const RaftSearchNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Text(
      text,
      textAlign: TextAlign.center,
      style: RaftTypography.body(
        t,
        size: 12,
        line: 16,
        color: t.colors['foreground-hint'] ?? t.muted,
      ),
    );
  }
}

class RaftSearchEmptyFrame extends StatelessWidget {
  const RaftSearchEmptyFrame({super.key, required this.child, this.footer});
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 64),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 16,
      children: [
        child,
        if (footer != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: footer,
          ),
      ],
    ),
  );
}
