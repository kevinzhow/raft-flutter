// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toastAction`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftToastActionRecipe].
class RaftToastActionRecipeStyle {
  const RaftToastActionRecipeStyle({
    required this.root,
    required this.content,
    required this.loadingIndicator,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `loadingIndicator`.
  final RaftSlotStyle loadingIndicator;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'content': content,
    'loadingIndicator': loadingIndicator,
  };
}

/// raft-ui recipe `toastAction` (`dist/components/toast/toast.mjs`, index.mjs:20412).
///
/// Used by: ToastAction.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftToastActionRecipe {
  static const String recipeName = 'toastAction';
  static const List<String> slotNames = ['root', 'content', 'loadingIndicator'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftToastActionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftToastActionRecipeStyle(
      root: s[0],
      content: s[1],
      loadingIndicator: s[2],
    );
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
      2511,
      2310,
      1908,
      2579,
      1926,
      1931,
      2801,
      2563,
      952,
      945,
      2335,
      1498,
      2669,
      1491,
      2686,
      1378,
      2757,
      2271,
      729,
      717,
      723,
      758,
      735,
      698,
      2318,
      2323,
      2325,
      1466,
      1468,
      1400,
      1397,
      782,
      794,
      1053,
      1055,
      471,
      473,
      66,
      457,
    ],
    [2511, 2819, 1908, 1926, 1931, 1516, 1054],
    [2418, 697, 1910, 2819, 1442, 1926, 1931],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
