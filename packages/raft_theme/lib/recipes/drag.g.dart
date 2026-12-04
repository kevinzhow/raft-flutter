// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drag`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftDragRecipe].
class RaftDragRecipeStyle {
  const RaftDragRecipeStyle({
    required this.lift,
    required this.placeholder,
    required this.hint,
  });

  /// Slot `lift`.
  final RaftSlotStyle lift;

  /// Slot `placeholder`.
  final RaftSlotStyle placeholder;

  /// Slot `hint`.
  final RaftSlotStyle hint;

  Map<String, RaftSlotStyle> get slots => {
    'lift': lift,
    'placeholder': placeholder,
    'hint': hint,
  };
}

/// raft-ui recipe `drag` (`dist/components/drag/drag.recipe.mjs`, index.mjs:18638).
///
/// Used by: DragLift, DragRefusalHint, DropPlaceholder, TaskDropPlaceholder.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDragRecipe {
  static const String recipeName = 'drag';
  static const List<String> slotNames = ['lift', 'placeholder', 'hint'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('opaque', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDragRecipeStyle resolve({
    bool? opaque,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([opaque?.toString()], states, tokens);
    return RaftDragRecipeStyle(lift: s[0], placeholder: s[1], hint: s[2]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2418, 2620, 2540, 927, 2576, 2522, 2526],
    [2418, 986, 2540, 953, 957, 967, 908],
    [
      2418,
      1441,
      2722,
      1951,
      2815,
      2025,
      2538,
      2477,
      2490,
      1498,
      2670,
      926,
      2686,
      2576,
      2522,
      2526,
    ],
    [2418, 986, 2540, 953, 957, 967, 922, 893],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
    [0, 3, 2],
    [0, 1, 2],
  ];
}
