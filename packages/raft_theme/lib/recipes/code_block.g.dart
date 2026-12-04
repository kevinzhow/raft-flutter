// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `codeBlock`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftCodeBlockRecipe].
class RaftCodeBlockRecipeStyle {
  const RaftCodeBlockRecipeStyle({
    required this.root,
    required this.header,
    required this.title,
    required this.actions,
    required this.corner,
    required this.body,
    required this.action,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `corner`.
  final RaftSlotStyle corner;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `action`.
  final RaftSlotStyle action;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'title': title,
    'actions': actions,
    'corner': corner,
    'body': body,
    'action': action,
  };
}

/// raft-ui recipe `codeBlock` (`dist/components/code-block/code-block.recipe.mjs`, index.mjs:12956).
///
/// Used by: CodeBlock, CodeBlockAction, CodeBlockActions, CodeBlockBody, CodeBlockHeader, CodeBlockTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftCodeBlockRecipe {
  static const String recipeName = 'codeBlock';
  static const List<String> slotNames = [
    'root',
    'header',
    'title',
    'actions',
    'corner',
    'body',
    'action',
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

  static RaftCodeBlockRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftCodeBlockRecipeStyle(
      root: s[0],
      header: s[1],
      title: s[2],
      actions: s[3],
      corner: s[4],
      body: s[5],
      action: s[6],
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
    [1649, 2511, 2231, 2188, 507, 2326, 2473, 2348, 2539, 951, 965, 924, 2679],
    [1442, 1681, 1926, 1508, 954, 965, 2441, 2374, 1496, 2697, 2681],
    [2188, 1443, 2754, 1496, 2697],
    [2205, 1442, 1926, 1506, 637, 641, 642, 638, 640, 639],
    [2418, 697, 2819, 2588, 1153, 1152, 1150, 1151, 1832],
    [
      2511,
      1532,
      2188,
      1538,
      1928,
      77,
      2340,
      1496,
      438,
      437,
      434,
      435,
      2479,
      2493,
      2696,
      2679,
      439,
      1010,
    ],
    [
      1908,
      2579,
      1926,
      1931,
      1474,
      2603,
      2538,
      2147,
      2142,
      2679,
      1841,
      702,
      1477,
      1481,
      460,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
