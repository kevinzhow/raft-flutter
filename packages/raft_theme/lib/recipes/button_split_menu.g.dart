// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `buttonSplitMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `buttonSplitMenu` (default `default`).
enum RaftButtonSplitMenuRecipeVariant {
  primary('primary'),
  warning('warning'),
  danger('danger'),
  default_('default');

  const RaftButtonSplitMenuRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `buttonSplitMenu` (default `md`).
enum RaftButtonSplitMenuRecipeSize {
  md('md'),
  lg('lg');

  const RaftButtonSplitMenuRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftButtonSplitMenuRecipe].
class RaftButtonSplitMenuRecipeStyle {
  const RaftButtonSplitMenuRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `buttonSplitMenu` (`dist/components/button/button-split.mjs`, index.mjs:10721).
///
/// Used by: ButtonSplitMenu.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftButtonSplitMenuRecipe {
  static const String recipeName = 'buttonSplitMenu';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      ['primary', 'warning', 'danger', 'default'],
      'default',
      false,
    ),
    RaftRecipeAxis('size', ['md', 'lg'], 'md', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftButtonSplitMenuRecipeStyle resolve({
    RaftButtonSplitMenuRecipeVariant? variant,
    RaftButtonSplitMenuRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftButtonSplitMenuRecipeStyle(base: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2188, 2546, 2473, 2521, 1484, 744, 1321, 2780, 715],
    [2188, 2546, 2473, 2521, 1484, 744, 1321, 2782, 2151, 714, 2092],
    [2188, 2546, 2473, 2521, 1484, 744, 1320, 2780, 715],
    [2188, 2546, 2473, 2521, 1484, 744, 1320, 2782, 2151, 714, 2092],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
    [0],
    [1],
    [0],
    [1],
    [2],
    [3],
  ];
}
