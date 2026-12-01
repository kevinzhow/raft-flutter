import 'package:flutter/painting.dart';
import 'package:raft_theme/raft_theme.dart' show RaftModeValues;
import 'package:raft_theme/recipes.dart' show RaftThemeRecipeTokens;

import '../theme.dart';
import '../tokens/raft_tokens.g.dart' show RaftLight;

class RaftRecipeTokens extends RaftThemeRecipeTokens {
  RaftRecipeTokens(this.tokens)
    : super(tokens.themeValues ?? const RaftModeValues());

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
      'cardTitleFontWeight' =>
        RaftLight.metrics['card-title-font-weight'] ?? m.cardTitleFontWeight,
      'cardTitleLineHeight' =>
        !tokens.desktop
            ? RaftLight.metrics['card-title-line-height'] ??
                  m.cardTitleLineHeight
            : m.cardTitleLineHeight,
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
}
