// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `notificationCenter`.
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

/// raft-ui recipe `notificationCenter` (`dist/components/notification-center/notification-center.mjs`, index.mjs:20296).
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
    [2665, 2023, 2752, 2045, 2050, 2466, 2475, 2696, 1001, 1023, 993, 2849, 2719, 2460, 1935, 734, 1385, 1558, 505, 499],
    [2665, 2023, 2762, 2045, 2050],
    [2762, 2741, 2838],
    [2569, 729, 2887, 2670],
    [..._classPrefix1, 1800],
    [1518, 2045, 2634, 2291, 1586, 1002, 1014, 2641, 292, 295],
    [1575, 2854, 2843],
    [2328, 1573, 2861, 2845],
    [2288, 1519],
    [],
    [..._classPrefix2, 2436],
    [1518, 2047, 1588],
    [..._classPrefix3, 995, 2843],
    [2310, 1519],
    [2980, 1575, 2868, 1568, 2843, 1707, 1708],
    [2343, 2980, 2075, 1575, 2833, 2848],
    [1518, 2045, 2346, 2327, 1527, 2054, 1586],
    [..._classPrefix3, 965, 2843],
    [1518, 2741, 2045, 2050, 2342, 2772, 2696, 952, 2848, 513],
    [..._classPrefix2, 2585, 791, 766, 800, 792, 798, 794, 768, 770, 767],
    [..._classPrefix1, 1803],
    [..._classPrefix1, 1806],
    [..._classPrefix4, 1800],
    [..._classPrefix4, 1803],
    [..._classPrefix4, 1806],
  ];
  static const List<int> _classPrefix0 = [1518, 1523, 2465, 2695, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2957];
  static const List<int> _classPrefix2 = [1753, 2665, 2634, 2648, 904, 862, 916, 906, 900, 888, 877, 875, 2405, 1906];
  static const List<int> _classPrefix3 = [1518, 2741, 2045, 2050, 2342, 2772, 2696, 513];
  static const List<int> _classPrefix4 = [..._classPrefix0, 2966];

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
