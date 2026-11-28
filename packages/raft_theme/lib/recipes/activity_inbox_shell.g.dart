// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxShell`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `activityInboxShell` (`dist/components/activity-inbox/activity-inbox-shell.recipe.mjs`, index.mjs:24612).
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

  static RaftActivityInboxShellRecipeStyle resolve({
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
    [1425, 1707, 2145, 1426, 1429, 2302, 911, 1481, 2648, 505, 2059],
    [2145, 1426],
    [
      2484,
      1425,
      2145,
      1426,
      1429,
      1488,
      155,
      2297,
      1464,
      911,
      2448,
      2431,
      2332,
    ],
    [2470, 2640, 2638, 2650],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
