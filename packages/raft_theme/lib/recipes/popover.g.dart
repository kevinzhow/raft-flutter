// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `popover`.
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
    [2726],
    [2047, 2999, 2464, 1248, 1249],
    _classPrefix0,
    [1522, 2748, 2049, 2053, 2639, 2294, 1590, 2651, 2586, 2523],
    [2292],
    [1522, 2314, 1527, 1589, 2641, 2618, 2496, 642],
    [1522, 2748, 1531, 2049, 2055, 1590, 2641, 2496, 2063],
    [2748, 1024, 1017],
    [2085, 1579, 2861, 1572, 2850],
    [2085, 1579, 2849, 2855],
    [2027, 2049, 2054, 2464, 1808, 2324, 2701, 2636, 1579, 2849, 1572, 2850, 1940, 739, 1562, 506],
    [2763, 2690, 1018, 977, 1146, 1148, 1147, 1181, 1183, 1182, 1169, 1172, 1171, 1175, 1176, 1177, 1161, 1163, 1162, 1164, 1165, 1166, 1151, 1152, 1153, 1154, 1156, 1155],
    [1521, 2029, 997],
    [1001],
    [..._classPrefix0, 2965, 2141],
  ];
  static const List<int> _classPrefix0 = [1522, 2089, 2328, 1527, 2469, 1911, 2464, 2702, 977, 2850, 2743, 2684, 2688];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    [0, 1, 14, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
  ];
}
