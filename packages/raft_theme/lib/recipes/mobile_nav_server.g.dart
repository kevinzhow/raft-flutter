// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mobileNavServer`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMobileNavServerRecipe].
class RaftMobileNavServerRecipeStyle {
  const RaftMobileNavServerRecipeStyle({
    required this.item, required this.content, required this.scroll, required this.list, required this.group,
    required this.row, required this.rowLabel, required this.rowBody, required this.rowDescription,
    required this.destinations, required this.destination});
  final RaftSlotStyle
    item, content, scroll, list, group, row, rowLabel, rowBody, rowDescription, destinations, destination;
  Map<String, RaftSlotStyle> get slots => {
    'item': item, 'content': content, 'scroll': scroll, 'list': list, 'group': group, 'row': row,
    'rowLabel': rowLabel, 'rowBody': rowBody, 'rowDescription': rowDescription, 'destinations': destinations,
    'destination': destination};
}

/// raft-ui recipe `mobileNavServer` (`dist/components/mobile-nav/mobile-nav-server.mjs`, index.mjs:28370).
///
/// Used by: MobileNavServerItem, MobileNavServerPopoverContent, MobileNavServerPopoverDestination, MobileNavServerPopoverDestinations, MobileNavServerPopoverGroup, MobileNavServerPopoverList, MobileNavServerPopoverRow, MobileNavServerPopoverRowBody, MobileNavServerPopoverRowLabel, MobileNavServerPopoverRowSubtitle.
abstract final class RaftMobileNavServerRecipe {
  static const String recipeName = 'mobileNavServer';
  static const List<String> slotNames = [
    'item', 'content', 'scroll', 'list', 'group', 'row', 'rowLabel', 'rowBody', 'rowDescription',
    'destinations', 'destination'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMobileNavServerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMobileNavServerRecipeStyle(
      item: s[0], content: s[1], scroll: s[2], list: s[3], group: s[4], row: s[5], rowLabel: s[6],
      rowBody: s[7], rowDescription: s[8], destinations: s[9], destination: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2719, 639, 88, 1383],
    [1518, 1523, 2962, 2310, 2137, 2097],
    [1518, 2288, 1523],
    [1518, 2300, 1519, 1523, 2476],
    [1518, 2741, 1523, 2476],
    [1518, 2970, 2741, 1054, 2719, 2045, 2858, 2460, 2307, 1587, 2694, 2631, 2661, 1575, 2833, 1572, 2843, 1934, 733, 1534, 811, 497, 499, 353, 388, 87, 86],
    [2310, 1519, 2920],
    [1518, 2310, 1519, 1523],
    [2310, 2920, 1573, 2861, 1574, 2845],
    [1611, 2741, 1624, 848, 1584, 2476, 1103, 1102],
    [2665, 1518, 2310, 1054, 2719, 1523, 2045, 2050, 2460, 1584, 2694, 2628, 2646, 1575, 2842, 1572, 2843, 1934, 733, 1534, 497, 505, 499, 517, 346, 348, 139, 143, 141],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
