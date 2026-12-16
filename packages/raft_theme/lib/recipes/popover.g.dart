// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `popover`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `popover`; `css` is the value as written in the raft-ui source.
enum RaftPopoverRecipeSize {
  default_('default'), item('item');
  const RaftPopoverRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftPopoverRecipe].
class RaftPopoverRecipeStyle {
  const RaftPopoverRecipeStyle({
    required this.trigger, required this.positioner, required this.content, required this.header,
    required this.bodyScroll, required this.body, required this.actions, required this.separator,
    required this.title, required this.description, required this.close, required this.arrow,
    required this.backdrop, required this.viewport});
  final RaftSlotStyle
    trigger, positioner, content, header, bodyScroll, body, actions, separator, title, description, close,
    arrow, backdrop, viewport;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'positioner': positioner, 'content': content, 'header': header,
    'bodyScroll': bodyScroll, 'body': body, 'actions': actions, 'separator': separator, 'title': title,
    'description': description, 'close': close, 'arrow': arrow, 'backdrop': backdrop, 'viewport': viewport};
}

/// raft-ui recipe `popover` (`dist/components/popover/popover.mjs`, index.mjs:8714).
///
/// Used by: CoachMarkContent, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport.
abstract final class RaftPopoverRecipe {
  static const String recipeName = 'popover';
  static const List<String> slotNames = [
    'trigger', 'positioner', 'content', 'header', 'bodyScroll', 'body', 'actions', 'separator', 'title',
    'description', 'close', 'arrow', 'backdrop', 'viewport'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['default', 'item'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPopoverRecipeStyle resolve({
    RaftPopoverRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftPopoverRecipeStyle(
      trigger: s[0], positioner: s[1], content: s[2], header: s[3], bodyScroll: s[4], body: s[5],
      actions: s[6], separator: s[7], title: s[8], description: s[9], close: s[10], arrow: s[11],
      backdrop: s[12], viewport: s[13]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2719],
    [2043, 2992, 2460, 1244, 1245],
    _classPrefix0,
    [1518, 2741, 2045, 2049, 2632, 2290, 1586, 2644, 2579, 2519],
    [2288],
    [1518, 2310, 1523, 1585, 2634, 2611, 2492, 640],
    [1518, 2741, 1527, 2045, 2051, 1586, 2634, 2492, 2059],
    [2741, 1020, 1013],
    [2081, 1575, 2854, 1568, 2843],
    [2081, 1575, 2842, 2848],
    [2023, 2045, 2050, 2460, 1804, 2320, 2694, 2629, 1575, 2842, 1568, 2843, 1936, 735, 1558, 504],
    [2756, 2683, 1014, 973, 1142, 1144, 1143, 1177, 1179, 1178, 1165, 1168, 1167, 1171, 1172, 1173, 1157, 1159, 1158, 1160, 1161, 1162, 1147, 1148, 1149, 1150, 1152, 1151],
    [1517, 2025, 993],
    [997],
    [..._classPrefix0, 2958, 2137],
  ];
  static const List<int> _classPrefix0 = [1518, 2085, 2324, 1523, 2465, 1907, 2460, 2695, 973, 2843, 2736, 2677, 2681];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [0, 1, 14, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
