// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inboxItem`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `density` axis of `inboxItem`; `css` is the value as written in the raft-ui source.
enum RaftInboxItemRecipeDensity {
  compact('compact');
  const RaftInboxItemRecipeDensity(this.css); final String css;
}

/// `reveal` axis of `inboxItem`; `css` is the value as written in the raft-ui source.
enum RaftInboxItemRecipeReveal {
  hover('hover');
  const RaftInboxItemRecipeReveal(this.css); final String css;
}

/// Resolved slots of [RaftInboxItemRecipe].
class RaftInboxItemRecipeStyle {
  const RaftInboxItemRecipeStyle({
    required this.item, required this.itemTrigger, required this.itemLeading, required this.itemLeadingBadge,
    required this.itemSelection, required this.itemContent, required this.itemContext,
    required this.itemSubtitle, required this.itemHeading, required this.itemTitle,
    required this.itemTrailing, required this.itemStatusWord, required this.itemStatusPixel,
    required this.itemListGroup, required this.itemListHeading, required this.itemMarks,
    required this.itemHoverTarget, required this.itemTimestamp, required this.itemLine,
    required this.itemLocation, required this.itemBody, required this.itemMessage, required this.itemSender,
    required this.itemMetadata, required this.itemActions});
  final RaftSlotStyle
    item, itemTrigger, itemLeading, itemLeadingBadge, itemSelection, itemContent, itemContext, itemSubtitle,
    itemHeading, itemTitle, itemTrailing, itemStatusWord, itemStatusPixel, itemListGroup, itemListHeading,
    itemMarks, itemHoverTarget, itemTimestamp, itemLine, itemLocation, itemBody, itemMessage, itemSender,
    itemMetadata, itemActions;
  Map<String, RaftSlotStyle> get slots => {
    'item': item, 'itemTrigger': itemTrigger, 'itemLeading': itemLeading,
    'itemLeadingBadge': itemLeadingBadge, 'itemSelection': itemSelection, 'itemContent': itemContent,
    'itemContext': itemContext, 'itemSubtitle': itemSubtitle, 'itemHeading': itemHeading,
    'itemTitle': itemTitle, 'itemTrailing': itemTrailing, 'itemStatusWord': itemStatusWord,
    'itemStatusPixel': itemStatusPixel, 'itemListGroup': itemListGroup, 'itemListHeading': itemListHeading,
    'itemMarks': itemMarks, 'itemHoverTarget': itemHoverTarget, 'itemTimestamp': itemTimestamp,
    'itemLine': itemLine, 'itemLocation': itemLocation, 'itemBody': itemBody, 'itemMessage': itemMessage,
    'itemSender': itemSender, 'itemMetadata': itemMetadata, 'itemActions': itemActions};
}

