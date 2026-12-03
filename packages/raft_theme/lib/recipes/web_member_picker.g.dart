// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webMemberPicker`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftWebMemberPickerRecipe].
class RaftWebMemberPickerRecipeStyle {
  const RaftWebMemberPickerRecipeStyle({
    required this.root,
    required this.group,
    required this.row,
    required this.label,
    required this.empty,
    required this.badge,
    required this.scroller,
    required this.rows,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `row`.
  final RaftSlotStyle row;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `empty`.
  final RaftSlotStyle empty;

  /// Slot `badge`.
  final RaftSlotStyle badge;

  /// Slot `scroller`.
  final RaftSlotStyle scroller;

  /// Slot `rows`.
  final RaftSlotStyle rows;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'group': group,
    'row': row,
    'label': label,
    'empty': empty,
    'badge': badge,
    'scroller': scroller,
    'rows': rows,
  };
}

/// raft-ui recipe `webMemberPicker` (`Web src/components/channel/MemberChoiceList.tsx sha256:448a0c9562300397725e5f96956e7fd8f667f6516a88e8720cf25bc87889f539`, index.mjs:1).
///
/// Used by: MemberChoiceList.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftWebMemberPickerRecipe {
  static const String recipeName = 'webMemberPicker';
  static const List<String> slotNames = [
    'root',
    'group',
    'row',
    'label',
    'empty',
    'badge',
    'scroller',
    'rows',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('fill', ['false', 'true'], 'false', false),
  ];

  static RaftWebMemberPickerRecipeStyle resolve({
    bool? fill,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [fill?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftWebMemberPickerRecipeStyle(
      root: s[0],
      group: s[1],
      row: s[2],
      label: s[3],
      empty: s[4],
      badge: s[5],
      scroller: s[6],
      rows: s[7],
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
    _classPrefix0,
    [983, 2453, 2431, 2324, 1481, 2638, 1474, 2650],
    [
      983,
      1425,
      2163,
      1899,
      1492,
      2511,
      2453,
      2160,
      2481,
      2384,
      2392,
      2663,
      1481,
      2672,
      2232,
      2230,
      1205,
    ],
    [1482, 2648, 1852, 2163, 2731],
    [2453, 2468, 1481, 2637, 2650],
    [1425, 2163, 1897, 1490],
    [2145, 2163, 2311, 1947],
    [1514, 1520, 1501, 1510],
    [..._classPrefix0, 2145, 1426],
    [2145, 2163, 2311, 1426],
  ];
  static const List<int> _classPrefix0 = [
    1425,
    2163,
    1429,
    2302,
    2512,
    940,
    954,
    912,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
    [8, 1, 2, 3, 4, 5, 9, 7],
  ];
}
