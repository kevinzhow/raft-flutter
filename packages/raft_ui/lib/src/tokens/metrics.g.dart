// GENERATED — do not edit. Regenerate with `tool/gen-tokens`.
// Source: raft-ui-0.5.52/foundation.css, raft-ui-0.5.52/fonts.css, raft-ui-0.5.52/styles.css, tailwindcss-4.3.3/theme.css
// dart format off
// ignore_for_file: constant_identifier_names, lines_longer_than_80_chars

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';

/// Per-theme non-colour axes: field + card-title metrics and font stacks.
@immutable
class RaftThemeMetrics {
  const RaftThemeMetrics({
    required this.fieldFontSize, required this.fieldFontWeight, required this.fieldLineHeight, required this.cardTitleFontSize,
    required this.cardTitleFontWeight, required this.cardTitleLineHeight, required this.headingFontStack, required this.sansFontStack,
    required this.monoFontStack, required this.headingFont, required this.sansFont, required this.monoFont,
  });
  final double fieldFontSize, fieldFontWeight, fieldLineHeight, cardTitleFontSize, cardTitleFontWeight, cardTitleLineHeight;
  final List<String> headingFontStack, sansFontStack, monoFontStack;
  final String headingFont, sansFont, monoFont;
}

/// Tailwind 4 @theme scale converted to logical px at 16px root.
abstract final class RaftScale {
  static const double spacing = 4.0;
  static double space(num step) => spacing * step;
  static const Map<String, double> radius = {
    'xs': 2.0, 'sm': 4.0, 'md': 6.0, 'lg': 8.0, 'xl': 12.0, '2xl': 16.0, '3xl': 24.0, '4xl': 32.0,
  };
  static const Map<String, double> breakpoint = {
    'sm': 640.0, 'md': 768.0, 'lg': 1024.0, 'xl': 1280.0, '2xl': 1536.0,
  };
  static const Map<String, double> container = {
    '3xs': 256.0, '2xs': 288.0, 'xs': 320.0, 'sm': 384.0, 'md': 448.0, 'lg': 512.0, 'xl': 576.0, '2xl': 672.0, '3xl': 768.0, '4xl': 896.0, '5xl': 1024.0,
    '6xl': 1152.0, '7xl': 1280.0,
  };
  static const Map<String, double> blur = {
    'xs': 4.0, 'sm': 8.0, 'md': 12.0, 'lg': 16.0, 'xl': 24.0, '2xl': 40.0, '3xl': 64.0,
  };
  static const Map<String, RaftTextStep> text = {
    'xs': RaftTextStep(12.0, 16.0), 'sm': RaftTextStep(14.0, 20.0), 'base': RaftTextStep(16.0, 24.0), 'lg': RaftTextStep(18.0, 28.0),
    'xl': RaftTextStep(20.0, 28.0), '2xl': RaftTextStep(24.0, 32.0), '3xl': RaftTextStep(30.0, 36.0), '4xl': RaftTextStep(36.0, 40.0),
    '5xl': RaftTextStep(48.0, 48.0), '6xl': RaftTextStep(60.0, 60.0), '7xl': RaftTextStep(72.0, 72.0), '8xl': RaftTextStep(96.0, 96.0),
    '9xl': RaftTextStep(128.0, 128.0),
  };
  static const Map<String, int> fontWeight = {
    'thin': 100, 'extralight': 200, 'light': 300, 'normal': 400, 'medium': 500, 'semibold': 600, 'bold': 700, 'extrabold': 800, 'black': 900,
  };
  static const Map<String, double> leading = {
    'tight': 1.25, 'snug': 1.375, 'normal': 1.5, 'relaxed': 1.625, 'loose': 2.0,
  };
  static const Map<String, double> trackingEm = {
    'tighter': -0.05, 'tight': -0.025, 'normal': 0.0, 'wide': 0.025, 'wider': 0.05, 'widest': 0.1,
  };
  static const Map<String, Cubic> ease = {
    'in': Cubic(0.4, 0.0, 1.0, 1.0), 'out': Cubic(0.0, 0.0, 0.2, 1.0), 'in-out': Cubic(0.4, 0.0, 0.2, 1.0), 'slide': Cubic(0.32, 0.72, 0.0, 1.0),
  };
  static const Duration defaultTransitionDuration = Duration(milliseconds: 150);
  static const Cubic defaultTransitionCurve = Cubic(0.4, 0.0, 0.2, 1.0);
  static const double borderWidth3 = 3.0;
}

@immutable
class RaftTextStep {
  const RaftTextStep(this.fontSize, this.lineHeight);
  final double fontSize; final double? lineHeight;
  double? get height => lineHeight == null ? null : lineHeight! / fontSize;
}
