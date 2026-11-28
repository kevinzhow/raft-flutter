// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webTopBar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftWebTopBarRecipe].
class RaftWebTopBarRecipeStyle {
  const RaftWebTopBarRecipeStyle({
    required this.root,
    required this.start,
    required this.center,
    required this.end,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `start`.
  final RaftSlotStyle start;

  /// Slot `center`.
  final RaftSlotStyle center;

  /// Slot `end`.
  final RaftSlotStyle end;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'start': start,
    'center': center,
    'end': end,
  };
}

/// raft-ui recipe `webTopBar` (`dist/components/web-top-bar/web-top-bar.recipe.mjs`, index.mjs:30648).
///
/// Used by: WebTopBarCenter, WebTopBarEnd, WebTopBarRoot, WebTopBarStart.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebTopBarRecipe {
  static const String recipeName = 'webTopBar';
  static const List<String> slotNames = ['root', 'start', 'center', 'end'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftWebTopBarRecipeStyle resolve({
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
    return RaftWebTopBarRecipeStyle(
      root: s[0],
      start: s[1],
      center: s[2],
      end: s[3],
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
    [1514, 1518, 1897, 1699, 2549, 943, 955, 914, 2654, 1483],
    [1425, 1897, 1906, 2342, 2424, 612],
    [1425, 2168, 1897, 1902],
    [1425, 1897, 1903, 2422, 2343, 261],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
