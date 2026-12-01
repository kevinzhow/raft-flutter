import 'package:flutter/widgets.dart';

import 'theme.dart';

class RaftMessageListEndFade extends StatelessWidget {
  const RaftMessageListEndFade({
    super.key,
    this.aboveComposer = false,
    this.solidTail = 0,
  });

  static const double height = 24;

  final bool aboveComposer;

  final double solidTail;

  @override
  Widget build(BuildContext context) {
    final canvas = RaftTokens.of(context).colors['layer-canvas']!;
    final extent = height - (aboveComposer ? 8 : 0) + solidTail;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: extent,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [canvas, canvas.withValues(alpha: 0)],
              stops: [solidTail / extent, 1],
            ),
          ),
        ),
      ),
    );
  }
}