/// raft-ui recipe `inboxItem` (`dist/components/inbox-item/inbox-item.recipe.mjs`, index.mjs:25942).
///
/// Used by: InboxItem, InboxItemActions, InboxItemBody, InboxItemContent, InboxItemContext, InboxItemHeading, InboxItemHoverTarget, InboxItemLeading, InboxItemLeadingBadge, InboxItemLine, InboxItemListGroup, InboxItemListHeading, InboxItemLocation, InboxItemMarks, InboxItemMessage, InboxItemMetadata, InboxItemSelection, InboxItemSender, InboxItemStatusPixel, InboxItemStatusWord, InboxItemSubtitle, InboxItemTimestamp, InboxItemTitle, InboxItemTrailing, InboxItemTrigger.
abstract final class RaftInboxItemRecipe {
  static const String recipeName = 'inboxItem';
  static const List<String> slotNames = [
    'item', 'itemTrigger', 'itemLeading', 'itemLeadingBadge', 'itemSelection', 'itemContent', 'itemContext',
    'itemSubtitle', 'itemHeading', 'itemTitle', 'itemTrailing', 'itemStatusWord', 'itemStatusPixel',
    'itemListGroup', 'itemListHeading', 'itemMarks', 'itemHoverTarget', 'itemTimestamp', 'itemLine',
    'itemLocation', 'itemBody', 'itemMessage', 'itemSender', 'itemMetadata', 'itemActions'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('density', ['compact'], null, true), RaftRecipeAxis('reveal', ['hover'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftInboxItemRecipeStyle resolve({
    RaftInboxItemRecipeDensity? density, RaftInboxItemRecipeReveal? reveal,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([density?.css, reveal?.css], states, tokens);
    return RaftInboxItemRecipeStyle(
      item: s[0], itemTrigger: s[1], itemLeading: s[2], itemLeadingBadge: s[3], itemSelection: s[4],
      itemContent: s[5], itemContext: s[6], itemSubtitle: s[7], itemHeading: s[8], itemTitle: s[9],
      itemTrailing: s[10], itemStatusWord: s[11], itemStatusPixel: s[12], itemListGroup: s[13],
      itemListHeading: s[14], itemMarks: s[15], itemHoverTarget: s[16], itemTimestamp: s[17], itemLine: s[18],
      itemLocation: s[19], itemBody: s[20], itemMessage: s[21], itemSender: s[22], itemMetadata: s[23],
      itemActions: s[24]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1611, 2970, 1618, 2047, 1588, 2858, 1892, 1884, 1893, 1602, 1605, 2701, 1000, 2305, 2659, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 2384, 2383, 2385, 2381, 2382, 1063, 1286, 1859, 1860, 2368, 2369],
    [729, 2025, 2982, 2460],
    [2569, 2665, 2993, 1518, 2779, 2741, 2045, 2050],
    [729, 199, 176, 2993, 2023, 2759, 2045, 2050, 2691, 999, 1018, 2457, 2459, 2462, 968, 939, 2843, 500, 499],
    [2665, 2993, 1518, 2762, 2741, 2045, 2050],
    _classPrefix0,
    [1043, 2419, 1518, 2310, 2045, 2177, 1585, 2641, 2834, 2845],
    [1043, 2419, 2310, 2343, 2176, 2641, 2834, 2845],
    [1043, 2419, 1518, 2310, 2047, 1586, 2176],
    [2665, 2075, 2310, 1519, 2521, 360, 390, 367, 380, 1575, 2868, 1576, 2848, 1680, 1681, 387],
    [..._classPrefix1, 1586, 2619, 2117, 2123, 2120, 777, 798, 765, 797, 794, 768, 770, 767, 1678, 167, 790, 166, 788, 2573, 2554, 1719, 1712, 1629, 1704, 1831],
    [2741, 227, 1709],
    [1925, 2045, 228, 1710],
    [1518, 1523, 1583, 2345, 1510],
    [2177, 2624, 2643, 1575, 2842, 1568, 2845],
    [1518, 1799, 2741, 2045, 2051, 1585, 2845],
    [2568],
    [2741, 2974, 2863, 2802, 1573, 2861, 2845],
    [1745, 1518, 1783, 2310, 2045, 1586, 169, 168, 111],
    [2335, 2845],
    [1043, 2419, 2075, 2343, 2833, 2848],
    [1043, 2419, 2310, 2343, 2075, 2833, 2848],
    [1576, 2843],
    [1043, 2419, 1518, 2293, 1527, 2045, 1585, 2346],
    [2568, 1518, 2741, 2045, 2450, 1583, 123, 124, 324, 125, 126, 325, 328, 327, 330, 329, 326, 2553, 2532, 2531, 2534, 2533],
    [2741, 2974, 2863, 2802, 1573, 2861, 2845, 715, 2558],
    [..._classPrefix2, 2886, 2669, 2993, 2569, 2435, 1721, 1720, 1714, 1713, 1631, 1630, 1706, 1705, 1919, 1917, 2564, 2563, 2561],
    [1611, 2970, 1618, 1588, 2858, 1892, 1884, 1893, 1602, 1605, 2701, 1000, 2305, 2659, 2078, 2665, 2043, 993, 2737, 2460, 529, 530, 531, 2208, 528, 2590, 2525, 904, 862, 927, 872, 880, 893, 905, 896, 908, 873, 2384, 2383, 2385, 2381, 2382, 1063, 1286, 1859, 1860, 2368, 2369, 2045, 1885, 1886, 1891, 1890, 1889, 1887, 1888],
    [..._classPrefix0, 1840],
    [1043, 2419, 1518, 2310, 2047, 1586, 2176, 1828, 1829, 157, 156],
    [2665, 2310, 1519, 360, 390, 367, 380, 1575, 2868, 1576, 2848, 1680, 1681, 387, 2074, 2511, 1853],
    [..._classPrefix1, 2117, 2123, 777, 798, 765, 797, 794, 768, 770, 767, 167, 790, 166, 788, 2573, 2554, 1719, 1712, 1629, 1704, 1831, 1582, 2605, 2119, 1679],
    _classPrefix3,
    [1043, 2419, 2833, 2848, 2074, 2342],
    [1043, 2419, 2310, 2833, 2848, 2074, 2342],
    [..._classPrefix3, 715, 2558],
    [..._classPrefix2, 2669, 2993, 2569, 2435, 1721, 1720, 1714, 1713, 1631, 1630, 1706, 1705, 1919, 1917, 2564, 2563, 2561, 2888, 210, 2562],
  ];
  static const List<int> _classPrefix0 = [2569, 2665, 2993, 2310, 1519, 2858, 179, 1041, 2709, 714, 1623];
  static const List<int> _classPrefix1 = [2569, 2665, 2993, 1039, 2709, 1518, 2741, 2342, 1523, 2046];
  static const List<int> _classPrefix2 = [1518, 2741, 2045, 2450, 1583, 123, 124, 324, 125, 126, 325, 328, 327, 330, 329, 326, 2553, 2532, 2531, 2534, 2533, 729];
  static const List<int> _classPrefix3 = [2741, 2974, 2863, 2802, 1573, 2861, 2845, 2061];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 25, 18, 19, 20, 21, 22, 23, 26],
    [27, 1, 2, 3, 4, 28, 6, 7, 29, 30, 31, 11, 12, 13, 14, 15, 16, 32, 18, 19, 33, 34, 22, 23, 24],
    [27, 1, 2, 3, 4, 28, 6, 7, 29, 30, 31, 11, 12, 13, 14, 15, 16, 35, 18, 19, 33, 34, 22, 23, 36],
  ];
}
