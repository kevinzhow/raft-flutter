import 'hover_region.dart';

import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'icons.dart';
import 'space.dart';
import 'panel_layout.dart' show RaftCssText;
import 'theme.dart';
import 'raft/ui_tokens.dart';

enum RaftMessageTaskStatus { backlog, todo, inProgress, inReview, done, closed }

@immutable
class RaftMessageTaskChipRecipe extends RaftControlRecipe {
  const RaftMessageTaskChipRecipe(super.tokens, this.status)
    : super(variant: RaftControlVariant.ghost);
  final RaftMessageTaskStatus status;
  bool get squareStatus => true;
  double get chipHeight => 22;
  double get gap => 6;
  double get borderWidth => .5;
  double get hoverBrightness => .96;
  @override
  bool get transformsOnInteraction => false;
  @override
  double get disabledOpacity => .6;
  @override
  double get focusOutlineWidth => 2;
  @override
  double get focusOutlineOffset => 2;
  @override
  Color get focusRing => tokens.colors['line-strong']!;
  @override
  BorderRadius get radius =>
      BorderRadius.circular(tokens.size('radius.chip', fallback: 5));

  @override
  EdgeInsets get padding =>
      // ignore: raft_lints/off_grid_spacing -- TaskChip's `px-[7px]` is an explicit arbitrary value in the raft-ui 0.95.3 source, not a spacing step.
      const EdgeInsets.symmetric(horizontal: 7);
  String get _token => tokenOf(status);

  static String tokenOf(RaftMessageTaskStatus status) => switch (status) {
    RaftMessageTaskStatus.backlog ||
    RaftMessageTaskStatus.todo => 'task-status-todo',
    RaftMessageTaskStatus.inProgress => 'task-status-in-progress',
    RaftMessageTaskStatus.inReview => 'task-status-in-review',
    RaftMessageTaskStatus.done => 'task-status-done',
    RaftMessageTaskStatus.closed => 'task-status-closed',
  };

  @override
  Color get background =>
      backlog ? Colors.transparent : tokens.colors['$_token-soft']!;

  bool get backlog => status == RaftMessageTaskStatus.backlog;

  @override
  Color get foreground => tokens.ui.foreground;

  Color get iconForeground => foreground;
  @override
  Color backgroundFor({bool hovered = false}) => background;
  @override
  Color backgroundForInteraction({
    bool hovered = false,
    bool pressed = false,
  }) => background;
  @override
  Color foregroundFor({bool hovered = false}) => foreground;

  @override
  BorderSide side({bool hovered = false}) => backlog
      ? BorderSide(
          width: RaftSpace.hairline,
          color: tokens.colors['line-hairline']!,
        )
      : BorderSide.none;
  @override
  Gradient? get overlayGradient => null;
  @override
  double get insetHighlightAlpha => 0;
  @override
  List<BoxShadow> shadows({
    bool hovered = false,
    bool pressed = false,
    bool focused = false,
  }) => const [];
  @override
  TextStyle get textStyle => RaftTypography.body(
    tokens,
    size: 12,
    line: 16,
    weight: FontWeight.w600,
    color: foreground,
  ).copyWith(letterSpacing: 0);
}

class _TaskChipButtonRecipe extends RaftMessageTaskChipRecipe {
  const _TaskChipButtonRecipe(super.tokens, super.status);
  @override
  Color get background => Colors.transparent;
  @override
  BorderRadius get radius => BorderRadius.zero;
  @override
  EdgeInsets get padding => EdgeInsets.zero;
  @override
  BorderSide side({bool hovered = false}) => BorderSide.none;
}

