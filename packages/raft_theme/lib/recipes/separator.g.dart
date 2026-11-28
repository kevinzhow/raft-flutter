// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `separator`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `orientation` axis of `separator`.
enum RaftSeparatorRecipeOrientation {
  horizontal('horizontal'),
  vertical('vertical');

  const RaftSeparatorRecipeOrientation(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftSeparatorRecipe].
class RaftSeparatorRecipeStyle {
  const RaftSeparatorRecipeStyle({
    required this.root,
    required this.labeledRoot,
    required this.labeledLine,
    required this.labeledContent,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `labeledRoot`.
  final RaftSlotStyle labeledRoot;

  /// Slot `labeledLine`.
  final RaftSlotStyle labeledLine;

  /// Slot `labeledContent`.
  final RaftSlotStyle labeledContent;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'labeledRoot': labeledRoot,
    'labeledLine': labeledLine,
    'labeledContent': labeledContent,
  };
}

/// raft-ui recipe `separator` (`dist/components/separator/separator.mjs`, index.mjs:20601).
///
/// Used by: Separator.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSeparatorRecipe {
  static const String recipeName = 'separator';
  static const List<String> slotNames = [
    'root',
    'labeledRoot',
    'labeledLine',
    'labeledContent',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('orientation', ['horizontal', 'vertical'], null, true),
  ];

  static RaftSeparatorRecipeStyle resolve({
    RaftSeparatorRecipeOrientation? orientation,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [orientation?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftSeparatorRecipeStyle(
      root: s[0],
      labeledRoot: s[1],
      labeledLine: s[2],
      labeledContent: s[3],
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
    [2549, 919],
    [1514, 1521, 1897, 1493, 2470],
    [2775, 2549, 1709, 919],
    [2163, 1481, 2647, 1482, 2650],
    [2549, 919, 1709, 2775],
    [2549, 919, 2777, 2540],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [5, 1, 2, 3],
  ];
}
