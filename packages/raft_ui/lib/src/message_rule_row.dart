import 'dart:math' as math;

import 'package:flutter/widgets.dart';

class RaftMessageRuleRow extends StatelessWidget {
  const RaftMessageRuleRow({
    super.key,
    required this.naturalWidth,
    required this.child,
    required this.ruleColor,
    this.gap = 8,
    this.minRule = 12,
    this.beforeKey,
    this.afterKey,
  });

  final double naturalWidth;
  final Widget child;
  final Color ruleColor;
  final double gap, minRule;
  final Key? beforeKey, afterKey;

  @override
  Widget build(BuildContext context) {
    Widget rule(Key? key) => Expanded(
      child: SizedBox(
        key: key,
        height: 1,
        child: ColoredBox(color: ruleColor),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = math.max(0.0, constraints.maxWidth - 2 * (gap + minRule));
        return Row(
          children: [
            rule(beforeKey),
            SizedBox(width: gap),
            SizedBox(width: math.min(naturalWidth, room), child: child),
            SizedBox(width: gap),
            rule(afterKey),
          ],
        );
      },
    );
  }
}

double raftMessageTextWidth(
  BuildContext context,
  String text,
  TextStyle style,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}
