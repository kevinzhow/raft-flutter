import 'package:flutter/material.dart';

import 'raft/blink_snap.dart';

import 'design_primitives.dart';
import 'icons.dart';
import 'indicators.dart';
import 'sidebar_section.dart';
import 'status_bar.dart';
import 'theme.dart';
import 'viewport_breakpoints.dart';

class RaftMountedSidebarFrame extends StatelessWidget {
  const RaftMountedSidebarFrame({
    super.key,
    required this.header,
    required this.body,
    this.trailingEdge = false,
  });
  final Widget header, body;

  final bool trailingEdge;
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final recipe = RaftSidebarRecipe(
      RaftTokens.of(context),
      viewportWidth: size.width,
      viewportHeight: size.height,
      variant: RaftSidebarVariant.mountedProduct,
    );
    final t = RaftTokens.of(context);
    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        Expanded(child: body),
      ],
    );
    if (!trailingEdge) {
      return RaftStatusBarSource(
        color: recipe.bodyBackground,
        child: ColoredBox(color: recipe.bodyBackground, child: column),
      );
    }
    final border = Border(
      right: BorderSide(color: t.colors['line-muted']!, width: 1),
    );
    return RaftStatusBarSource(
      color: recipe.bodyBackground,
      border: border,
      child: Container(
        decoration: BoxDecoration(color: recipe.bodyBackground, border: border),
        child: column,
      ),
    );
  }
}

class RaftSidebarMachineGroup extends StatelessWidget {
  const RaftSidebarMachineGroup({
    super.key,
    required this.name,
    required this.count,
    required this.expanded,
    required this.onExpandedChanged,
    required this.children,
    this.disclosureKey,
    this.topPadding = 6,
  });

  final double topPadding;
  final String name;
  final int count;
  final bool expanded;
  final ValueChanged<bool> onExpandedChanged;
  final List<Widget> children;
  final Key? disclosureKey;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final style = RaftTypography.mono(
      t,
      size: 10,
      line: 15,
      color: t.colors['foreground-placeholder'],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(top: topPadding, bottom: 2),
          child: Semantics(
            expanded: expanded,
            child: RaftControl(
              key: disclosureKey,
              semanticLabel: '$name, $count',
              visualHeight: 15,
              minimumTargetSize: 15,
              recipe: _MachineGroupRecipe(t),
              onPressed: () => onExpandedChanged(!expanded),
              child: Builder(
                builder: (context) {
                  final foreground = DefaultTextStyle.of(context).style.color;
                  return Row(
                    children: [
                      AnimatedRotation(
                        turns: expanded ? .25 : 0,
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : RaftSidebarSectionMetrics.disclosureDuration,
                        curve: RaftSidebarSectionMetrics.disclosureCurve,
                        child: const RaftIcon(RaftGlyph.chevronRight, size: 9),
                      ),
                      const SizedBox(width: 4),
                      const RaftIcon(RaftGlyph.monitor, size: 9),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          name.toLowerCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style.copyWith(color: foreground),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text('$count', style: style.copyWith(color: foreground)),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
        if (expanded) ...children,
      ],
    );
  }
}

class _MachineGroupRecipe extends RaftControlRecipe {
  const _MachineGroupRecipe(super.tokens);
  @override
  bool get transformsOnInteraction => false;
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  EdgeInsets get padding => const EdgeInsets.symmetric(horizontal: 8);
  @override
  Color get foreground => tokens.colors['foreground-placeholder']!;
  @override
  Color foregroundFor({bool hovered = false}) =>
      hovered ? tokens.muted : foreground;
  @override
  Color get background => Colors.transparent;
  @override
  Color backgroundFor({bool hovered = false}) => Colors.transparent;
  @override
  BorderSide side({bool hovered = false}) => BorderSide.none;
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => const [];
}

const raftSidebarErrorInk = Color(0xFFC10007);

class RaftSidebarSectionDescription extends StatelessWidget {
  const RaftSidebarSectionDescription(this.text, {super.key, this.error});
  final String text;

  final Color? error;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        text,
        style: RaftTypography.mono(
          t,
          size: 12,
          line: error == null ? 16.5 : 16,
          color: error ?? t.colors['foreground-muted'],
        ),
      ),
    );
  }
}

class RaftSidebarRowsSkeleton extends StatefulWidget {
  const RaftSidebarRowsSkeleton({super.key, this.rows = 3, this.icon = false});

  final int rows;
  final bool icon;

  @override
  State<RaftSidebarRowsSkeleton> createState() => _SidebarRowsSkeletonState();
}

class _SidebarRowsSkeletonState extends State<RaftSidebarRowsSkeleton>
    with SingleTickerProviderStateMixin {
  late final pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  late final curve = CurvedAnimation(
    parent: pulse,
    curve: const Cubic(.4, 0, .6, 1),
  );
  late final opacity = Tween<double>(begin: 1, end: .5).animate(curve);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      pulse.stop();
      pulse.value = 0;
    } else if (!pulse.isAnimating) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- Loop driven by an AnimationController whose vsync is this State, so TickerMode (hidden routes, offstage tabs, folded panels) mutes it, it is disposed with the widget, and reduced motion stops it.
      pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    curve.dispose();
    pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final width = raftBreakpointWidth(context);
    final rowHeight = RaftLayoutMetrics.sidebarRowHeight(tokens, width);
    final lead = widget.icon && tokens.desktop ? 16.0 : 19.0;
    final lineHeight =
        tokens
            .typeSlot(
              width < RaftLayoutMetrics.desktopBreakpoint ? 'body' : 'subhead',
            )
            .fontSize *
        .75;
    return ExcludeSemantics(
      child: FadeTransition(
        opacity: opacity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: RaftLayoutMetrics.sidebarRowGap,
          children: [
            for (var index = 0; index < widget.rows; index++)
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: tokens.desktop ? 8 : 12,
                ),
                child: SizedBox(
                  height: rowHeight,
                  child: Row(
                    spacing: 8,
                    children: [
                      RaftBlinkSnap(
                        child: RaftSkeleton(
                          fromRecipe: true,
                          width: lead,
                          height: lead,
                        ),
                      ),
                      Flexible(
                        child: RaftSkeleton(
                          variant: RaftSkeletonVariant.line,
                          fromRecipe: true,
                          width: 128,
                          height: lineHeight,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RaftSidebarTag extends StatelessWidget {
  const RaftSidebarTag(this.label, {super.key});
  final String label;
  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: t.colors['info-soft'],
        border: Border.all(color: t.colors['line-muted']!, width: 1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: RaftTypography.mono(
          t,
          size: 10,
          line: 12,
          color: t.strong,
        ).copyWith(fontWeight: FontWeight.w500),
      ),
    );
  }
}
