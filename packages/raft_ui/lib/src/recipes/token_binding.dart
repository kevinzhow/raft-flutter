import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show BuildContext;
import 'package:raft_theme/raft_theme.dart' show RaftModeValues;
import 'package:raft_theme/recipes.dart' show RaftThemeRecipeTokens;

import '../interaction.dart';
import '../theme.dart';
import '../tokens/raft_tokens.g.dart' show RaftDesktopMetrics, RaftLight;
import '../viewport_breakpoints.dart' show raftBreakpointWidth;

/// Binds generated recipes to the generated foundation tokens of one theme.
///
/// Recipe token names are the CSS custom property names in lowerCamelCase
/// (`--layer-panel` → `layerPanel`, `--theme-shadow-sm` → `themeShadowSm`);
/// lookups go through the CSS-keyed maps so both generators stay the single
/// source of their names.
class RaftRecipeTokens extends RaftThemeRecipeTokens {
  RaftRecipeTokens(this.tokens)
    : super(tokens.themeValues ?? const RaftModeValues());

  factory RaftRecipeTokens.panelAction(BuildContext context) =>
      _PanelActionRecipeTokens(
        RaftTokens.of(context),
        wideTouch:
            raftBreakpointWidth(context) >= 768 &&
            RaftInteraction.of(context).touch,
      );

  /// Frozen source component values with the current foundation lookups.
  RaftRecipeTokens.source(this.tokens)
    : super(
        tokens.themeValues ?? const RaftModeValues(),
        bindComponents: false,
      );

  final RaftTokens tokens;

  @override
  Locale? get textLocale => tokens.textLocale;

  static final _cssNames = <String, String>{};

  static String cssName(String camel) => _cssNames.putIfAbsent(
    camel,
    () => camel
        .replaceAllMapped(RegExp(r'[A-Z]'), (m) => '-${m[0]!.toLowerCase()}')
        .replaceAllMapped(RegExp(r'(?<=[a-z])(\d)'), (m) => '-${m[1]}'),
  );

  @override
  Color color(String name) {
    final css = cssName(name);
    final c =
        tokens.colors[css] ??
        tokens.colors[css.startsWith('color-')
            ? css.substring(6)
            : 'color-$css'];
    if (c == null) throw ArgumentError('Unknown colour token "$name" ($css)');
    return c;
  }

  @override
  List<BoxShadow> shadow(String name) {
    final s = tokens.themeShadows;
    final shadow = switch (cssName(name)) {
      'theme-shadow-xs' || 'shadow-raft-xs' => s.xs,
      'theme-shadow-sm' || 'shadow-raft-sm' => s.sm,
      'theme-shadow-md' || 'shadow-raft-md' => s.md,
      'theme-shadow-lg' || 'shadow-raft-lg' => s.lg,
      'theme-shadow-xl' || 'shadow-raft-xl' => s.xl,
      // Pack-level elevations the Raft recipes name directly
      // (`elevationFloat`, `elevationSticker`).
      _ => null,
    };
    return shadow == null ? super.shadow(name) : shadow.paintOrder;
  }

  @override
  double? number(String name) {
    final m = tokens.metrics;
    return switch (name) {
      'fieldFontSize' => m.fieldFontSize,
      'fieldFontWeight' => m.fieldFontWeight,
      'fieldLineHeight' => m.fieldLineHeight,
      'cardTitleFontSize' => m.cardTitleFontSize,
      // raft-ui 0.95.3 foundation.css: `--card-title-*` is 16 / 600 / 24 (14 / 22 on desktop); the theme metric
      // keeps the 0.7.1 500 / 22 that the field scale is pinned to.
      'cardTitleFontWeight' =>
        RaftLight.metrics['card-title-font-weight'] ?? m.cardTitleFontWeight,
      'cardTitleLineHeight' =>
        !tokens.desktop
            ? RaftLight.metrics['card-title-line-height'] ??
                  m.cardTitleLineHeight
            : m.cardTitleLineHeight,
      // The pack records base geometry. Desktop foundation.css makes this
      // alias follow the 18px control icon used for bar actions and their inset.
      'barIconSize' when tokens.desktop =>
        tokens.themeOverrides?.geometry['css.bar-icon-size'] ??
            RaftDesktopMetrics.barIconSize,
      _ => super.number(name) ?? RaftLight.metrics[cssName(name)],
    };
  }

  @override
  String? fontFamily(String name) {
    return switch (name) {
      'headingFont' || 'fontHeading' => tokens.headingFont,
      'sansFont' || 'fontSans' => tokens.bodyFont,
      'monoFont' || 'fontMono' => tokens.monoFont,
      _ => null,
    };
  }

  /// The locale's CJK families and the platform generic, which Web gets from
  /// fontconfig and Flutter has to name. The design family itself is already
  /// the style's `fontFamily`, so only the coverage is appended.
  @override
  List<String>? fontStack(String name) =>
      fontFamily(name) == null ? null : tokens.fontFallback;
}

/// The responsive foundation aliases used by PanelAction and its toggle.
class _PanelActionRecipeTokens extends RaftRecipeTokens {
  _PanelActionRecipeTokens(super.tokens, {required this.wideTouch});

  final bool wideTouch;

  @override
  double? number(String name) {
    final geometry = tokens.themeOverrides?.geometry;
    return switch (name) {
      'barButtonSize' when tokens.desktop =>
        geometry?['css.bar-button-size'] ?? RaftDesktopMetrics.barButtonSize,
      'barButtonSize' when wideTouch =>
        geometry?['css.bar-button-size'] ?? super.number('frameItemHeight'),
      'barButtonRadius' when tokens.desktop =>
        geometry?['css.bar-button-radius'] ??
            RaftDesktopMetrics.barButtonRadius,
      'barIconSize' when wideTouch => geometry?['css.bar-icon-size'] ?? 20,
      _ => super.number(name),
    };
  }
}
