// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `mobileNavServer`.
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

/// raft-ui recipe `mobileNavServer` (`dist/components/mobile-nav/mobile-nav-server.mjs`, index.mjs:28375).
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
    [2726, 641, 88, 1387],
    [1522, 1527, 2969, 2314, 2141, 2101],
    [1522, 2292, 1527],
    [1522, 2304, 1523, 1527, 2480],
    [1522, 2748, 1527, 2480],
    [1522, 2977, 2748, 1058, 2726, 2049, 2865, 2464, 2311, 1591, 2701, 2638, 2668, 1579, 2840, 1576, 2850, 1938, 737, 1538, 815, 499, 501, 355, 390, 87, 86],
    [2314, 1523, 2927],
    [1522, 2314, 1523, 1527],
    [2314, 2927, 1577, 2868, 1578, 2852],
    [1615, 2748, 1628, 852, 1588, 2480, 1107, 1106],
    [2672, 1522, 2314, 1058, 2726, 1527, 2049, 2054, 2464, 1588, 2701, 2635, 2653, 1579, 2849, 1576, 2850, 1938, 737, 1538, 499, 507, 501, 519, 348, 350, 140, 144, 142],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
