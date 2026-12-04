// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sidebarItemRecipe`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftSidebarItemRecipe].
class RaftSidebarItemRecipeStyle {
  const RaftSidebarItemRecipeStyle({
    required this.sidebarItem,
    required this.sidebarItemIcon,
    required this.sidebarItemChannelIcon,
    required this.sidebarItemContent,
    required this.sidebarItemTitle,
    required this.sidebarItemSubtitle,
    required this.sidebarItemMeta,
    required this.sidebarItemStatus,
    required this.sidebarItemIndicator,
    required this.sidebarItemMetaIcon,
    required this.sidebarItemAside,
    required this.sidebarItemCount,
    required this.sidebarItemCountSeparator,
    required this.sidebarItemThreadCount,
  });

  /// Slot `sidebarItem`.
  final RaftSlotStyle sidebarItem;

  /// Slot `sidebarItemIcon`.
  final RaftSlotStyle sidebarItemIcon;

  /// Slot `sidebarItemChannelIcon`.
  final RaftSlotStyle sidebarItemChannelIcon;

  /// Slot `sidebarItemContent`.
  final RaftSlotStyle sidebarItemContent;

  /// Slot `sidebarItemTitle`.
  final RaftSlotStyle sidebarItemTitle;

  /// Slot `sidebarItemSubtitle`.
  final RaftSlotStyle sidebarItemSubtitle;

  /// Slot `sidebarItemMeta`.
  final RaftSlotStyle sidebarItemMeta;

  /// Slot `sidebarItemStatus`.
  final RaftSlotStyle sidebarItemStatus;

  /// Slot `sidebarItemIndicator`.
  final RaftSlotStyle sidebarItemIndicator;

  /// Slot `sidebarItemMetaIcon`.
  final RaftSlotStyle sidebarItemMetaIcon;

  /// Slot `sidebarItemAside`.
  final RaftSlotStyle sidebarItemAside;

  /// Slot `sidebarItemCount`.
  final RaftSlotStyle sidebarItemCount;

  /// Slot `sidebarItemCountSeparator`.
  final RaftSlotStyle sidebarItemCountSeparator;

  /// Slot `sidebarItemThreadCount`.
  final RaftSlotStyle sidebarItemThreadCount;

  Map<String, RaftSlotStyle> get slots => {
    'sidebarItem': sidebarItem,
    'sidebarItemIcon': sidebarItemIcon,
    'sidebarItemChannelIcon': sidebarItemChannelIcon,
    'sidebarItemContent': sidebarItemContent,
    'sidebarItemTitle': sidebarItemTitle,
    'sidebarItemSubtitle': sidebarItemSubtitle,
    'sidebarItemMeta': sidebarItemMeta,
    'sidebarItemStatus': sidebarItemStatus,
    'sidebarItemIndicator': sidebarItemIndicator,
    'sidebarItemMetaIcon': sidebarItemMetaIcon,
    'sidebarItemAside': sidebarItemAside,
    'sidebarItemCount': sidebarItemCount,
    'sidebarItemCountSeparator': sidebarItemCountSeparator,
    'sidebarItemThreadCount': sidebarItemThreadCount,
  };
}

