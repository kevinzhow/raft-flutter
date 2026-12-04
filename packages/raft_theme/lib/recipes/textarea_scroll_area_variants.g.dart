// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textareaScrollAreaVariants`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftTextareaScrollAreaRecipe].
class RaftTextareaScrollAreaRecipeStyle {
  const RaftTextareaScrollAreaRecipeStyle({
    required this.wrapper,
    required this.textarea,
  });

  /// Slot `wrapper`.
  final RaftSlotStyle wrapper;

  /// Slot `textarea`.
  final RaftSlotStyle textarea;

  Map<String, RaftSlotStyle> get slots => {
    'wrapper': wrapper,
    'textarea': textarea,
  };
}

/// raft-ui recipe `textareaScrollAreaVariants` (`dist/components/textarea/textarea.mjs`, index.mjs:12385).
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTextareaScrollAreaRecipe {
  static const String recipeName = 'textareaScrollAreaVariants';
  static const List<String> slotNames = ['wrapper', 'textarea'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftTextareaScrollAreaRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftTextareaScrollAreaRecipeStyle(wrapper: s[0], textarea: s[1]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      2797,
      2176,
      1545,
      2531,
      953,
      964,
      923,
      2577,
      2750,
      1411,
      1416,
      1831,
      1818,
      1828,
      1827,
    ],
    [
      949,
      2797,
      1979,
      2374,
      2426,
      2555,
      1494,
      2677,
      1493,
      2322,
      2494,
      2536,
      952,
      945,
      2679,
      2385,
      1393,
      1401,
      1403,
      1399,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
