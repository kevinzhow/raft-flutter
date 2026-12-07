// What every drag in the app draws over the hand (raft-ui drag-and-drop:
// DragLift and DragRefusalHint), shared by the channel side area's section
// drag and the rail's place drag.
import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

const _hintMaxWidth = 320.0;

/// `DragLift`'s surface: opaque popover, `shadow-float` and the `line-seam`
/// ring, rounded as a control.
BoxDecoration dragLiftDecoration(RaftTokens t) => BoxDecoration(
  color: t.colors['layer-popover'],
  borderRadius: BorderRadius.circular(
    t.size('radius.control', fallback: RaftRadius.control),
  ),
  border: Border.all(color: t.colors['line-seam']!),
  boxShadow: [
    for (final layer in t.shadowLayers('shadow.float').reversed)
      if (!layer.inset) layer.toBoxShadow(),
  ],
);

/// `DragRefusalHint`: a HUD chip with the reason a drop is refused.
class DragRefusalHint extends StatelessWidget {
  const DragRefusalHint({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: _hintMaxWidth),
      padding: const EdgeInsets.symmetric(
        horizontal: RaftSpace.x2,
        vertical: RaftSpace.x1,
      ),
      decoration: BoxDecoration(
        color: t.colors['layer-hud'],
        borderRadius: BorderRadius.circular(
          t.size('radius.chip', fallback: RaftRadius.chip),
        ),
        border: Border.all(color: t.colors['line-seam']!),
        boxShadow: [
          for (final layer in t.shadowLayers('shadow.float').reversed)
            if (!layer.inset) layer.toBoxShadow(),
        ],
      ),
      child: RaftCssText(
        text,
        style: t.scale(
          t.typeSlot('caption'),
          color: t.colors['foreground-on-hud'],
        ),
      ),
    );
  }
}

/// Where [DragRefusalHint] stands: right of and below the pointer; left of
/// it near the right edge, above it near the bottom; 8px inside the area
/// (Web `placeRefusalHint`).
class DragRefusalHintLayout extends SingleChildLayoutDelegate {
  const DragRefusalHintLayout(this.pointer);
  final Offset pointer;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final maxX = size.width - 8 - childSize.width;
    final maxY = size.height - 8 - childSize.height;
    final right = pointer.dx + 14, below = pointer.dy + 16;
    final x = right <= maxX ? right : pointer.dx - 14 - childSize.width;
    final y = below <= maxY ? below : pointer.dy - 16 - childSize.height;
    return Offset(
      x.clamp(8.0, maxX < 8 ? 8.0 : maxX),
      y.clamp(8.0, maxY < 8 ? 8.0 : maxY),
    );
  }

  @override
  bool shouldRelayout(DragRefusalHintLayout old) => old.pointer != pointer;
}
