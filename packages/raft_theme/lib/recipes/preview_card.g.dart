// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `previewCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `previewCard` (default `profile`); `css` is the value as written in the raft-ui source.
enum RaftPreviewCardRecipeSize {
  profile('profile'), item('item');
  const RaftPreviewCardRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftPreviewCardRecipe].
class RaftPreviewCardRecipeStyle {
  const RaftPreviewCardRecipeStyle({
    required this.trigger, required this.positioner, required this.popup, required this.header,
    required this.separator, required this.title, required this.description, required this.bodyScroll,
    required this.arrow});
  final RaftSlotStyle trigger, positioner, popup, header, separator, title, description, bodyScroll, arrow;
  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger, 'positioner': positioner, 'popup': popup, 'header': header, 'separator': separator,
    'title': title, 'description': description, 'bodyScroll': bodyScroll, 'arrow': arrow};
}

/// raft-ui recipe `previewCard` (`dist/components/preview-card/preview-card.mjs`, index.mjs:8940).
///
/// Used by: PreviewCardArrow, PreviewCardBody, PreviewCardContent, PreviewCardHeader, PreviewCardPopup, PreviewCardSeparator, PreviewCardSubtitle, PreviewCardTitle, PreviewCardTrigger.
abstract final class RaftPreviewCardRecipe {
  static const String recipeName = 'previewCard';
  static const List<String> slotNames = [
    'trigger', 'positioner', 'popup', 'header', 'separator', 'title', 'description', 'bodyScroll', 'arrow'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('size', ['profile', 'item'], 'profile', false)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPreviewCardRecipeStyle resolve({
    RaftPreviewCardRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css], states, tokens);
    return RaftPreviewCardRecipeStyle(
      trigger: s[0], positioner: s[1], popup: s[2], header: s[3], separator: s[4], title: s[5],
      description: s[6], bodyScroll: s[7], arrow: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [],
    [2047, 2999, 2464, 1248, 1249],
    [..._classPrefix0, 2963],
    [1522, 2748, 2051, 1592, 2641, 2618, 2496, 2063],
    [2748, 1024, 1017],
    [2085, 2927, 1579, 2861, 1572, 2850],
    [2085, 2748, 2927, 2641, 2655, 2063, 1579, 2840, 2855],
    [2292],
    [2763, 2690, 1018, 977, 1146, 1148, 1147, 1181, 1183, 1182, 1169, 1172, 1171, 1175, 1176, 1177, 1161, 1163, 1162, 1164, 1165, 1166, 1151, 1152, 1153, 1154, 1156, 1155],
    [..._classPrefix0, 2965, 2141],
  ];
  static const List<int> _classPrefix0 = [1522, 2089, 2328, 1527, 2469, 2464, 2456, 2910, 2440, 2984, 2914, 1489, 1495, 1439, 1438, 1306, 1304, 1299, 1360, 2338, 2702, 977, 2850, 2743, 2684, 2688];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 9, 3, 4, 5, 6, 7, 8],
  ];
}
