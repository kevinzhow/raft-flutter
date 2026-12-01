import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'design_primitives.dart';
import 'idle_work.dart';
import 'inline_thread_surface.dart' show RaftInlineThreadRecipe;
import 'message_content_tokens.dart';
import 'message_row_recipe.dart';
import 'recipes/button_variants.g.dart';
import 'recipes/token_binding.dart';
import 'theme.dart';
import 'tooltip.dart';

abstract final class RaftFontWarmUp {
  static bool enabled = !kDebugMode;

  static Duration quietPeriod = const Duration(milliseconds: 250);

  static final _done = <_FontKey>{};
  static final _queue = Queue<TextStyle>();
  static final _themes = <(bool, Locale?)>{};
  static final _positions = <WeakReference<ScrollPosition>>[];
  static final _watched = Expando<bool>('raftFontWarmUp');
  static final _idle = RaftIdleTimer(yieldToAnimation: false);
  static bool _inputHooked = false;
  static final _sinceInput = Stopwatch();

  static bool get isIdle => _sinceInput.elapsed >= quietPeriod && !_scrolling;

  @visibleForTesting
  static int get pending => _queue.length;

  @visibleForTesting
  static void reset() {
    _idle.cancel();
    _queue.clear();
    _done.clear();
    _themes.clear();
    _positions.clear();
  }

  static void schedule(BuildContext context) {
    if (!enabled) return;
    final position = Scrollable.maybeOf(context)?.position;
    if (position != null && _watched[position] == null) {
      _watched[position] = true;
      _positions
        ..removeWhere((p) => p.target == null)
        ..add(WeakReference(position));
    }
    final theme = Theme.of(context);
    final tokens = theme.extension<RaftTokens>();
    if (!_themes.add((
      tokens?.dark ?? theme.brightness == Brightness.dark,
      tokens?.textLocale,
    ))) {
      return;
    }
    final keys = <_FontKey>{};
    for (final style in raftFontWarmUpStyles(theme)) {
      final key = _FontKey(style);
      if (!_done.contains(key) && keys.add(key)) _queue.add(style);
    }
    _hookInput();
    _arm();
  }

  static void _hookInput() {
    if (_inputHooked) return;
    _inputHooked = true;
    _sinceInput.start();
    void input() => _sinceInput
      ..reset()
      ..start();
    GestureBinding.instance.pointerRouter.addGlobalRoute((_) => input());
    HardwareKeyboard.instance.addHandler((_) {
      input();
      return false;
    });
  }

  static bool get _scrolling => _positions.any((p) {
    final position = p.target;
    return position != null && position.isScrollingNotifier.value;
  });

  static void _arm([Duration delay = RaftIdleWork.minDelay]) {
    if (_queue.isEmpty || _idle.isActive) return;
    _idle.start(delay, _run);
  }

  static const _turnBudget = Duration(microseconds: 1500);

  static void _run() {
    final wait = quietPeriod - _sinceInput.elapsed;
    if (wait > Duration.zero || _scrolling) {
      _arm(wait > const Duration(milliseconds: 50) ? wait : quietPeriod);
      return;
    }
    final turn = Stopwatch()..start();
    do {
      final style = _queue.removeFirst();
      if (_done.add(_FontKey(style))) _layOut(style);
    } while (_queue.isNotEmpty && turn.elapsed < _turnBudget);
    _arm(); // Then yield to the event loop with a positive delay.
  }

  static void _layOut(TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: 'Ag 中文 日本語 👍', style: style),
      textDirection: TextDirection.ltr,
      locale: style.locale,
    )..layout();
    painter.dispose();
  }
}

