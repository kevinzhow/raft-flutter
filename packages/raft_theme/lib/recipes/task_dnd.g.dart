// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskDnd`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftTaskDndRecipe].
class RaftTaskDndRecipeStyle {
  const RaftTaskDndRecipeStyle({
    required this.draggable,
    required this.overlay,
    required this.placeholder,
  });

  /// Slot `draggable`.
  final RaftSlotStyle draggable;

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `placeholder`.
  final RaftSlotStyle placeholder;

  Map<String, RaftSlotStyle> get slots => {
    'draggable': draggable,
    'overlay': overlay,
    'placeholder': placeholder,
  };
}

/// raft-ui recipe `taskDnd` (`dist/components/task-dnd/task-dnd.recipe.mjs`, index.mjs:21875).
///
/// Used by: TaskDragOverlay, TaskDraggable, TaskDropPlaceholder.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTaskDndRecipe {
  static const String recipeName = 'taskDnd';
  static const List<String> slotNames = ['draggable', 'overlay', 'placeholder'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftTaskDndRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftTaskDndRecipeStyle(
      draggable: s[0],
      overlay: s[1],
      placeholder: s[2],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1654,
      2484,
      1895,
      995,
      2700,
      2533,
      602,
      698,
      2297,
      1019,
      1018,
      1010,
      1015,
      2512,
      1464,
    ],
    [1653, 2395, 2588, 2509],
    [1808, 2775, 2549, 1670, 2512, 1022],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
