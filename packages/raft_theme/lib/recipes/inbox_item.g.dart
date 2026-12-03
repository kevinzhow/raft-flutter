// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inboxItem`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `density` axis of `inboxItem`.
enum RaftInboxItemRecipeDensity {
  compact('compact');

  const RaftInboxItemRecipeDensity(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `reveal` axis of `inboxItem`.
enum RaftInboxItemRecipeReveal {
  hover('hover');

  const RaftInboxItemRecipeReveal(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftInboxItemRecipe].
class RaftInboxItemRecipeStyle {
  const RaftInboxItemRecipeStyle({
    required this.item,
    required this.itemTrigger,
    required this.itemLeading,
    required this.itemLeadingBadge,
    required this.itemSelection,
    required this.itemContent,
    required this.itemContext,
    required this.itemSubtitle,
    required this.itemHeading,
    required this.itemTitle,
    required this.itemTrailing,
    required this.itemStatusWord,
    required this.itemStatusPixel,
    required this.itemListGroup,
    required this.itemListHeading,
    required this.itemMarks,
    required this.itemHoverTarget,
    required this.itemTimestamp,
    required this.itemLine,
    required this.itemBody,
    required this.itemMessage,
    required this.itemSender,
    required this.itemMetadata,
    required this.itemActions,
  });

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `itemTrigger`.
  final RaftSlotStyle itemTrigger;

  /// Slot `itemLeading`.
  final RaftSlotStyle itemLeading;

  /// Slot `itemLeadingBadge`.
  final RaftSlotStyle itemLeadingBadge;

  /// Slot `itemSelection`.
  final RaftSlotStyle itemSelection;

  /// Slot `itemContent`.
  final RaftSlotStyle itemContent;

  /// Slot `itemContext`.
  final RaftSlotStyle itemContext;

  /// Slot `itemSubtitle`.
  final RaftSlotStyle itemSubtitle;

  /// Slot `itemHeading`.
  final RaftSlotStyle itemHeading;

  /// Slot `itemTitle`.
  final RaftSlotStyle itemTitle;

  /// Slot `itemTrailing`.
  final RaftSlotStyle itemTrailing;

  /// Slot `itemStatusWord`.
  final RaftSlotStyle itemStatusWord;

  /// Slot `itemStatusPixel`.
  final RaftSlotStyle itemStatusPixel;

  /// Slot `itemListGroup`.
  final RaftSlotStyle itemListGroup;

  /// Slot `itemListHeading`.
  final RaftSlotStyle itemListHeading;

  /// Slot `itemMarks`.
  final RaftSlotStyle itemMarks;

  /// Slot `itemHoverTarget`.
  final RaftSlotStyle itemHoverTarget;

  /// Slot `itemTimestamp`.
  final RaftSlotStyle itemTimestamp;

  /// Slot `itemLine`.
  final RaftSlotStyle itemLine;

  /// Slot `itemBody`.
  final RaftSlotStyle itemBody;

  /// Slot `itemMessage`.
  final RaftSlotStyle itemMessage;

  /// Slot `itemSender`.
  final RaftSlotStyle itemSender;

  /// Slot `itemMetadata`.
  final RaftSlotStyle itemMetadata;

  /// Slot `itemActions`.
  final RaftSlotStyle itemActions;

  Map<String, RaftSlotStyle> get slots => {
    'item': item,
    'itemTrigger': itemTrigger,
    'itemLeading': itemLeading,
    'itemLeadingBadge': itemLeadingBadge,
    'itemSelection': itemSelection,
    'itemContent': itemContent,
    'itemContext': itemContext,
    'itemSubtitle': itemSubtitle,
    'itemHeading': itemHeading,
    'itemTitle': itemTitle,
    'itemTrailing': itemTrailing,
    'itemStatusWord': itemStatusWord,
    'itemStatusPixel': itemStatusPixel,
    'itemListGroup': itemListGroup,
    'itemListHeading': itemListHeading,
    'itemMarks': itemMarks,
    'itemHoverTarget': itemHoverTarget,
    'itemTimestamp': itemTimestamp,
    'itemLine': itemLine,
    'itemBody': itemBody,
    'itemMessage': itemMessage,
    'itemSender': itemSender,
    'itemMetadata': itemMetadata,
    'itemActions': itemActions,
  };
}

/// raft-ui recipe `inboxItem` (`dist/components/inbox-item/inbox-item.recipe.mjs`, index.mjs:24732).
///
/// Used by: InboxItem, InboxItemActions, InboxItemBody, InboxItemContent, InboxItemContext, InboxItemHeading, InboxItemHoverTarget, InboxItemLeading, InboxItemLeadingBadge, InboxItemLine, InboxItemListGroup, InboxItemListHeading, InboxItemMarks, InboxItemMessage, InboxItemMetadata, InboxItemSelection, InboxItemSender, InboxItemStatus, InboxItemSubtitle, InboxItemTimestamp, InboxItemTitle, InboxItemTrailing, InboxItemTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftInboxItemRecipe {
  static const String recipeName = 'inboxItem';
  static const List<String> slotNames = [
    'item',
    'itemTrigger',
    'itemLeading',
    'itemLeadingBadge',
    'itemSelection',
    'itemContent',
    'itemContext',
    'itemSubtitle',
    'itemHeading',
    'itemTitle',
    'itemTrailing',
    'itemStatusWord',
    'itemStatusPixel',
    'itemListGroup',
    'itemListHeading',
    'itemMarks',
    'itemHoverTarget',
    'itemTimestamp',
    'itemLine',
    'itemBody',
    'itemMessage',
    'itemSender',
    'itemMetadata',
    'itemActions',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('density', ['compact'], null, true),
    RaftRecipeAxis('reveal', ['hover'], null, true),
  ];

  static RaftInboxItemRecipeStyle resolve({
    RaftInboxItemRecipeDensity? density,
    RaftInboxItemRecipeReveal? reveal,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [density?.css, reveal?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftInboxItemRecipeStyle(
      item: s[0],
      itemTrigger: s[1],
      itemLeading: s[2],
      itemLeadingBadge: s[3],
      itemSelection: s[4],
      itemContent: s[5],
      itemContext: s[6],
      itemSubtitle: s[7],
      itemHeading: s[8],
      itemTitle: s[9],
      itemTrailing: s[10],
      itemStatusWord: s[11],
      itemStatusPixel: s[12],
      itemListGroup: s[13],
      itemListHeading: s[14],
      itemMarks: s[15],
      itemHoverTarget: s[16],
      itemTimestamp: s[17],
      itemLine: s[18],
      itemBody: s[19],
      itemMessage: s[20],
      itemSender: s[21],
      itemMetadata: s[22],
      itemActions: s[23],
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
    [
      1514,
      2775,
      1520,
      1899,
      1493,
      2663,
      1776,
      1768,
      1777,
      1506,
      1509,
      2518,
      941,
      2470,
      2119,
      2385,
      2391,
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
      2229,
      2228,
      694,
      2226,
      2227,
      1002,
      1209,
      1744,
      1745,
      2214,
      2215,
    ],
    [691, 1881, 2786, 2297],
    [2395, 2484, 2797, 1425, 2573, 2549, 1897, 1902],
    [
      691,
      175,
      158,
      2797,
      1879,
      2566,
      1897,
      1902,
      2508,
      940,
      959,
      2294,
      2296,
      2299,
      911,
      883,
      2648,
      471,
      470,
    ],
    [2484, 2797, 1425, 2569, 2549, 1897, 1902],
    _classList5,
    [984, 2262, 1425, 2163, 1897, 2027, 1490, 2463, 2638, 2650],
    [984, 2262, 2163, 2190, 2026, 2463, 2638, 2650],
    [984, 2262, 1425, 2163, 1899, 1491, 2026],
    [
      2484,
      1933,
      2163,
      1426,
      2353,
      330,
      358,
      336,
      347,
      1481,
      2672,
      1482,
      2653,
      1581,
      1582,
      355,
    ],
    [
      2395,
      2484,
      2797,
      980,
      2526,
      1425,
      2549,
      2189,
      1429,
      1898,
      1491,
      2441,
      1974,
      1980,
      1977,
      734,
      754,
      722,
      753,
      750,
      725,
      727,
      724,
      1579,
      149,
      746,
      148,
      744,
      150,
      757,
      2399,
      2382,
      1613,
      1607,
      1530,
      1601,
      1716,
    ],
    [2549, 202],
    [1808, 1897, 203],
    [1425, 1429, 1488, 2192, 1417],
    [2027, 2446, 2465, 1481, 2647, 1474, 2650],
    [1425, 1685, 2549, 1897, 1903, 1490, 2650],
    [2394],
    [2549, 2779, 2668, 2606, 1479, 2666, 2650],
    [1425, 1671, 2163, 1897, 1491, 152, 151, 103],
    [984, 2262, 1933, 2190, 2637, 2653],
    [984, 2262, 2163, 2190, 1933, 2637, 2653],
    [1482, 2648],
    [984, 2262, 1425, 2150, 1433, 1897, 1490, 2193],
    [
      2394,
      1425,
      2549,
      1897,
      2287,
      1488,
      114,
      115,
      293,
      116,
      117,
      294,
      297,
      296,
      299,
      298,
      295,
      2381,
      2363,
      2362,
      2365,
      2364,
    ],
    [2549, 2779, 2668, 2606, 1479, 2666, 2650, 677, 2383],
    [
      1425,
      2549,
      1897,
      2287,
      1488,
      114,
      115,
      293,
      116,
      117,
      294,
      297,
      296,
      299,
      298,
      295,
      2381,
      2363,
      2362,
      2365,
      2364,
      691,
      2690,
      2488,
      2797,
      2395,
      2278,
      2726,
      1615,
      1614,
      1609,
      1608,
      1532,
      1531,
      1603,
      1602,
      1802,
      1800,
      2390,
      2389,
      2387,
    ],
    [
      1514,
      2775,
      1520,
      1493,
      2663,
      1776,
      1768,
      1777,
      1506,
      1509,
      2518,
      941,
      2470,
      2119,
      2385,
      2391,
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
      2229,
      2228,
      694,
      2226,
      2227,
      1002,
      1209,
      1744,
      1745,
      2214,
      2215,
      1897,
      1769,
      1770,
      1775,
      1774,
      1773,
      1771,
      1772,
    ],
    [..._classList5, 1725],
    [984, 2262, 1425, 2163, 1899, 1491, 2026, 1713, 1714, 141, 140],
    [
      2484,
      2163,
      1426,
      330,
      358,
      336,
      347,
      1481,
      2672,
      1482,
      2653,
      1581,
      1582,
      355,
      1932,
      2344,
      1738,
    ],
    [
      2395,
      2484,
      2797,
      980,
      2526,
      1425,
      2549,
      2189,
      1429,
      1898,
      1974,
      1980,
      734,
      754,
      722,
      753,
      750,
      725,
      727,
      724,
      149,
      746,
      148,
      744,
      150,
      757,
      2399,
      2382,
      1613,
      1607,
      1530,
      1601,
      1716,
      1487,
      2428,
      1976,
      1580,
    ],
    _classList31,
    [984, 2262, 2637, 2653, 1932, 2189],
    [984, 2262, 2163, 2637, 2653, 1932, 2189],
    [..._classList31, 677, 2383],
    [
      1425,
      2549,
      1897,
      2287,
      1488,
      114,
      115,
      293,
      116,
      117,
      294,
      297,
      296,
      299,
      298,
      295,
      2381,
      2363,
      2362,
      2365,
      2364,
      691,
      2488,
      2797,
      2395,
      2278,
      2726,
      1615,
      1614,
      1609,
      1608,
      1532,
      1531,
      1603,
      1602,
      1802,
      1800,
      2390,
      2389,
      2387,
      2692,
      186,
      2388,
    ],
  ];
  static const List<int> _classList5 = [
    2395,
    2484,
    2797,
    2163,
    1426,
    2663,
    160,
    982,
    2526,
    676,
    1525,
  ];
  static const List<int> _classList31 = [
    2549,
    2779,
    2668,
    2606,
    1479,
    2666,
    2650,
    1916,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      17,
      18,
      19,
      20,
      21,
      22,
      23,
    ],
    [
      0,
      1,
      2,
      3,
      4,
      5,
      6,
      7,
      8,
      9,
      10,
      11,
      12,
      13,
      14,
      15,
      16,
      24,
      18,
      19,
      20,
      21,
      22,
      25,
    ],
    [
      26,
      1,
      2,
      3,
      4,
      27,
      6,
      7,
      28,
      29,
      30,
      11,
      12,
      13,
      14,
      15,
      16,
      31,
      18,
      32,
      33,
      21,
      22,
      23,
    ],
    [
      26,
      1,
      2,
      3,
      4,
      27,
      6,
      7,
      28,
      29,
      30,
      11,
      12,
      13,
      14,
      15,
      16,
      34,
      18,
      32,
      33,
      21,
      22,
      35,
    ],
  ];
}
