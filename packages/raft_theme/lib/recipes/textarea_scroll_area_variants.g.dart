// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textareaScrollAreaVariants`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `textareaScrollAreaVariants` (`dist/components/textarea/textarea.mjs`, index.mjs:11597).
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTextareaScrollAreaRecipe {
  static const String recipeName = 'textareaScrollAreaVariants';
  static const List<String> slotNames = ['wrapper', 'textarea'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftTextareaScrollAreaRecipeStyle resolve({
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
    return RaftTextareaScrollAreaRecipeStyle(wrapper: s[0], textarea: s[1]);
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
      2775,
      2155,
      1527,
      2504,
      942,
      953,
      912,
      2547,
      2727,
      1397,
      1400,
      1807,
      1794,
      1804,
      1803,
    ],
    [
      938,
      2775,
      1955,
      2349,
      2401,
      2528,
      1477,
      2646,
      1476,
      2297,
      2469,
      2509,
      941,
      934,
      2648,
      2360,
      1377,
      1385,
      1387,
      1383,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1],
  ];
}
