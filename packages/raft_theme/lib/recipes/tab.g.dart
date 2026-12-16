// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tab`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftTabRecipe].
class RaftTabRecipeStyle {
  const RaftTabRecipeStyle({
    required this.slot, required this.button, required this.icon, required this.label,
    required this.reference, required this.place, required this.number, required this.title,
    required this.notSecure, required this.signIn, required this.count, required this.dot,
    required this.actions, required this.menu, required this.close});
  final RaftSlotStyle
    slot, button, icon, label, reference, place, number, title, notSecure, signIn, count, dot, actions, menu,
    close;
  Map<String, RaftSlotStyle> get slots => {
    'slot': slot, 'button': button, 'icon': icon, 'label': label, 'reference': reference, 'place': place,
    'number': number, 'title': title, 'notSecure': notSecure, 'signIn': signIn, 'count': count, 'dot': dot,
    'actions': actions, 'menu': menu, 'close': close};
}

/// raft-ui recipe `tab` (`dist/components/tab/tab.recipe.mjs`, index.mjs:33876).
///
/// Used by: Tab.
abstract final class RaftTabRecipe {
  static const String recipeName = 'tab';
  static const List<String> slotNames = [
    'slot', 'button', 'icon', 'label', 'reference', 'place', 'number', 'title', 'notSecure', 'signIn',
    'count', 'dot', 'actions', 'menu', 'close'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('front', ['true', 'false'], null, true),
    RaftRecipeAxis('titleOnly', ['true', 'false'], null, true),
    RaftRecipeAxis('reserveClose', ['true', 'false'], null, true),
    RaftRecipeAxis('pinned', ['true', 'false'], null, true),
    RaftRecipeAxis('hasPrefix', ['true', 'false'], null, true),
    RaftRecipeAxis('hasTitle', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftTabRecipeStyle resolve({
    bool? front, bool? titleOnly, bool? reserveClose, bool? pinned, bool? hasPrefix, bool? hasTitle,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([front?.toString(), titleOnly?.toString(), reserveClose?.toString(), pinned?.toString(), hasPrefix?.toString(), hasTitle?.toString()], states, tokens);
    return RaftTabRecipeStyle(
      slot: s[0], button: s[1], icon: s[2], label: s[3], reference: s[4], place: s[5], number: s[6],
      title: s[7], notSecure: s[8], signIn: s[9], count: s[10], dot: s[11], actions: s[12], menu: s[13],
      close: s[14]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    _classPrefix1,
    [1518, 2741, 2045, 503],
    [1518, 2310, 2044, 1585],
    [1518, 2310, 2044, 2465, 2974],
    [2310, 2742, 2920, 1574, 2440],
    [2741, 1574, 2440],
    [2310, 2920],
    [2725],
    [2759, 2741, 2828],
    [2741],
    [2569, 2993, 2336, 1518, 2045, 1583, 2052],
    [2146, 2319],
    _classPrefix3,
    [2741, 1574, 2440, 2578],
    [2920, 2322, 2740],
    [..._classPrefix0, 2952, 2741],
    [2970, 2310, 2740, 1230, 152, 150, 2173, 2050, 2626, 151],
    [..._classPrefix1, 2584],
    _classPrefix4,
    [..._classPrefix3, 968, 2729],
    [..._classPrefix4, 2584],
    _classPrefix5,
    [..._classPrefix5, 983, 2730],
  ];
  static const List<int> _classPrefix0 = [1761, 1611, 1520, 2045, 83, 172, 2916, 1479, 1490, 1696, 1695];
  static const List<int> _classPrefix1 = [2970, 2148, 2310, 2740, 2054, 2631, 1230, 152, 150];
  static const List<int> _classPrefix2 = [2023, 2741, 2045, 2050, 2460, 2704, 1936, 735, 1540, 1541, 380, 2568, 2762, 1058, 1000, 2475];
  static const List<int> _classPrefix3 = [..._classPrefix2, 2042, 2848, 1724];
  static const List<int> _classPrefix4 = [2970, 2310, 2740, 2054, 1230, 152, 150, 2147, 2630];
  static const List<int> _classPrefix5 = [..._classPrefix2, 1724, 2924, 2867];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(729, [
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [0, 16, 0]),
    RaftRecipeCombinationColumn([(stride: 81, options: 3), (stride: 27, options: 3), (stride: 9, options: 3)], [1, 17, 1, 18, 17, 18, 1, 17, 1, 19, 17, 19, 21, 17, 21, 19, 17, 19, 1, 17, 1, 18, 17, 18, 1, 17, 1]),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([(stride: 1, options: 3)], [6, 14, 6]),
    RaftRecipeCombinationColumn([(stride: 3, options: 3)], [7, 15, 7]),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [11]),
    RaftRecipeCombinationColumn([], [12]),
    RaftRecipeCombinationColumn([(stride: 243, options: 3), (stride: 81, options: 3)], [13, 20, 13, 22, 23, 22, 13, 20, 13]),
  ]);
}
