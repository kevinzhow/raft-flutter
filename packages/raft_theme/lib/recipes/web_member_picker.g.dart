// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webMemberPicker`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `webMemberPicker` (`Web src/components/channel/MemberChoiceList.tsx sha256:5634b162f13022036856a584eb8ca41f375f650ac998d071a4ee0699842f69fe`, index.mjs:1).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftWebMemberPickerRecipeStyle resolve({
    bool? fill,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([fill?.toString()], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classPrefix0,
    [994, 2478, 2456, 2350, 1498, 2670, 1491, 2681],
    [
      994,
      1442,
      2188,
      1928,
      1509,
      2538,
      2478,
      2185,
      2508,
      2409,
      2415,
      2694,
      1498,
      2704,
      2258,
      2256,
      1219,
    ],
    [1499, 2679, 1881, 2188, 2754],
    [2478, 2493, 1498, 2669, 2681],
    [1442, 2188, 1926, 1507],
    [2166, 2188, 2336, 1970],
    [1532, 1538, 1519, 1528],
    [..._classPrefix0, 2166, 1443],
    [2166, 2188, 2336, 1443],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    2188,
    1446,
    2327,
    2539,
    951,
    965,
    923,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
    [8, 1, 2, 3, 4, 5, 9, 7],
  ];
}
