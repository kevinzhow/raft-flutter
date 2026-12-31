// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webSelectionPanel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `width` axis of `webSelectionPanel` (default `content`); `css` is the value as written in the raft-ui source.
enum RaftWebSelectionPanelRecipeWidth {
  content('content'), trigger('trigger');
  const RaftWebSelectionPanelRecipeWidth(this.css); final String css;
}

/// Resolved slots of [RaftWebSelectionPanelRecipe].
class RaftWebSelectionPanelRecipeStyle {
  const RaftWebSelectionPanelRecipeStyle({
    required this.root, required this.header, required this.list, required this.content, required this.empty,
    required this.title, required this.clear, required this.search, required this.input,
    required this.searchIcon});
  final RaftSlotStyle root, header, list, content, empty, title, clear, search, input, searchIcon;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'list': list, 'content': content, 'empty': empty, 'title': title,
    'clear': clear, 'search': search, 'input': input, 'searchIcon': searchIcon};
}

/// raft-ui recipe `webSelectionPanel` (`Web src/components/ui/SelectionPopover.tsx sha256:68e48fd24e79864ab93b72dc425eb5a036b68d286e48ca909a54d18b33d5ade1`, index.mjs:1).
///
/// Used by: SelectionPopoverSections.
abstract final class RaftWebSelectionPanelRecipe {
  static const String recipeName = 'webSelectionPanel';
  static const List<String> slotNames = [
    'root', 'header', 'list', 'content', 'empty', 'title', 'clear', 'search', 'input', 'searchIcon'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('width', ['content', 'trigger'], 'content', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebSelectionPanelRecipeStyle resolve({
    RaftWebSelectionPanelRecipeWidth? width, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([width?.css], states, tokens);
    return RaftWebSelectionPanelRecipeStyle(
      root: s[0], header: s[1], list: s[2], content: s[3], empty: s[4], title: s[5], clear: s[6],
      search: s[7], input: s[8], searchIcon: s[9]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix0,
    [1522, 2748, 2049, 2053, 1590, 2641, 2616, 2494],
    [2092, 2292],
    [2480],
    [2638, 2653, 2840, 2852],
    [2841, 1572, 2852],
    [2697, 1456, 2930, 2398, 2464, 1562, 1471, 1481, 1576, 2855, 1953, 2841],
    [1522, 1793, 2235, 2748, 2049, 1590, 1006, 1017, 2639, 2852, 2059],
    [1826, 2314, 1523, 997, 2840, 2850, 2464, 2533],
    [2748, 2775],
    [..._classPrefix0, 2932],
  ];
  static const List<int> _classPrefix0 = [2089, 2328, 2469, 1911, 2464, 2702, 977, 2850, 2743, 2684, 2688, 1522, 2141, 1527];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9], [10, 1, 2, 3, 4, 5, 6, 7, 8, 9],
  ];
}
