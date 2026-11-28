// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webDialogCard`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `webDialogCard` (`Web src/components/ui/DialogCard.tsx sha256:56609a929d370f27f5e67a2534263d409f6cc35b4163e96cfcd1b055b75ec983; src/components/ui/headEdges.ts sha256:aa41d09b463a41ad21f74f21ac0268c502181f553505e06637c22361f0b48d5d; src/components/ui/NarrowDialog.tsx sha256:568ccfadd055c671639c284a62d87e5ffe5678c5c7413f836b649aadeadcffdf; src/components/ui/narrowSheet.ts sha256:e02d2104a8eecac4aaed307f3440e2524207de8d25e02eef1b81d8d2ab7345b4`, index.mjs:1).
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

  static RaftWebDialogCardRecipeStyle resolve({
    RaftWebDialogCardRecipePresentation? presentation,
    bool? description,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [presentation?.css, description?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
      1424,
      2692,
      1930,
      2791,
      1425,
      2767,
      183,
      1429,
      1952,
      2297,
      2301,
      2514,
      916,
      2648,
      2546,
      2495,
      2499,
      2022,
    ],
    [1425, 1899, 1901, 1491],
    [2145, 1426],
    [1425, 2163, 1429, 2316, 2102],
    [1939, 1481, 2672, 2653, 2031, 2191],
    [1939, 1474, 2163, 1481, 2659, 2648],
    [172, 167, 2052, 2549],
    [2022],
    [2576],
    [2031, 1425, 1899, 1901, 1491],
    [],
    [
      2791,
      1424,
      1890,
      2699,
      966,
      1928,
      1697,
      1956,
      2775,
      2023,
      2729,
      2301,
      2518,
      2522,
      916,
      2546,
      2495,
      2499,
      2209,
      1425,
      1429,
      2648,
      2297,
      2417,
      2359,
      396,
      395,
      394,
      393,
      285,
      283,
      289,
      284,
      282,
      287,
      288,
      286,
      1337,
      1335,
      1338,
    ],
    [
      1425,
      1668,
      2549,
      1897,
      1493,
      1977,
      2444,
      260,
      262,
      943,
      955,
      911,
      2648,
      1987,
      1990,
      1991,
    ],
    [2456, 2434, 2337],
    [1939, 1481, 2672, 2653, 2030],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 9, 2, 3, 10, 5, 6, 7, 8],
    [11, 12, 2, 13, 14, 5, 6, 7, 8],
    [11, 12, 2, 13, 10, 5, 6, 7, 8],
  ];
}
