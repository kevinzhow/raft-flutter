// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `separator`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `separator` (`dist/components/separator/separator.mjs`, index.mjs:21340).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftSeparatorRecipeStyle resolve({
    RaftSeparatorRecipeOrientation? orientation,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([orientation?.css], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2579, 930],
    [1532, 1539, 1926, 1510, 2495],
    [2797, 2579, 1732, 930],
    [2188, 1498, 2678, 1499, 2681],
    [2579, 930, 1732, 2797],
    [2579, 930, 2799, 2570],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [5, 1, 2, 3],
  ];
}
