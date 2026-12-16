// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toastStyles`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `placement` axis of `toastStyles` (default `bottom-center`); `css` is the value as written in the raft-ui source.
enum RaftToastRecipePlacement {
    bottomCenter('bottom-center'), bottomRight('bottom-right'), topCenter('top-center'),
    topRight('top-right'), none('none');
  const RaftToastRecipePlacement(this.css); final String css;
}

/// `strategy` axis of `toastStyles` (default `fixed`); `css` is the value as written in the raft-ui source.
enum RaftToastRecipeStrategy {
  fixed('fixed'), absolute('absolute');
  const RaftToastRecipeStrategy(this.css); final String css;
}

/// `layout` axis of `toastStyles` (default `stacked`); `css` is the value as written in the raft-ui source.
enum RaftToastRecipeLayout {
  stacked('stacked'), inline('inline');
  const RaftToastRecipeLayout(this.css); final String css;
}

/// Resolved slots of [RaftToastRecipe].
class RaftToastRecipeStyle {
  const RaftToastRecipeStyle({
    required this.viewport, required this.positioner, required this.root, required this.content,
    required this.icon, required this.body, required this.title, required this.description,
    required this.actions, required this.progress, required this.close, required this.arrow});
  final RaftSlotStyle
    viewport, positioner, root, content, icon, body, title, description, actions, progress, close, arrow;
  Map<String, RaftSlotStyle> get slots => {
    'viewport': viewport, 'positioner': positioner, 'root': root, 'content': content, 'icon': icon,
    'body': body, 'title': title, 'description': description, 'actions': actions, 'progress': progress,
    'close': close, 'arrow': arrow};
}

/// raft-ui recipe `toastStyles` (`dist/components/toast/toast.mjs`, index.mjs:20642).
///
/// Used by: ToastActions, ToastArrow, ToastBody, ToastClose, ToastContent, ToastDescription, ToastIcon, ToastPositioner, ToastProgress, ToastRoot, ToastTitle, ToastViewport.
abstract final class RaftToastRecipe {
  static const String recipeName = 'toastStyles';
  static const List<String> slotNames = [
    'viewport', 'positioner', 'root', 'content', 'icon', 'body', 'title', 'description', 'actions',
    'progress', 'close', 'arrow'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('placement', ['bottom-center', 'bottom-right', 'top-center', 'top-right', 'none'], 'bottom-center', false),
    RaftRecipeAxis('strategy', ['fixed', 'absolute'], 'fixed', false),
    RaftRecipeAxis('layout', ['stacked', 'inline'], 'stacked', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftToastRecipeStyle resolve({
    RaftToastRecipePlacement? placement, RaftToastRecipeStrategy? strategy, RaftToastRecipeLayout? layout,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([placement?.css, strategy?.css, layout?.css], states, tokens);
    return RaftToastRecipeStyle(
      viewport: s[0], positioner: s[1], root: s[2], content: s[3], icon: s[4], body: s[5], title: s[6],
      description: s[7], actions: s[8], progress: s[9], close: s[10], arrow: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 1517],
    [2043, 2981, 2460, 1244, 1245],
    [..._classPrefix1, 729, 2037, 1025, 2356, 1784, 2453, 2981, 903, 862, 892, 920, 886, 880, 630, 2902, 1306, 1307, 1438, 399, 1293, 1292, 1291, 1294, 437, 438, 1969, 1970, 1977, 1975, 1976, 1974, 1973, 1972, 1971, 692, 691, 2971, 2170],
    [2665, 1611, 1617, 2045, 2465, 400, 401, 284, 285, 286, 287, 282, 283, 2914, 1482, 1491, 2334, 1602, 1608, 2634, 2648, 1575, 2833, 634, 635, 636, 1331, 1330, 402],
    [1518, 1823, 2944, 2741, 2045, 2050, 499, 503],
    [2310],
    [2081, 2920, 2833, 1574, 2850],
    [2081, 2833, 2851],
    [1518, 2045, 2051, 1589],
    [2569, 729, 1810, 2455, 807, 1725, 1715, 2331, 2332, 2038, 1027, 2690, 957],
    [2023, 2045, 2050, 2456, 2461, 2463, 1474, 1471, 2665, 2027, 2447, 2778, 2741, 2974, 1068, 1000, 993, 2475, 2737, 1575, 2833, 1568, 2850, 1452, 2923, 2394, 766, 752, 759, 795, 772, 730, 1543, 1545, 503],
    [2569, 1518, 1180, 1146, 1145, 1169, 1166, 1174, 1176, 1163, 1156, 1153, 1155],
    [..._classPrefix1, 2665, 2356, 2971, 2167, 2466, 2452, 1437, 1304, 68],
    [..._classPrefix0, 729],
    [2569, 2043, 2995, 2965, 2460, 1032, 2672, 1517],
    [2569, 2043, 2995, 2965, 2460, 1032, 2672, 729],
    [..._classPrefix2, 1517],
    [..._classPrefix2, 729],
    [2569, 2043, 2995, 2965, 2460, 2893, 2672, 1517],
    [2569, 2043, 2995, 2965, 2460, 2893, 2672, 729],
    [2569, 2043, 2995, 2965, 2460, 1053, 1517],
    [2569, 2043, 2995, 2965, 2460, 1053, 729],
  ];
  static const List<int> _classPrefix0 = [2569, 2043, 2995, 2965, 2460, 1032, 2072, 208];
  static const List<int> _classPrefix1 = [1765, 2568, 2456, 2461, 2463, 632, 631, 629, 633, 637, 2909, 1483, 1491, 1367, 1434, 1300, 2334, 2695, 972, 2850, 2723, 2719, 2736, 1543, 1544];
  static const List<int> _classPrefix2 = [2569, 2043, 2995, 2965, 2460, 2893, 2072, 208];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [0, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [13, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [13, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [14, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [14, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [15, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [15, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [16, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [16, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [17, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [18, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [18, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [19, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [19, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [20, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [20, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
    [21, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11], [21, 1, 12, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
