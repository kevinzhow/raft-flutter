// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sidebarItemRecipe`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `sidebarItemRecipe` (`dist/components/sidebar/sidebar-item.recipe.mjs`, index.mjs:5043).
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

  static RaftSidebarItemRecipeStyle resolve({
    bool? interactive,
    bool? wrap,
    bool? stacked,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [interactive?.toString(), wrap?.toString(), stacked?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [..._classPrefix0, 2229, 2228, 694, 2226, 2227, 1142, 2224, 2225, 1155],
    [1425, 2549, 1897, 1902, 344, 2577, 2126, 2650, 348, 353, 1584],
    [1425, 2549, 1897, 1902, 470, 2577, 2126, 2650, 474, 486, 1584],
    [1730, 2163, 1425, 1426, 1896, 1489, 2663],
    [938, 2163, 2548, 2731, 1578],
    [938, 2163, 1426, 2731, 2550, 2647, 1480, 2653, 1584],
    [2179, 2549, 1479, 2666, 1480, 2606, 2650, 1584],
    [2549, 1879, 1897],
    [
      2549,
      1897,
      1902,
      1487,
      1757,
      470,
      490,
      2569,
      2170,
      2521,
      941,
      2310,
      937,
      2671,
      1885,
      1888,
      2496,
      2500,
      483,
      486,
    ],
    [1879, 2567, 2549, 1897, 1902, 470, 2650, 473, 1584],
    [1425, 2549, 1897, 1489],
    [
      2549,
      1685,
      2170,
      1897,
      1902,
      1487,
      2521,
      941,
      2451,
      2463,
      1117,
      885,
      2671,
      1885,
      1888,
      2496,
      2500,
      1479,
      2666,
      1474,
      2606,
      2704,
    ],
    [2200, 2282],
    [1879, 1897, 1488, 346, 344, 360],
    [1730, 2163, 1426, 2663],
    [
      ..._classPrefix1,
      2229,
      2228,
      694,
      2226,
      2227,
      1142,
      2224,
      2225,
      1155,
      1702,
      1899,
      2778,
      2144,
      2478,
      2135,
      2036,
      56,
      57,
      58,
      79,
    ],
    [..._classPrefix0, 993],
    [
      ..._classPrefix1,
      993,
      1702,
      1899,
      2778,
      2144,
      2478,
      2135,
      2036,
      56,
      57,
      58,
      79,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1650,
    1425,
    2775,
    1897,
    2663,
    1936,
    2484,
    1895,
    934,
    2547,
    2297,
    500,
    501,
    502,
    2058,
    499,
    2415,
    2357,
    850,
    811,
    873,
    821,
    829,
    841,
    851,
    842,
    854,
    822,
    866,
    831,
    832,
    1666,
    1491,
    2518,
    941,
    2463,
    2605,
    686,
    675,
    2049,
    2134,
    2035,
    1978,
    1982,
    1986,
    1481,
    2672,
    1478,
    2648,
    1988,
    1975,
    1156,
    1168,
    1144,
    1145,
    1146,
    1147,
    1148,
    2223,
    2222,
  ];
  static const List<int> _classPrefix1 = [
    1650,
    1425,
    2775,
    2663,
    1936,
    2484,
    1895,
    934,
    2547,
    2297,
    500,
    501,
    502,
    2058,
    499,
    2415,
    2357,
    850,
    811,
    873,
    821,
    829,
    841,
    851,
    842,
    854,
    822,
    866,
    831,
    832,
    1491,
    2518,
    941,
    2605,
    686,
    675,
    2049,
    1978,
    1982,
    1986,
    1481,
    2672,
    1478,
    2648,
    1988,
    1975,
    1156,
    1168,
    1144,
    1145,
    1146,
    1147,
    1148,
    2223,
    2222,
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
