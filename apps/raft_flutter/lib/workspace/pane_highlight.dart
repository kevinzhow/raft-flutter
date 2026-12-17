import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

/// The located mark animates independently of the pane's retained content.
class PaneHighlight extends StatefulWidget {
  const PaneHighlight({
    super.key,
    required this.id,
    required this.sequence,
    required this.child,
  });
  final String id;
  final int sequence;
  final Widget child;
  @override
  State<PaneHighlight> createState() => _PaneHighlightState();
}

class _PaneHighlightState extends State<PaneHighlight>
    with SingleTickerProviderStateMixin {
  late final _animation = AnimationController(
    vsync: this,
    duration: raftLocatedDuration,
  );
  @override
  void didUpdateWidget(PaneHighlight oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sequence != widget.sequence && widget.sequence > 0) {
      _animation.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = RaftTokens.of(context).ui['info-soft'];
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _animation,
      child: widget.child,
      builder: (context, child) {
        final active = _animation.isAnimating;
        final alpha = active
            ? (reduced
                  ? 1.0
                  : 1 -
                        const Interval(
                          .6,
                          1,
                          curve: Curves.easeOut,
                        ).transform(_animation.value))
            : 0.0;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            child!,
            if (active)
              Positioned.fill(
                child: IgnorePointer(
                  child: ColoredBox(
                    key: ValueKey('shell-located-${widget.id}'),
                    color: base.withValues(alpha: base.a * alpha),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
