// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `tab`.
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

/// raft-ui recipe `tab` (`dist/components/tab/tab.recipe.mjs`, index.mjs:33881).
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
    [1522, 2748, 2049, 505],
    [1522, 2314, 2048, 1589],
    [1522, 2314, 2048, 2469, 2981],
    [2314, 2749, 2927, 1578, 2444],
    [2748, 1578, 2444],
    [2314, 2927],
    [2732],
    [2766, 2748, 2835],
    [2748],
    [2573, 3000, 2340, 1522, 2049, 1587, 2056],
    [2150, 2323],
    _classPrefix3,
    [2748, 1578, 2444, 2585],
    [2927, 2326, 2747],
    [..._classPrefix0, 2959, 2748],
    [2977, 2314, 2747, 1234, 153, 151, 2177, 2054, 2633, 152],
    [..._classPrefix1, 2591],
    _classPrefix4,
    [..._classPrefix3, 972, 2736],
    [..._classPrefix4, 2591],
    _classPrefix5,
    [..._classPrefix5, 987, 2737],
  ];
  static const List<int> _classPrefix0 = [1765, 1615, 1524, 2049, 83, 173, 2923, 1483, 1494, 1700, 1699];
  static const List<int> _classPrefix1 = [2977, 2152, 2314, 2747, 2058, 2638, 1234, 153, 151];
  static const List<int> _classPrefix2 = [2027, 2748, 2049, 2054, 2464, 2711, 1940, 739, 1544, 1545, 382, 2572, 2769, 1062, 1004, 2479];
  static const List<int> _classPrefix3 = [..._classPrefix2, 2046, 2855, 1728];
  static const List<int> _classPrefix4 = [2977, 2314, 2747, 2058, 1234, 153, 151, 2151, 2637];
  static const List<int> _classPrefix5 = [..._classPrefix2, 1728, 2931, 2874];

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
