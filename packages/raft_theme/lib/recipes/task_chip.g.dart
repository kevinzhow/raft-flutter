// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskChip`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `taskChip` (`dist/components/tasks/task-chip.mjs`, index.mjs:24522).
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

  static RaftTaskChipRecipeStyle resolve({
    RaftTaskChipRecipeStatus? status,
    RaftTaskChipRecipeVariant? variant,
    RaftTaskChipRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [status?.css, variant?.css, size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftTaskChipRecipeStyle(root: s[0]);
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
    [..._classPrefix0, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix0, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      1879,
      2020,
      1897,
      1490,
      759,
      2302,
      2452,
      2463,
      679,
      1922,
      2704,
      2779,
      344,
      346,
      2210,
      2535,
      2717,
      1389,
      1449,
      1454,
      1452,
      941,
      1481,
      1482,
      2648,
      327,
      329,
      658,
      659,
      657,
      1457,
      1464,
    ],
    [..._classPrefix1, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix1, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      934,
      1883,
      1886,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
    [..._classPrefix3, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix3, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      933,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
    [..._classPrefix4, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix4, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      931,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
    [..._classPrefix5, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix5, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      932,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
    [..._classPrefix6, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix6, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      930,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
    [..._classPrefix7, 1695, 1896, 1490, 2511, 2461, 2475, 343, 2624, 1915],
    [..._classPrefix7, 1896, 2511, 343, 2624, 1915, 1685, 1489, 2460, 2464],
    [
      ..._classPrefix2,
      929,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      347,
      343,
      328,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1879,
    2020,
    759,
    2302,
    679,
    2704,
    2779,
    344,
    346,
    2210,
    2535,
    2717,
    1389,
    1449,
    1454,
    1452,
    941,
    1481,
    1482,
    2648,
    327,
    329,
    658,
    659,
    657,
    1457,
    1464,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 934, 1883, 1886];
  static const List<int> _classPrefix2 = [
    1879,
    2020,
    2302,
    2704,
    2779,
    344,
    2210,
    2535,
    2717,
    1389,
    1449,
    1454,
    1452,
    941,
    1481,
    2648,
    329,
    658,
    659,
    657,
    1457,
    1464,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix0, 933];
  static const List<int> _classPrefix4 = [..._classPrefix0, 931];
  static const List<int> _classPrefix5 = [..._classPrefix0, 932];
  static const List<int> _classPrefix6 = [..._classPrefix0, 930];
  static const List<int> _classPrefix7 = [..._classPrefix0, 929];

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
