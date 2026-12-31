// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `notificationCenter`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `viewport` axis of `notificationCenter` (default `desktop`); `css` is the value as written in the raft-ui source.
enum RaftNotificationCenterRecipeViewport {
  desktop('desktop'), mobile('mobile');
  const RaftNotificationCenterRecipeViewport(this.css); final String css;
}

/// `size` axis of `notificationCenter` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftNotificationCenterRecipeSize {
  sm('sm'), md('md'), lg('lg');
  const RaftNotificationCenterRecipeSize(this.css); final String css;
}

/// `status` axis of `notificationCenter` (default `info`); `css` is the value as written in the raft-ui source.
enum RaftNotificationCenterRecipeStatus {
  error('error'), warning('warning'), info('info'), success('success');
  const RaftNotificationCenterRecipeStatus(this.css); final String css;
}

/// Resolved slots of [RaftNotificationCenterRecipe].
class RaftNotificationCenterRecipeStyle {
  const RaftNotificationCenterRecipeStyle({
    required this.trigger, required this.triggerIcon, required this.triggerBell, required this.triggerDot,
    required this.popup, required this.header, required this.title, required this.count,
    required this.scroller, required this.list, required this.item, required this.itemRow,
    required this.itemIcon, required this.itemContent, required this.itemTitle, required this.itemBody,
    required this.itemActions, required this.actionButton});
  final RaftSlotStyle
    trigger, triggerIcon, triggerBell, triggerDot, popup, header, title, count, scroller, list, item, itemRow,
    itemIcon, itemContent, itemTitle, itemBody, itemActions, actionButton;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'triggerIcon': triggerIcon, 'triggerBell': triggerBell, 'triggerDot': triggerDot,
    'popup': popup, 'header': header, 'title': title, 'count': count, 'scroller': scroller, 'list': list,
    'item': item, 'itemRow': itemRow, 'itemIcon': itemIcon, 'itemContent': itemContent,
    'itemTitle': itemTitle, 'itemBody': itemBody, 'itemActions': itemActions, 'actionButton': actionButton};
}

/// raft-ui recipe `notificationCenter` (`dist/components/notification-center/notification-center.mjs`, index.mjs:20301).
///
/// Used by: NotificationCenterActionButton, NotificationCenterCount, NotificationCenterHeader, NotificationCenterItem, NotificationCenterItemActions, NotificationCenterItemBody, NotificationCenterItemContent, NotificationCenterItemIcon, NotificationCenterItemRow, NotificationCenterItemTitle, NotificationCenterList, NotificationCenterPopup, NotificationCenterScroller, NotificationCenterTitle, NotificationCenterTrigger.
abstract final class RaftNotificationCenterRecipe {
  static const String recipeName = 'notificationCenter';
  static const List<String> slotNames = [
    'trigger', 'triggerIcon', 'triggerBell', 'triggerDot', 'popup', 'header', 'title', 'count', 'scroller',
    'list', 'item', 'itemRow', 'itemIcon', 'itemContent', 'itemTitle', 'itemBody', 'itemActions',
    'actionButton'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('viewport', ['desktop', 'mobile'], 'desktop', false),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false),
    RaftRecipeAxis('read', ['true', 'false'], 'false', false),
    RaftRecipeAxis('status', ['error', 'warning', 'info', 'success'], 'info', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftNotificationCenterRecipeStyle resolve({
    RaftNotificationCenterRecipeViewport? viewport, RaftNotificationCenterRecipeSize? size, bool? read,
    RaftNotificationCenterRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([viewport?.css, size?.css, read?.toString(), status?.css], states, tokens);
    return RaftNotificationCenterRecipeStyle(
      trigger: s[0], triggerIcon: s[1], triggerBell: s[2], triggerDot: s[3], popup: s[4], header: s[5],
      title: s[6], count: s[7], scroller: s[8], list: s[9], item: s[10], itemRow: s[11], itemIcon: s[12],
      itemContent: s[13], itemTitle: s[14], itemBody: s[15], itemActions: s[16], actionButton: s[17]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2672, 2027, 2759, 2049, 2054, 2470, 2479, 2703, 1005, 1027, 997, 2856, 2726, 2464, 1939, 738, 1389, 1562, 507, 501],
    [2672, 2027, 2769, 2049, 2054],
    [2769, 2748, 2845],
    [2573, 733, 2894, 2677],
    [..._classPrefix1, 1804],
    [1522, 2049, 2641, 2295, 1590, 1006, 1018, 2648, 293, 296],
    [1579, 2861, 2850],
    [2332, 1577, 2868, 2852],
    [2292, 1523],
    [],
    [..._classPrefix2, 2440],
    [1522, 2051, 1592],
    [..._classPrefix3, 999, 2850],
    [2314, 1523],
    [2987, 1579, 2875, 1572, 2850, 1711, 1712],
    [2347, 2987, 2079, 1579, 2840, 2855],
    [1522, 2049, 2350, 2331, 1531, 2058, 1590],
    [..._classPrefix3, 969, 2850],
    [1522, 2748, 2049, 2054, 2346, 2779, 2703, 956, 2855, 515],
    [..._classPrefix2, 2592, 795, 770, 804, 796, 802, 798, 772, 774, 771],
    [..._classPrefix1, 1807],
    [..._classPrefix1, 1810],
    [..._classPrefix4, 1804],
    [..._classPrefix4, 1807],
    [..._classPrefix4, 1810],
  ];
  static const List<int> _classPrefix0 = [1522, 1527, 2469, 2702, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2964];
  static const List<int> _classPrefix2 = [1757, 2672, 2641, 2655, 908, 866, 920, 910, 904, 892, 881, 879, 2409, 1910];
  static const List<int> _classPrefix3 = [1522, 2748, 2049, 2054, 2346, 2779, 2703, 515];
  static const List<int> _classPrefix4 = [..._classPrefix0, 2973];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(48, [
    RaftRecipeCombinationColumn([], [0]),
    RaftRecipeCombinationColumn([], [1]),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([(stride: 24, options: 2), (stride: 8, options: 3)], [4, 20, 21, 22, 23, 24]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([], [7]),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([(stride: 4, options: 2)], [10, 19]),
    RaftRecipeCombinationColumn([], [11]),
    RaftRecipeCombinationColumn([(stride: 1, options: 4)], [12, 12, 17, 18]),
    RaftRecipeCombinationColumn([], [13]),
    RaftRecipeCombinationColumn([], [14]),
    RaftRecipeCombinationColumn([], [15]),
    RaftRecipeCombinationColumn([], [16]),
    RaftRecipeCombinationColumn([], [9]),
  ]);
}
