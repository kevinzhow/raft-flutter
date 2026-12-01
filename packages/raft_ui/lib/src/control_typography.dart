import 'package:flutter/material.dart';

import 'tokens/typography.g.dart';

abstract final class RaftControlTypography {
  static double get androidChineseLineHeight =>
      debugAndroidChineseLineHeight ??
      RaftControlTypographyTokens.androidChineseLineHeight;

  static double get windowsChineseLineHeight =>
      RaftControlTypographyTokens.windowsChineseLineHeight;

  @visibleForTesting
  static double? debugAndroidChineseLineHeight;

  @visibleForTesting
  static bool debugDisabled = false;

  static bool appliesTo({
    required TargetPlatform platform,
    required Locale locale,
  }) =>
      !debugDisabled &&
      (platform == TargetPlatform.android ||
          platform == TargetPlatform.windows) &&
      locale.languageCode == 'zh';

  static TextStyle resolve({
    required TextStyle baseStyle,
    required TargetPlatform platform,
    required Locale locale,
  }) {
    if (!appliesTo(platform: platform, locale: locale)) return baseStyle;
    return baseStyle.copyWith(
      height: platform == TargetPlatform.windows
          ? windowsChineseLineHeight
          : androidChineseLineHeight,
      leadingDistribution: TextLeadingDistribution.proportional,
    );
  }

  static TextStyle of(BuildContext context, TextStyle baseStyle) => resolve(
    baseStyle: baseStyle,
    platform: Theme.of(context).platform,
    locale: Localizations.maybeLocaleOf(context) ?? const Locale('en'),
  );

  static bool appliesIn(BuildContext context) => appliesTo(
    platform: Theme.of(context).platform,
    locale: Localizations.maybeLocaleOf(context) ?? const Locale('en'),
  );

  static bool isControlStyle(TextStyle style) =>
      style.leadingDistribution == TextLeadingDistribution.proportional &&
      (style.height == androidChineseLineHeight ||
          style.height == windowsChineseLineHeight);
}
