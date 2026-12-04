// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webDialogCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `presentation` axis of `webDialogCard` (default `centered`).
enum RaftWebDialogCardRecipePresentation {
  centered('centered'),
  sheet('sheet');

  const RaftWebDialogCardRecipePresentation(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftWebDialogCardRecipe].
class RaftWebDialogCardRecipeStyle {
  const RaftWebDialogCardRecipeStyle({
    required this.root,
    required this.header,
    required this.scrollArea,
    required this.body,
    required this.description,
    required this.title,
    required this.close,
    required this.defaultWidth,
    required this.glyph,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `scrollArea`.
  final RaftSlotStyle scrollArea;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `close`.
  final RaftSlotStyle close;

  /// Slot `defaultWidth`.
  final RaftSlotStyle defaultWidth;

  /// Slot `glyph`.
  final RaftSlotStyle glyph;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'scrollArea': scrollArea,
    'body': body,
    'description': description,
    'title': title,
    'close': close,
    'defaultWidth': defaultWidth,
    'glyph': glyph,
  };
}

/// raft-ui recipe `webDialogCard` (`Web src/components/ui/DialogCard.tsx sha256:0bb808b3b4694099b983cc3fb83981d6e61ee5acfb9a887078d56c0f2e31d1e0; src/components/ui/headEdges.ts sha256:aa41d09b463a41ad21f74f21ac0268c502181f553505e06637c22361f0b48d5d; src/components/ui/NarrowDialog.tsx sha256:219bc2898b929b06249d0ed5da3fe2fde5fb5e2c75a1e652f3e98e7fef869652; src/components/ui/narrowSheet.ts sha256:043a8bafadc347d462390c4c5447c83b932fd669868ffc096af1271fbb027bb7`, index.mjs:1).
///
/// Used by: DialogCard.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebDialogCardRecipe {
  static const String recipeName = 'webDialogCard';
  static const List<String> slotNames = [
    'root',
    'header',
    'scrollArea',
    'body',
    'description',
    'title',
    'close',
    'defaultWidth',
    'glyph',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('presentation', ['centered', 'sheet'], 'centered', false),
    RaftRecipeAxis('description', ['true', 'false'], 'false', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftWebDialogCardRecipeStyle resolve({
    RaftWebDialogCardRecipePresentation? presentation,
    bool? description,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [presentation?.css, description?.toString()],
      states,
      tokens,
    );
    return RaftWebDialogCardRecipeStyle(
      root: s[0],
      header: s[1],
      scrollArea: s[2],
      body: s[3],
      description: s[4],
      title: s[5],
      close: s[6],
      defaultWidth: s[7],
      glyph: s[8],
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
    [
      1441,
      2724,
      1953,
      2813,
      1442,
      2788,
      190,
      1446,
      1976,
      2322,
      2326,
      2541,
      927,
      2679,
      2576,
      2522,
      2526,
      2048,
    ],
    [1442, 1928, 1930, 1508],
    [2166, 1443],
    [1442, 2188, 1446, 2341, 2124],
    [1962, 1498, 2704, 2684, 2057, 2217],
    [1962, 1491, 2188, 1498, 2690, 2679],
    [179, 173, 2079, 2579],
    [2048],
    [2607],
    [2057, 1442, 1928, 1930, 1508],
    [],
    [
      2813,
      1441,
      1919,
      2731,
      977,
      1951,
      1687,
      1975,
      2797,
      2049,
      2752,
      2741,
      1406,
      1417,
      2211,
      2326,
      2545,
      2549,
      927,
      2576,
      2522,
      2526,
      2235,
      1442,
      1446,
      2679,
      2322,
      2442,
      2384,
      398,
      397,
      396,
      395,
      293,
      291,
      297,
      292,
      290,
      295,
      296,
      294,
      1353,
      1350,
      1354,
    ],
    [
      1862,
      1859,
      1442,
      1691,
      2579,
      1926,
      1510,
      2001,
      2469,
      268,
      270,
      954,
      966,
      922,
      2679,
      2011,
      2014,
      2015,
    ],
    [2481, 2459, 2363],
    [1962, 1498, 2704, 2684, 2056],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 9, 2, 3, 10, 5, 6, 7, 8],
    [11, 12, 2, 13, 14, 5, 6, 7, 8],
    [11, 12, 2, 13, 10, 5, 6, 7, 8],
  ];
}
