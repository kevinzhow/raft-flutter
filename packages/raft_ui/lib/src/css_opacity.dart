import 'package:flutter/widgets.dart';

enum RaftOpacityCompositing { layer, alphaFilter }

class RaftCssOpacity extends StatelessWidget {
  const RaftCssOpacity({super.key, required this.opacity, required this.child})
    : assert(opacity >= 0 && opacity <= 1);

  final double opacity;
  final Widget child;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: opacity == 0 ? 0 : 1,
    child: ColorFiltered(
      colorFilter: ColorFilter.matrix(<double>[
        1,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        0,
        1,
        0,
        0,
        0,
        0,
        0,
        opacity,
        0,
      ]),
      child: child,
    ),
  );
}
