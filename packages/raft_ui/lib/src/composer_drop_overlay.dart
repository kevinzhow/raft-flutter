import 'package:flutter/widgets.dart';

import 'dashed_rounded_border.dart';
import 'localization.dart';
import 'raft/css_box.dart' show raftControlBorderPx;
import 'raft/ui_tokens.dart';
import 'theme.dart';
import 'tokens/tokens.dart' show RaftTypeScale;

class RaftComposerDropOverlay extends StatelessWidget {
  const RaftComposerDropOverlay({
    super.key,
    this.label = 'Drop files to attach',
  });
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = RaftTokens.of(context);
    final ui = t.ui;
    final radius = t.size('radius.container', fallback: 10);
    return IgnorePointer(
      child: ExcludeSemantics(
        child: CustomPaint(
          key: const ValueKey('composer-drop-overlay'),
          foregroundPainter: RaftDashedRoundedPainter(
            color: ui.lineSeam,
            width: raftControlBorderPx(context, 1.5),
            radius: radius,
          ),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Color.alphaBlend(ui['info-soft'], ui.layerCard),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Center(
              child: Text(
                raftText(context, label),
                textAlign: TextAlign.center,
                style: t.scale(
                  RaftTypeScale.callout,
                  weight: FontWeight.w600,
                  color: ui.foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
