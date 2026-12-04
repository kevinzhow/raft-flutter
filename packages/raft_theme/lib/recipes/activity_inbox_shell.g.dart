// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxShell`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftActivityInboxShellRecipe].
class RaftActivityInboxShellRecipeStyle {
  const RaftActivityInboxShellRecipeStyle({
    required this.panel,
    required this.frame,
    required this.viewport,
    required this.loadingMore,
  });

  /// Slot `panel`.
  final RaftSlotStyle panel;

  /// Slot `frame`.
  final RaftSlotStyle frame;

  /// Slot `viewport`.
  final RaftSlotStyle viewport;

  /// Slot `loadingMore`.
  final RaftSlotStyle loadingMore;

  Map<String, RaftSlotStyle> get slots => {
    'panel': panel,
    'frame': frame,
    'viewport': viewport,
    'loadingMore': loadingMore,
  };
}

/// raft-ui recipe `activityInboxShell` (`dist/components/activity-inbox/activity-inbox-shell.recipe.mjs`, index.mjs:25381).
///
/// Used by: ActivityInboxLoadingMore, ActivityInboxPanel, ActivityInboxViewport.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftActivityInboxShellRecipe {
  static const String recipeName = 'activityInboxShell';
  static const List<String> slotNames = [
    'panel',
    'frame',
    'viewport',
    'loadingMore',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftActivityInboxShellRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftActivityInboxShellRecipeStyle(
      panel: s[0],
      frame: s[1],
      viewport: s[2],
      loadingMore: s[3],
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
    [1442, 1730, 2166, 1443, 1446, 2327, 922, 1498, 2679, 508, 2085],
    [2166, 1443],
    [
      2511,
      1442,
      2166,
      1443,
      1446,
      1505,
      160,
      2322,
      1481,
      922,
      2473,
      2456,
      2358,
    ],
    [2495, 2672, 2670, 2681],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