/// raft-ui recipe `sidebarItemRecipe` (`dist/components/sidebar/sidebar-item.recipe.mjs`, index.mjs:5233).
///
/// Used by: SidebarItem, SidebarItemAside, SidebarItemChannelIcon, SidebarItemContent, SidebarItemCount, SidebarItemCountSeparator, SidebarItemIcon, SidebarItemIndicator, SidebarItemMeta, SidebarItemMetaIcon, SidebarItemStatus, SidebarItemSubtitle, SidebarItemThreadCount, SidebarItemTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSidebarItemRecipe {
  static const String recipeName = 'sidebarItemRecipe';
  static const List<String> slotNames = [
    'sidebarItem',
    'sidebarItemIcon',
    'sidebarItemChannelIcon',
    'sidebarItemContent',
    'sidebarItemTitle',
    'sidebarItemSubtitle',
    'sidebarItemMeta',
    'sidebarItemStatus',
    'sidebarItemIndicator',
    'sidebarItemMetaIcon',
    'sidebarItemAside',
    'sidebarItemCount',
    'sidebarItemCountSeparator',
    'sidebarItemThreadCount',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('interactive', ['true', 'false'], 'true', false),
    RaftRecipeAxis('wrap', ['false', 'true'], 'false', false),
    RaftRecipeAxis('stacked', ['false', 'true'], 'false', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftSidebarItemRecipeStyle resolve({
    bool? interactive,
    bool? wrap,
    bool? stacked,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [interactive?.toString(), wrap?.toString(), stacked?.toString()],
      states,
      tokens,
    );
    return RaftSidebarItemRecipeStyle(
      sidebarItem: s[0],
      sidebarItemIcon: s[1],
      sidebarItemChannelIcon: s[2],
      sidebarItemContent: s[3],
      sidebarItemTitle: s[4],
      sidebarItemSubtitle: s[5],
      sidebarItemMeta: s[6],
      sidebarItemStatus: s[7],
      sidebarItemIndicator: s[8],
      sidebarItemMetaIcon: s[9],
      sidebarItemAside: s[10],
      sidebarItemCount: s[11],
      sidebarItemCountSeparator: s[12],
      sidebarItemThreadCount: s[13],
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
    [..._classPrefix0, 2255, 2254, 2252, 2253, 1154, 2250, 2251, 1167],
    [1442, 2579, 1926, 1931, 349, 2608, 2145, 2681, 354, 358, 1603],
    [1442, 2579, 1926, 1931, 473, 2608, 2145, 2681, 477, 489, 1603],
    [1753, 2188, 1442, 1443, 1925, 1506, 2694],
    [949, 2188, 2578, 2754, 1597],
    [949, 2188, 1443, 2754, 2580, 2678, 1497, 2684, 1603],
    [2205, 2579, 1496, 2697, 1497, 2639, 2681, 1603],
    [2579, 1908, 1926],
    [
      2579,
      1926,
      1931,
      1504,
      1780,
      473,
      493,
      2600,
      2195,
      2548,
      952,
      2335,
      948,
      2703,
      1914,
      1917,
      2523,
      2527,
      486,
      489,
    ],
    [1908, 2598, 2579, 1926, 1931, 473, 2681, 476, 1603],
    [1442, 2579, 1926, 1506],
    [
      2579,
      1708,
      2195,
      1926,
      1931,
      1504,
      2548,
      952,
      2476,
      2488,
      1129,
      896,
      2703,
      1914,
      1917,
      2523,
      2527,
      1496,
      2697,
      1491,
      2639,
      2736,
    ],
    [2226, 2307],
    [1908, 1926, 1505, 352, 349, 365],
    [1753, 2188, 1443, 2694],
    [
      ..._classPrefix1,
      2255,
      2254,
      2252,
      2253,
      1154,
      2250,
      2251,
      1167,
      1724,
      1928,
      2800,
      2165,
      2503,
      2156,
      2062,
      56,
      57,
      58,
      79,
    ],
    [..._classPrefix0, 1004],
    [
      ..._classPrefix1,
      1004,
      1724,
      1928,
      2800,
      2165,
      2503,
      2156,
      2062,
      56,
      57,
      58,
      79,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1671,
    1442,
    2797,
    1926,
    2694,
    1959,
    2511,
    1924,
    945,
    2577,
    2322,
    503,
    504,
    505,
    2084,
    502,
    2440,
    2382,
    862,
    823,
    884,
    833,
    841,
    852,
    863,
    854,
    866,
    834,
    1689,
    1508,
    2545,
    952,
    2488,
    2638,
    692,
    681,
    2075,
    2155,
    2061,
    2002,
    2006,
    2010,
    1498,
    2704,
    1495,
    2679,
    2012,
    1999,
    1168,
    1180,
    1156,
    1157,
    1158,
    1159,
    1160,
    2249,
    2248,
  ];
  static const List<int> _classPrefix1 = [
    1671,
    1442,
    2797,
    2694,
    1959,
    2511,
    1924,
    945,
    2577,
    2322,
    503,
    504,
    505,
    2084,
    502,
    2440,
    2382,
    862,
    823,
    884,
    833,
    841,
    852,
    863,
    854,
    866,
    834,
    1508,
    2545,
    952,
    2638,
    692,
    681,
    2075,
    2002,
    2006,
    2010,
    1498,
    2704,
    1495,
    2679,
    2012,
    1999,
    1168,
    1180,
    1156,
    1157,
    1158,
    1159,
    1160,
    2249,
    2248,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [0, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [15, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [16, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [17, 1, 2, 14, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