class RaftFontWarmUpScope extends StatelessWidget {
  const RaftFontWarmUpScope({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    RaftFontWarmUp.schedule(context);
    return child;
  }
}

List<TextStyle> raftFontWarmUpStyles(ThemeData theme) {
  final t =
      theme.extension<RaftTokens>() ??
      RaftTokens.theme(dark: theme.brightness == Brightness.dark);
  final ambient = theme.textTheme.bodyMedium ?? const TextStyle();
  final recipeTokens = RaftRecipeTokens(t);
  const bold = TextStyle(fontWeight: FontWeight.w700);
  const italic = TextStyle(fontStyle: FontStyle.italic);
  final row = RaftMessageRowRecipe(t, viewportWidth: 1280);
  final declared = <TextStyle>[
    for (final variant in RaftButtonRecipeVariant.values)
      for (final size in RaftButtonRecipeSize.values)
        if (variant != RaftButtonRecipeVariant.onFrame &&
            size != RaftButtonRecipeSize.xl)
          RaftButtonRecipe.resolve(
            variant: variant,
            size: size,
            tokens: recipeTokens,
          ).root.textStyle(recipeTokens),
    RaftTooltipRecipe(t).text,
    RaftInlineThreadRecipe(t).summary,
    RaftInlineThreadRecipe(t).sender,
    RaftInlineThreadRecipe(t).preview,
    RaftInlineThreadRecipe(t).clock,
    RaftTypography.mono(
      t,
      size: 11,
      line: 14,
    ).copyWith(fontWeight: FontWeight.w600),
    for (final size in const [14.0, 16.0, 18.0]) ...[
      RaftTypography.heading(t, size: size, line: size + 6),
      RaftTypography.heading(
        t,
        size: size,
        line: size + 6,
        weight: FontWeight.w400,
      ),
    ],
    row.body,
    row.author,
    row.time,
    row.continuationTime,
    for (final document in [false, true]) ...[
      for (final recipe in [
        MessageContentRecipe(t, document: document, mountedMessage: true),
      ]) ...[
        recipe.body,
        recipe.body.merge(bold),
        recipe.body.merge(italic),
        recipe.body.merge(bold).merge(italic),
        recipe.body.merge(RaftTypography.mono(t)),
        recipe.toggle,
        for (var level = 1; level <= 6; level++) recipe.heading(level),
      ],
    ],
    RaftCodeRecipe(t).textStyle,
    RaftCodeRecipe(t).textStyle.merge(bold),
    RaftCodeRecipe(t).textStyle.merge(italic),
    t.fieldStyle,
    for (final style in [
      theme.textTheme.displayLarge,
      theme.textTheme.displayMedium,
      theme.textTheme.displaySmall,
      theme.textTheme.headlineLarge,
      theme.textTheme.headlineMedium,
      theme.textTheme.headlineSmall,
      theme.textTheme.titleLarge,
      theme.textTheme.titleMedium,
      theme.textTheme.titleSmall,
      theme.textTheme.bodyLarge,
      theme.textTheme.bodyMedium,
      theme.textTheme.bodySmall,
      theme.textTheme.labelLarge,
      theme.textTheme.labelMedium,
      theme.textTheme.labelSmall,
    ])
      ?style,
  ];
  final parents = <TextStyle>[
    ambient,
    for (final parent in [
      theme.textTheme.headlineSmall,
      theme.textTheme.titleLarge,
      theme.textTheme.titleMedium,
      theme.textTheme.bodyLarge,
    ])
      ?parent,
  ];
  return [
    for (final style in declared) ...[
      style,
      for (final parent in parents) parent.merge(style),
    ],
  ];
}

@immutable
class _FontKey {
  _FontKey(TextStyle style)
    : family = style.fontFamily,
      fallback = style.fontFamilyFallback,
      weight = style.fontWeight,
      slant = style.fontStyle,
      variations = style.fontVariations,
      locale = style.locale;
  final String? family;
  final List<String>? fallback;
  final FontWeight? weight;
  final FontStyle? slant;
  final List<FontVariation>? variations;
  final Locale? locale;
  @override
  bool operator ==(Object other) =>
      other is _FontKey &&
      other.family == family &&
      listEquals(other.fallback, fallback) &&
      other.weight == weight &&
      other.slant == slant &&
      other.locale == locale &&
      listEquals(other.variations, variations);
  @override
  int get hashCode => Object.hash(
    family,
    fallback == null ? null : Object.hashAll(fallback!),
    weight,
    slant,
    locale,
    variations == null ? null : Object.hashAll(variations!),
  );
}
