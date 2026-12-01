import 'package:flutter/material.dart';

import 'design_primitives.dart';
import 'theme.dart';

extension RaftPageTokens on RaftTokens {
  Color get standaloneSurface => colors['layer-standalone'] ?? canvas;

  TextStyle splashLabel() => RaftTypography.body(
    this,
    size: size('type.splash.size', fallback: 17),
    line: size('type.splash.line', fallback: 22),
    weight: FontWeight.w700,
    color: colors['foreground-splash'],
  );

  TextStyle sectionEyebrow({Color? color}) => TextStyle(
    fontSize: desktop
        ? typeSlot('footnote').fontSize
        : size('type.sectionEyebrow.size', fallback: 13),
    height: desktop
        ? typeSlot('footnote').lineHeight / typeSlot('footnote').fontSize
        : size('type.sectionEyebrow.line', fallback: 18) /
              size('type.sectionEyebrow.size', fallback: 13),
    fontWeight: FontWeight.w700,
    color: color ?? colors['foreground-eyebrow'],
  );

  TextStyle formSectionTitle(TextStyle legacy) =>
      option('formSection.look', or: 'web23') == 'web23'
      ? RaftTypography.body(
          this,
          size: typeSlot('footnote').fontSize,
          line: typeSlot('footnote').lineHeight,
          weight: FontWeight.w700,
          color: colors['foreground-muted'],
        )
      : legacy;

  TextStyle formSectionDescription(TextStyle legacy) =>
      option('formSection.look', or: 'web23') == 'web23'
      ? RaftTypography.body(
          this,
          size: typeSlot('footnote').fontSize,
          line: typeSlot('footnote').lineHeight,
          color: colors['foreground-hint'],
        )
      : legacy;

  bool get formSectionWeb => option('formSection.look', or: 'web23') == 'web23';

  bool get textLinksUnderlined =>
      option('auth.links', or: 'underlined') == 'underlined';
}
