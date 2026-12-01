import 'package:flutter/animation.dart';

import 'tokens/tokens.dart';

abstract final class RaftPrimitives {
  static const Duration switchDuration = Duration(milliseconds: 180);
  static final Curve switchCurve = RaftScale.ease['out']!;
  static const Duration controlDuration = Duration(milliseconds: 100);

  static const Curve controlCurve = RaftScale.defaultTransitionCurve;

  static const Duration smoothScrollDuration = Duration(milliseconds: 300);
  static const Curve smoothScrollCurve = RaftScale.defaultTransitionCurve;

  static String get elegantBodyFont => RaftTokenSet.light.metrics.sansFont;

  static String get elegantHeadingFont =>
      RaftTokenSet.light.metrics.headingFont;

  static String get monoFont => RaftTokenSet.light.metrics.monoFont;
  static const spacing = <double>[
    0,
    2,
    4,
    6,
    8,
    10,
    12,
    14,
    16,
    20,
    24,
    28,
    32,
    36,
    40,
    44,
    48,
    56,
    62,
    64,
  ];
  static const radii = <double>[0, 2, 4, 6, 8];
}
