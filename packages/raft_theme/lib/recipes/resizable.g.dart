// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `resizable`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftResizableRecipe].
class RaftResizableRecipeStyle {
  const RaftResizableRecipeStyle({
    required this.group,
    required this.panel,
    required this.handle,
  });

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `panel`.
  final RaftSlotStyle panel;

  /// Slot `handle`.
  final RaftSlotStyle handle;

  Map<String, RaftSlotStyle> get slots => {
    'group': group,
    'panel': panel,
    'handle': handle,
  };
}

/// raft-ui recipe `resizable` (`dist/components/resizable/resizable.recipe.mjs`, index.mjs:21597).
///
/// Used by: ResizableGroup, ResizableHandle, ResizablePanel.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftResizableRecipe {
  static const String recipeName = 'resizable';
  static const List<String> slotNames = ['group', 'panel', 'handle'];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftResizableRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftResizableRecipeStyle(group: s[0], panel: s[1], handle: s[2]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1442, 2620, 2166, 2188, 1068],
    [2166, 2188],
    [
      2515,
      2811,
      1005,
      2733,
      2563,
      2511,
      172,
      1442,
      2774,
      2579,
      1926,
      1931,
      2391,
      2416,
      862,
      823,
      841,
      1474,
      1453,
      1456,
      1454,
      1056,
      1066,
      1065,
      1067,
      1061,
      2403,
      2405,
      2404,
      945,
      873,
      820,
      848,
      882,
      878,
      870,
      831,
      1838,
      1088,
      1462,
      1459,
      1455,
      1057,
      1059,
      1058,
      1060,
      1064,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
