// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `choiceList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftChoiceListRecipe].
class RaftChoiceListRecipeStyle {
  const RaftChoiceListRecipeStyle({
    required this.root,
    required this.searchInput,
    required this.frame,
    required this.scroller,
    required this.rows,
    required this.group,
    required this.section,
    required this.heading,
    required this.item,
    required this.media,
    required this.body,
    required this.label,
    required this.description,
    required this.meta,
    required this.action,
    required this.note,
    required this.footer,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `searchInput`.
  final RaftSlotStyle searchInput;

  /// Slot `frame`.
  final RaftSlotStyle frame;

  /// Slot `scroller`.
  final RaftSlotStyle scroller;

  /// Slot `rows`.
  final RaftSlotStyle rows;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `section`.
  final RaftSlotStyle section;

  /// Slot `heading`.
  final RaftSlotStyle heading;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `media`.
  final RaftSlotStyle media;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `note`.
  final RaftSlotStyle note;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'searchInput': searchInput,
    'frame': frame,
    'scroller': scroller,
    'rows': rows,
    'group': group,
    'section': section,
    'heading': heading,
    'item': item,
    'media': media,
    'body': body,
    'label': label,
    'description': description,
    'meta': meta,
    'action': action,
    'note': note,
    'footer': footer,
  };
}

/// raft-ui recipe `choiceList` (`dist/components/choice-list/choice-list.recipe.mjs`, index.mjs:30896).
///
/// Used by: ChoiceList.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftChoiceListRecipe {
  static const String recipeName = 'choiceList';
  static const List<String> slotNames = [
    'root',
    'searchInput',
    'frame',
    'scroller',
    'rows',
    'group',
    'section',
    'heading',
    'item',
    'media',
    'body',
    'label',
    'description',
    'meta',
    'action',
    'note',
    'footer',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('fill', ['true', 'false'], null, true),
    RaftRecipeAxis('hasAction', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftChoiceListRecipeStyle resolve({
    bool? scroll,
    bool? fill,
    bool? hasAction,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [scroll?.toString(), fill?.toString(), hasAction?.toString()],
      states,
      tokens,
    );
    return RaftChoiceListRecipeStyle(
      root: s[0],
      searchInput: s[1],
      frame: s[2],
      scroller: s[3],
      rows: s[4],
      group: s[5],
      section: s[6],
      heading: s[7],
      item: s[8],
      media: s[9],
      body: s[10],
      label: s[11],
      description: s[12],
      meta: s[13],
      action: s[14],
      note: s[15],
      footer: s[16],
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
    [1532, 2188, 1508],
    [256],
    _classPrefix0,
    [2166, 2188, 2336],
    [1532, 1538, 1519, 1528],
    [994, 999, 1532, 1543, 1546, 1519, 1528],
    [994, 999, 1532, 1543, 1546],
    [994, 2478, 2456, 2350, 1498, 2670, 1491, 2681],
    _classPrefix1,
    [1442, 1731, 2579, 1926, 1880],
    [1532, 2188, 1443, 1505],
    [2754, 1499, 2679, 1881],
    [949, 2754, 1498, 2678, 1497, 2684, 1881],
    [2511, 2819, 1000, 1442, 1731, 1926, 2569, 2429, 2225, 2410, 1498, 2704],
    [2478, 2493, 1498, 2669, 2681],
    [2579, 972, 966, 2336],
    [..._classPrefix1, 2431],
    [2188, 1508, 1442, 2166, 1443, 1446],
    [..._classPrefix0, 2166, 1443],
    [2166, 2188, 2336, 1443],
    [2511, 2819, 1000, 1442, 1731, 1926, 2569, 2225, 2410, 1498, 2704, 2434],
    [..._classPrefix1, 2432],
    [2166, 2188, 2336, 1970],
    [2166, 2188, 2336, 1970, 1443],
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
  static const List<int> _classPrefix1 = [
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
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    ..._combinationBlock1,
    ..._combinationBlock2,
    [17, 1, 18, 23, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 23, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 23, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    ..._combinationBlock2,
    ..._combinationBlock1,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 16, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
  ];

  static const List<List<int>> _combinationBlock1 = [
    ..._combinationBlock0,
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    ..._combinationBlock0,
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
  ];
}
