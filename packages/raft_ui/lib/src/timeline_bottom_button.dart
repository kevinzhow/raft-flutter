import 'package:flutter/widgets.dart';

import 'package:flutter/material.dart' show Colors;

import 'design_primitives.dart' show RaftInteractive, RaftSpinner;
import 'dialog_card.dart';
import 'icons.dart';
import 'raft/button.dart' show RaftButton;
import 'recipes/button_variants.g.dart';
import 'theme.dart';

class RaftTimelineBottomButton extends StatelessWidget {
  const RaftTimelineBottomButton({
    super.key,
    required this.label,
    this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Positioned(
    bottom: 12,
    left: 0,
    right: 0,
    child: Center(
      child: RaftTimelineBottomButtonBody(label: label, onPressed: onPressed),
    ),
  );
}

class RaftTimelineBottomButtonBody extends StatelessWidget {
  const RaftTimelineBottomButtonBody({
    super.key,
    required this.label,
    this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return RaftButton(
      label: label,
      glyph: RaftGlyph.arrowDown,
      tone: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.sm,
      iconInlineStart: false,
      onPressed: onPressed,
    );
  }
}

class RaftThreadUnreadJumpPill extends StatelessWidget {
  const RaftThreadUnreadJumpPill({
    super.key,
    required this.up,
    required this.label,
    required this.dismissLabel,
    required this.onJump,
    required this.onDismiss,
    this.busy = false,
  });

  final bool up, busy;
  final String label, dismissLabel;
  final VoidCallback onJump, onDismiss;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final muted = t.colors['foreground-muted']!;
    Widget segment({
      required Widget child,
      required EdgeInsets padding,
      required VoidCallback onPressed,
      required String semanticLabel,
      Key? key,
      bool waiting = false,
    }) => RaftInteractive(
      key: key,
      onPressed: onPressed,
      busy: waiting,
      liveRegion: waiting,
      semanticLabel: semanticLabel,
      builder: (context, state) => ColoredBox(
        color: state.hovered || state.pressed
            ? t.colors['fill-muted']!
            : Colors.transparent,
        child: Padding(
          padding: padding,
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    );
    return RaftRecipeButton(
      key: ValueKey('thread-unread-jump-pill-${up ? 'top' : 'bottom'}'),
      variant: RaftButtonRecipeVariant.outline,
      size: RaftButtonRecipeSize.sm,
      padding: EdgeInsets.zero,
      fontWeight: FontWeight.w700,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          segment(
            key: const ValueKey('thread-unread-jump'),
            padding: const EdgeInsets.only(left: 12, right: 6),
            onPressed: onJump,
            waiting: busy,
            semanticLabel: label,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (busy)
                  const RaftSpinner(size: 16)
                else
                  RaftIcon(
                    up ? RaftGlyph.arrowUp : RaftGlyph.arrowDown,
                    size: 16,
                  ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          segment(
            key: const ValueKey('thread-unread-dismiss'),
            padding: const EdgeInsets.only(left: 4, right: 10),
            onPressed: onDismiss,
            semanticLabel: dismissLabel,
            child: RaftIcon(RaftGlyph.x, size: 16, color: muted),
          ),
        ],
      ),
    );
  }
}

class RaftTimelineBottomControls extends StatelessWidget {
  const RaftTimelineBottomControls({super.key, this.button, this.pill});
  final Widget? button, pill;

  @override
  Widget build(BuildContext context) => Positioned(
    bottom: 12,
    left: 0,
    right: 0,
    child: Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ?button,
          if (button != null && pill != null) const SizedBox(width: 8),
          if (pill != null) Flexible(child: pill!),
        ],
      ),
    ),
  );
}

class RaftTimelineTopPill extends StatelessWidget {
  const RaftTimelineTopPill({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Positioned(top: 12, left: 0, right: 0, child: Center(child: child));
}
