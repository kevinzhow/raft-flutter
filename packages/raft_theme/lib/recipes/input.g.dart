// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `input`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftInputRecipe].
class RaftInputRecipeStyle {
  const RaftInputRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `input` (`dist/components/input/input.recipe.mjs`, index.mjs:8260).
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

  static RaftInputRecipeStyle resolve({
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
      bindings: _packBindings,
    );
    return RaftInputRecipeStyle(root: s[0]);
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
      bindings: _packBindings,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1703,
      2775,
      2454,
      2463,
      1477,
      2646,
      1476,
      2297,
      2504,
      942,
      953,
      912,
      2648,
      2360,
      2547,
      2727,
      1397,
      1400,
      1464,
      1276,
      1377,
      1374,
      1371,
      1387,
      1383,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
