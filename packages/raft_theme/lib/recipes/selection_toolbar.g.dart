// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `selectionToolbar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftSelectionToolbarRecipe].
class RaftSelectionToolbarRecipeStyle {
  const RaftSelectionToolbarRecipeStyle({
    required this.dock,
    required this.root,
    required this.count,
    required this.countValue,
    required this.hint,
    required this.actions,
    required this.action,
    required this.actionLabel,
    required this.actionChevron,
    required this.more,
    required this.close,
  });

  /// Slot `dock`.
  final RaftSlotStyle dock;

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `count`.
  final RaftSlotStyle count;

  /// Slot `countValue`.
  final RaftSlotStyle countValue;

  /// Slot `hint`.
  final RaftSlotStyle hint;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `actionLabel`.
  final RaftSlotStyle actionLabel;

  /// Slot `actionChevron`.
  final RaftSlotStyle actionChevron;

  /// Slot `more`.
  final RaftSlotStyle more;

  /// Slot `close`.
  final RaftSlotStyle close;

  Map<String, RaftSlotStyle> get slots => {
    'dock': dock,
    'root': root,
    'count': count,
    'countValue': countValue,
    'hint': hint,
    'actions': actions,
    'action': action,
    'actionLabel': actionLabel,
    'actionChevron': actionChevron,
    'more': more,
    'close': close,
  };
}

/// raft-ui recipe `selectionToolbar` (`dist/components/selection-toolbar/selection-toolbar.recipe.mjs`, index.mjs:28346).
///
/// Used by: SelectionToolbar, SelectionToolbarAction, SelectionToolbarActions, SelectionToolbarClose, SelectionToolbarCount, SelectionToolbarCountValue, SelectionToolbarDock, SelectionToolbarHint, SelectionToolbarMore.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSelectionToolbarRecipe {
  static const String recipeName = 'selectionToolbar';
  static const List<String> slotNames = [
    'dock',
    'root',
    'count',
    'countValue',
    'hint',
    'actions',
    'action',
    'actionLabel',
    'actionChevron',
    'more',
    'close',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('menu', ['true', 'false'], null, true),
  ];

  static RaftSelectionToolbarRecipeStyle resolve({
    bool? menu,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [menu?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftSelectionToolbarRecipeStyle(
      dock: s[0],
      root: s[1],
      count: s[2],
      countValue: s[3],
      hint: s[4],
      actions: s[5],
      action: s[6],
      actionLabel: s[7],
      actionChevron: s[8],
      more: s[9],
      close: s[10],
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
    [2395, 691, 1890, 966, 2794, 1425, 1902, 2457, 2329, 153],
    [
      2774,
      1487,
      2080,
      1664,
      2445,
      2463,
      2512,
      916,
      2495,
      2499,
      2546,
      7,
      2048,
      84,
      87,
    ],
    [2549, 2402, 2347, 2116, 2779, 2637, 1474, 2648, 2606],
    [1479],
    [2549, 2404, 2779, 2638, 2650, 1239],
    [1487, 2080],
    [
      462,
      2056,
      2551,
      1902,
      2448,
      740,
      2503,
      2123,
      2133,
      2108,
      2106,
      2076,
      2075,
      1241,
      1375,
      1373,
      776,
      774,
      2100,
      2099,
      2098,
      2097,
    ],
    [2589, 2101, 2087],
    [164, 1808, 2565, 2074, 2086],
    [1808, 1247, 462, 2056, 2551, 2448, 740, 2503, 2123, 2130],
    [462, 2551, 740, 2503, 2123],
    [
      462,
      2056,
      2551,
      1902,
      2448,
      740,
      2503,
      2123,
      2133,
      2106,
      2076,
      2075,
      1241,
      1375,
      1373,
      776,
      774,
      2100,
      2099,
      2098,
      2097,
      2107,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 11, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
