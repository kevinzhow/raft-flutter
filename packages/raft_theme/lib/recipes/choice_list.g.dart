// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `choiceList`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `choiceList` (`dist/components/choice-list/choice-list.recipe.mjs`, index.mjs:30137).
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

  static RaftChoiceListRecipeStyle resolve({
    bool? scroll,
    bool? fill,
    bool? hasAction,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [scroll?.toString(), fill?.toString(), hasAction?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [1514, 2163, 1491],
    [249],
    [1425, 2163, 1429, 2302, 2512, 940, 954, 912],
    [2145, 2163, 2311],
    [1514, 1520, 1501, 1510],
    [983, 988, 1514, 1525, 1528, 1501, 1510],
    [983, 988, 1514, 1525, 1528],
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
    [1425, 1708, 2549, 1897],
    [1514, 2163, 1426, 1488],
    [2731, 1482, 2648, 1852],
    [938, 2731, 1481, 2647, 1480, 2653, 1852],
    [2484, 2797, 989, 1425, 1708, 1897, 2539, 2404, 2199, 2386, 1481, 2672],
    [2453, 2468, 1481, 2637, 2650],
    [2549, 961, 955, 2311],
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
      2406,
    ],
    [2163, 1491, 1425, 2145, 1426, 1429],
    [1425, 2163, 1429, 2302, 2512, 940, 954, 912, 2145, 1426],
    [2145, 2163, 2311, 1426],
    [2484, 2797, 989, 1425, 1708, 1897, 2539, 2199, 2386, 1481, 2672, 2409],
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
      2407,
    ],
    [2145, 2163, 2311, 1947],
    [2145, 2163, 2311, 1947, 1426],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 16, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 16, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 23, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 23, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 23, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 22, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 16, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 21, 9, 10, 11, 12, 12, 20, 14, 15],
    [17, 1, 18, 19, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 20, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 16, 9, 10, 11, 12, 12, 13, 14, 15],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 13, 14, 15],
  ];
}