class RaftMountedMessageTaskChip extends StatefulWidget {
  const RaftMountedMessageTaskChip({
    super.key,
    required this.number,
    required this.status,
    required this.title,
    required this.openLabel,
    this.tooltipLabel,
    this.claimant,
    this.onOpen,
    this.loading = false,
    this.focusNode,
  });
  final int number;
  final RaftMessageTaskStatus status;
  final String title, openLabel;
  final String? tooltipLabel, claimant;
  final VoidCallback? onOpen;
  final bool loading;
  final FocusNode? focusNode;
  @override
  State<RaftMountedMessageTaskChip> createState() =>
      _RaftMountedMessageTaskChipState();
}

class _RaftMountedMessageTaskChipState
    extends State<RaftMountedMessageTaskChip> {
  bool hovered = false;
  @override
  Widget build(BuildContext context) {
    final tokens = RaftTokens.of(context);
    final recipe = RaftMessageTaskChipRecipe(tokens, widget.status);
    final enabled = widget.onOpen != null && !widget.loading;
    final brightness = enabled && hovered ? recipe.hoverBrightness : 1.0;
    return RaftHoverRegion(
      onEnter: (_) => setState(() => hovered = true),
      onExit: (_) => setState(() => hovered = false),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 1, end: brightness),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 100),
        curve: const Cubic(.25, .1, .25, 1),
        builder: (context, filterBrightness, child) => ColorFiltered(
          colorFilter: ColorFilter.matrix([
            filterBrightness,
            0,
            0,
            0,
            0,
            0,
            filterBrightness,
            0,
            0,
            0,
            0,
            0,
            filterBrightness,
            0,
            0,
            0,
            0,
            0,
            1,
            0,
          ]),
          child: child,
        ),
        child: RaftControl(
          recipe: _TaskChipButtonRecipe(tokens, widget.status),
          onPressed: enabled ? widget.onOpen : null,
          focusNode: widget.focusNode,
          semanticLabel: widget.openLabel,
          tooltip: widget.tooltipLabel,
          visualHeight: recipe.chipHeight,
          minimumTargetSize: recipe.chipHeight,
          child: ExcludeSemantics(
            child: Container(
              constraints: BoxConstraints(minHeight: recipe.chipHeight),
              padding: recipe.padding,
              decoration: BoxDecoration(
                color: recipe.background,
                borderRadius: recipe.radius,
                border: Border.fromBorderSide(recipe.side()),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: recipe.gap,
                children: [
                  RaftMessageTaskStatusIcon(
                    status: widget.status,
                    color: recipe.iconForeground,
                  ),
                  RaftCssText('#${widget.number}'),
                  if (widget.claimant != null && widget.claimant!.isNotEmpty)
                    Flexible(
                      child: RaftCssText(
                        '@${widget.claimant}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RaftMessageTaskStatusIcon extends StatelessWidget {
  const RaftMessageTaskStatusIcon({
    super.key,
    required this.status,
    required this.color,
    this.size = 12,
  });
  final RaftMessageTaskStatus status;
  final Color color;
  final double size;

  static RaftGlyph glyphOf(RaftMessageTaskStatus status) => switch (status) {
    RaftMessageTaskStatus.backlog => RaftGlyph.circle,
    RaftMessageTaskStatus.todo => RaftGlyph.circle,
    RaftMessageTaskStatus.inProgress => RaftGlyph.play,
    RaftMessageTaskStatus.inReview => RaftGlyph.eye,
    RaftMessageTaskStatus.done => RaftGlyph.checkCircle,
    RaftMessageTaskStatus.closed => RaftGlyph.ban,
  };

  static double pixelOf(RaftTokens tokens) => 10;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final pixel = pixelOf(t);
    final isBacklog = status == RaftMessageTaskStatus.backlog;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: pixel,
        child: Center(
          child: Container(
            width: pixel,
            height: pixel,
            decoration: BoxDecoration(
              color: isBacklog
                  ? null
                  : t.colors[RaftMessageTaskChipRecipe.tokenOf(status)],
              border: Border.all(
                color: isBacklog ? t.colors['line-strong']! : t.ui.stickerInk,
                width: 1.5,
              ),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      ),
    );
  }
}
