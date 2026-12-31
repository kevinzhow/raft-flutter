// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `toastStyles`.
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

/// raft-ui recipe `toastStyles` (`dist/components/toast/toast.mjs`, index.mjs:20647).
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
    [..._classPrefix0, 1521],
    [2047, 2988, 2464, 1248, 1249],
    [..._classPrefix1, 733, 2041, 1029, 2360, 1788, 2457, 2988, 907, 866, 896, 924, 890, 884, 632, 2909, 1310, 1311, 1442, 401, 1297, 1296, 1295, 1298, 439, 440, 1973, 1974, 1981, 1979, 1980, 1978, 1977, 1976, 1975, 696, 695, 2978, 2174],
    [2672, 1615, 1621, 2049, 2469, 402, 403, 285, 286, 287, 288, 283, 284, 2921, 1486, 1495, 2338, 1606, 1612, 2641, 2655, 1579, 2840, 636, 637, 638, 1335, 1334, 404],
    [1522, 1827, 2951, 2748, 2049, 2054, 501, 505],
    [2314],
    [2085, 2927, 2840, 1578, 2857],
    [2085, 2840, 2858],
    [1522, 2049, 2055, 1593],
    [2573, 733, 1814, 2459, 811, 1729, 1719, 2335, 2336, 2042, 1031, 2697, 961],
    [2027, 2049, 2054, 2460, 2465, 2467, 1478, 1475, 2672, 2031, 2451, 2785, 2748, 2981, 1072, 1004, 997, 2479, 2744, 1579, 2840, 1572, 2857, 1456, 2930, 2398, 770, 756, 763, 799, 776, 734, 1547, 1549, 505],
    [2573, 1522, 1184, 1150, 1149, 1173, 1170, 1178, 1180, 1167, 1160, 1157, 1159],
    [..._classPrefix1, 2672, 2360, 2978, 2171, 2470, 2456, 1441, 1308, 68],
    [..._classPrefix0, 733],
    [2573, 2047, 3002, 2972, 2464, 1036, 2679, 1521],
    [2573, 2047, 3002, 2972, 2464, 1036, 2679, 733],
    [..._classPrefix2, 1521],
    [..._classPrefix2, 733],
    [2573, 2047, 3002, 2972, 2464, 2900, 2679, 1521],
    [2573, 2047, 3002, 2972, 2464, 2900, 2679, 733],
    [2573, 2047, 3002, 2972, 2464, 1057, 1521],
    [2573, 2047, 3002, 2972, 2464, 1057, 733],
  ];
  static const List<int> _classPrefix0 = [2573, 2047, 3002, 2972, 2464, 1036, 2076, 209];
  static const List<int> _classPrefix1 = [1769, 2572, 2460, 2465, 2467, 634, 633, 631, 635, 639, 2916, 1487, 1495, 1371, 1438, 1304, 2338, 2702, 976, 2857, 2730, 2726, 2743, 1547, 1548];
  static const List<int> _classPrefix2 = [2573, 2047, 3002, 2972, 2464, 2900, 2076, 209];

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
