// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inboxItem`.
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

/// raft-ui recipe `inboxItem` (`dist/components/inbox-item/inbox-item.recipe.mjs`, index.mjs:25947).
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
    [1615, 2977, 1622, 2051, 1592, 2865, 1896, 1888, 1897, 1606, 1609, 2708, 1004, 2309, 2666, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 2388, 2387, 2389, 2385, 2386, 1067, 1290, 1863, 1864, 2372, 2373],
    [733, 2029, 2989, 2464],
    [2573, 2672, 3000, 1522, 2786, 2748, 2049, 2054],
    [733, 200, 177, 3000, 2027, 2766, 2049, 2054, 2698, 1003, 1022, 2461, 2463, 2466, 972, 943, 2850, 502, 501],
    [2672, 3000, 1522, 2769, 2748, 2049, 2054],
    _classPrefix0,
    [1047, 2423, 1522, 2314, 2049, 2181, 1589, 2648, 2841, 2852],
    [1047, 2423, 2314, 2347, 2180, 2648, 2841, 2852],
    [1047, 2423, 1522, 2314, 2051, 1590, 2180],
    [2672, 2079, 2314, 1523, 2525, 362, 392, 369, 382, 1579, 2875, 1580, 2855, 1684, 1685, 389],
    [..._classPrefix1, 1590, 2626, 2121, 2127, 2124, 781, 802, 769, 801, 798, 772, 774, 771, 1682, 168, 794, 167, 792, 2580, 2558, 1723, 1716, 1633, 1708, 1835],
    [2748, 228, 1713],
    [1929, 2049, 229, 1714],
    [1522, 1527, 1587, 2349, 1514],
    [2181, 2631, 2650, 1579, 2849, 1572, 2852],
    [1522, 1803, 2748, 2049, 2055, 1589, 2852],
    [2572],
    [2748, 2981, 2870, 2809, 1577, 2868, 2852],
    [1749, 1522, 1787, 2314, 2049, 1590, 170, 169, 112],
    [2339, 2852],
    [1047, 2423, 2079, 2347, 2840, 2855],
    [1047, 2423, 2314, 2347, 2079, 2840, 2855],
    [1580, 2850],
    [1047, 2423, 1522, 2297, 1531, 2049, 1589, 2350],
    [2572, 1522, 2748, 2049, 2454, 1587, 124, 125, 326, 126, 127, 327, 330, 329, 332, 331, 328, 2557, 2536, 2535, 2538, 2537],
    [2748, 2981, 2870, 2809, 1577, 2868, 2852, 719, 2562],
    [..._classPrefix2, 2893, 2676, 3000, 2573, 2439, 1725, 1724, 1718, 1717, 1635, 1634, 1710, 1709, 1923, 1921, 2568, 2567, 2565],
    [1615, 2977, 1622, 1592, 2865, 1896, 1888, 1897, 1606, 1609, 2708, 1004, 2309, 2666, 2082, 2672, 2047, 997, 2744, 2464, 531, 532, 533, 2212, 530, 2597, 2529, 908, 866, 931, 876, 884, 897, 909, 900, 912, 877, 2388, 2387, 2389, 2385, 2386, 1067, 1290, 1863, 1864, 2372, 2373, 2049, 1889, 1890, 1895, 1894, 1893, 1891, 1892],
    [..._classPrefix0, 1844],
    [1047, 2423, 1522, 2314, 2051, 1590, 2180, 1832, 1833, 158, 157],
    [2672, 2314, 1523, 362, 392, 369, 382, 1579, 2875, 1580, 2855, 1684, 1685, 389, 2078, 2515, 1857],
    [..._classPrefix1, 2121, 2127, 781, 802, 769, 801, 798, 772, 774, 771, 168, 794, 167, 792, 2580, 2558, 1723, 1716, 1633, 1708, 1835, 1586, 2612, 2123, 1683],
    _classPrefix3,
    [1047, 2423, 2840, 2855, 2078, 2346],
    [1047, 2423, 2314, 2840, 2855, 2078, 2346],
    [..._classPrefix3, 719, 2562],
    [..._classPrefix2, 2676, 3000, 2573, 2439, 1725, 1724, 1718, 1717, 1635, 1634, 1710, 1709, 1923, 1921, 2568, 2567, 2565, 2895, 211, 2566],
  ];
  static const List<int> _classPrefix0 = [2573, 2672, 3000, 2314, 1523, 2865, 180, 1045, 2716, 718, 1627];
  static const List<int> _classPrefix1 = [2573, 2672, 3000, 1043, 2716, 1522, 2748, 2346, 1527, 2050];
  static const List<int> _classPrefix2 = [1522, 2748, 2049, 2454, 1587, 124, 125, 326, 126, 127, 327, 330, 329, 332, 331, 328, 2557, 2536, 2535, 2538, 2537, 733];
  static const List<int> _classPrefix3 = [2748, 2981, 2870, 2809, 1577, 2868, 2852, 2065];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 25, 18, 19, 20, 21, 22, 23, 26],
    [27, 1, 2, 3, 4, 28, 6, 7, 29, 30, 31, 11, 12, 13, 14, 15, 16, 32, 18, 19, 33, 34, 22, 23, 24],
    [27, 1, 2, 3, 4, 28, 6, 7, 29, 30, 31, 11, 12, 13, 14, 15, 16, 35, 18, 19, 33, 34, 22, 23, 36],
  ];
}
