// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inboxItem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `inboxItem` (`dist/components/inbox-item/inbox-item.recipe.mjs`, index.mjs:25501).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftInboxItemRecipeStyle resolve({
    RaftInboxItemRecipeDensity? density,
    RaftInboxItemRecipeReveal? reveal,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([density?.css, reveal?.css], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1532,
      2797,
      1538,
      1928,
      1510,
      2694,
      1799,
      1791,
      1800,
      1524,
      1527,
      2545,
      952,
      2183,
      2506,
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
      2255,
      2254,
      2252,
      2253,
      1013,
      1223,
      1767,
      1768,
      2240,
      2241,
    ],
    [697, 1910, 2808, 2322],
    [2418, 2511, 2819, 1442, 2617, 2579, 1926, 1931],
    [
      697,
      182,
      163,
      2819,
      1908,
      2597,
      1926,
      1931,
      2535,
      951,
      970,
      2319,
      2321,
      2324,
      922,
      894,
      2679,
      474,
      473,
    ],
    [2511, 2819, 1442, 2600, 2579, 1926, 1931],
    _classPrefix0,
    [995, 2287, 1442, 2188, 1926, 2053, 1507, 2488, 2670, 2681],
    [995, 2287, 2188, 2216, 2052, 2488, 2670, 2681],
    [995, 2287, 1442, 2188, 1928, 1508, 2052],
    [
      2511,
      1956,
      2188,
      1443,
      2378,
      335,
      363,
      341,
      353,
      1498,
      2704,
      1499,
      2684,
      1600,
      1601,
      360,
    ],
    [
      ..._classPrefix1,
      1508,
      2466,
      1998,
      2004,
      2001,
      740,
      761,
      728,
      760,
      757,
      731,
      733,
      730,
      1598,
      155,
      753,
      154,
      751,
      2422,
      2407,
      1634,
      1627,
      1549,
      1621,
      1739,
    ],
    [2579, 209],
    [1832, 1926, 210],
    [1442, 1446, 1505, 2218, 1434],
    [2053, 2471, 2490, 1498, 2678, 1491, 2681],
    [1442, 1708, 2579, 1926, 1932, 1507, 2681],
    [2417],
    [2579, 2801, 2699, 2639, 1496, 2697, 2681],
    [1442, 1694, 2188, 1926, 1508, 157, 156, 105],
    [995, 2287, 1956, 2216, 2669, 2684],
    [995, 2287, 2188, 2216, 1956, 2669, 2684],
    [1499, 2679],
    [995, 2287, 1442, 2171, 1450, 1926, 1507, 2219],
    [
      2417,
      1442,
      2579,
      1926,
      2312,
      1505,
      117,
      118,
      298,
      119,
      120,
      299,
      302,
      301,
      304,
      303,
      300,
      2406,
      2388,
      2387,
      2390,
      2389,
    ],
    [2579, 2801, 2699, 2639, 1496, 2697, 2681, 683, 2408],
    [
      ..._classPrefix2,
      2722,
      2515,
      2819,
      2418,
      2303,
      1636,
      1635,
      1629,
      1628,
      1551,
      1550,
      1623,
      1622,
      1826,
      1824,
      2414,
      2413,
      2411,
    ],
    [
      1532,
      2797,
      1538,
      1510,
      2694,
      1799,
      1791,
      1800,
      1524,
      1527,
      2545,
      952,
      2183,
      2506,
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
      2255,
      2254,
      2252,
      2253,
      1013,
      1223,
      1767,
      1768,
      2240,
      2241,
      1926,
      1792,
      1793,
      1798,
      1797,
      1796,
      1794,
      1795,
    ],
    [..._classPrefix0, 1748],
    [995, 2287, 1442, 2188, 1928, 1508, 2052, 1736, 1737, 146, 145],
    [
      2511,
      2188,
      1443,
      335,
      363,
      341,
      353,
      1498,
      2704,
      1499,
      2684,
      1600,
      1601,
      360,
      1955,
      2369,
      1761,
    ],
    [
      ..._classPrefix1,
      1998,
      2004,
      740,
      761,
      728,
      760,
      757,
      731,
      733,
      730,
      155,
      753,
      154,
      751,
      2422,
      2407,
      1634,
      1627,
      1549,
      1621,
      1739,
      1504,
      2453,
      2000,
      1599,
    ],
    _classPrefix3,
    [995, 2287, 2669, 2684, 1955, 2215],
    [995, 2287, 2188, 2669, 2684, 1955, 2215],
    [..._classPrefix3, 683, 2408],
    [
      ..._classPrefix2,
      2515,
      2819,
      2418,
      2303,
      1636,
      1635,
      1629,
      1628,
      1551,
      1550,
      1623,
      1622,
      1826,
      1824,
      2414,
      2413,
      2411,
      2724,
      193,
      2412,
    ],
  ];
  static const List<int> _classPrefix0 = [
    2418,
    2511,
    2819,
    2188,
    1443,
    2694,
    166,
    993,
    2553,
    682,
    1543,
  ];
  static const List<int> _classPrefix1 = [
    2418,
    2511,
    2819,
    991,
    2553,
    1442,
    2579,
    2215,
    1446,
    1927,
  ];
  static const List<int> _classPrefix2 = [
    1442,
    2579,
    1926,
    2312,
    1505,
    117,
    118,
    298,
    119,
    120,
    299,
    302,
    301,
    304,
    303,
    300,
    2406,
    2388,
    2387,
    2390,
    2389,
    697,
  ];
  static const List<int> _classPrefix3 = [
    2579,
    2801,
    2699,
    2639,
    1496,
    2697,
    2681,
    1942,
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
