// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskChip`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `status` axis of `taskChip`.
enum RaftTaskChipRecipeStatus {
  backlog('backlog'),
  todo('todo'),
  inProgress('in-progress'),
  inReview('in-review'),
  done('done'),
  closed('closed');

  const RaftTaskChipRecipeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `taskChip` (default `default`).
enum RaftTaskChipRecipeVariant {
  default_('default'),
  inline('inline');

  const RaftTaskChipRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `taskChip` (default `default`).
enum RaftTaskChipRecipeSize {
  default_('default'),
  sm('sm');

  const RaftTaskChipRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftTaskChipRecipe].
class RaftTaskChipRecipeStyle {
  const RaftTaskChipRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `taskChip` (`dist/components/tasks/task-chip.mjs`, index.mjs:25292).
///
/// Used by: TaskChip.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTaskChipRecipe {
  static const String recipeName = 'taskChip';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'],
      null,
      true,
    ),
    RaftRecipeAxis('variant', ['default', 'inline'], 'default', false),
    RaftRecipeAxis('size', ['default', 'sm'], 'default', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftTaskChipRecipeStyle resolve({
    RaftTaskChipRecipeStatus? status,
    RaftTaskChipRecipeVariant? variant,
    RaftTaskChipRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [status?.css, variant?.css, size?.css],
      states,
      tokens,
    );
    return RaftTaskChipRecipeStyle(root: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [..._classPrefix0, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix0, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      1908,
      2046,
      1926,
      1507,
      766,
      2327,
      2477,
      2488,
      685,
      1945,
      2736,
      2801,
      349,
      352,
      2236,
      2565,
      1466,
      1471,
      1469,
      952,
      1498,
      1499,
      2679,
      332,
      334,
      664,
      665,
      663,
      1474,
      1481,
    ],
    [..._classPrefix1, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix1, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      945,
      1912,
      1915,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
    [..._classPrefix3, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix3, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      944,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
    [..._classPrefix4, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix4, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      942,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
    [..._classPrefix5, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix5, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      943,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
    [..._classPrefix6, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix6, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      941,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
    [..._classPrefix7, 1718, 1925, 1507, 2538, 2486, 2500, 348, 2657, 1941],
    [..._classPrefix7, 1925, 2538, 348, 2657, 1941, 1708, 1506, 2485, 2489],
    [
      ..._classPrefix2,
      940,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      353,
      348,
      333,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1908,
    2046,
    766,
    2327,
    685,
    2736,
    2801,
    349,
    352,
    2236,
    2565,
    1466,
    1471,
    1469,
    952,
    1498,
    1499,
    2679,
    332,
    334,
    664,
    665,
    663,
    1474,
    1481,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 945, 1912, 1915];
  static const List<int> _classPrefix2 = [
    1908,
    2046,
    2327,
    2736,
    2801,
    349,
    2236,
    2565,
    1466,
    1471,
    1469,
    952,
    1498,
    2679,
    334,
    664,
    665,
    663,
    1474,
    1481,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix0, 944];
  static const List<int> _classPrefix4 = [..._classPrefix0, 942];
  static const List<int> _classPrefix5 = [..._classPrefix0, 943];
  static const List<int> _classPrefix6 = [..._classPrefix0, 941];
  static const List<int> _classPrefix7 = [..._classPrefix0, 940];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
    [2],
    [2],
    [3],
    [4],
    [5],
    [5],
    [6],
    [7],
    [8],
    [8],
    [9],
    [10],
    [11],
    [11],
    [12],
    [13],
    [14],
    [14],
    [15],
    [16],
    [17],
    [17],
    [18],
    [19],
    [20],
    [20],
  ];
}
