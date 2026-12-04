// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `input`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftInputRecipe].
class RaftInputRecipeStyle {
  const RaftInputRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `input` (`dist/components/input/input.recipe.mjs`, index.mjs:9043).
///
/// Used by: Input.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftInputRecipe {
  static const String recipeName = 'input';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];

  static const List<RaftRecipePackBinding> _packBindings = [
    RaftRecipePackBinding(
      'root',
      'border-top-left-radius',
      RaftRecipeTokenKind.number,
      'radius.control',
    ),
    RaftRecipePackBinding(
      'root',
      'border-top-right-radius',
      RaftRecipeTokenKind.number,
      'radius.control',
    ),
    RaftRecipePackBinding(
      'root',
      'border-bottom-left-radius',
      RaftRecipeTokenKind.number,
      'radius.control',
    ),
    RaftRecipePackBinding(
      'root',
      'border-bottom-right-radius',
      RaftRecipeTokenKind.number,
      'radius.control',
    ),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
    bindings: _packBindings,
  );

  static RaftInputRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftInputRecipeStyle(root: s[0]);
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
      1725,
      2797,
      2479,
      2488,
      1494,
      2677,
      1493,
      2322,
      2531,
      953,
      964,
      923,
      2679,
      2385,
      2577,
      2750,
      1411,
      1416,
      1481,
      1291,
      1393,
      1390,
      1387,
      1403,
      1399,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
