// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panel`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `edge` axis of `panel`; `css` is the value as written in the raft-ui source.
enum RaftPanelRecipeEdge {
  inset('inset'), attached('attached');
  const RaftPanelRecipeEdge(this.css); final String css;
}

/// Resolved slots of [RaftPanelRecipe].
class RaftPanelRecipeStyle {
  const RaftPanelRecipeStyle({
    required this.root, required this.header, required this.body, required this.scrollViewport,
    required this.nativeScrollViewport, required this.scrollContent, required this.section,
    required this.footer});
  final RaftSlotStyle
    root, header, body, scrollViewport, nativeScrollViewport, scrollContent, section, footer;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'body': body, 'scrollViewport': scrollViewport,
    'nativeScrollViewport': nativeScrollViewport, 'scrollContent': scrollContent, 'section': section,
    'footer': footer};
}

/// raft-ui recipe `panel` (`dist/components/panel/panel.recipe.mjs`, index.mjs:3175).
///
/// Used by: MessageList, Panel, PanelBody, PanelFooter, PanelHeaderRoot, PanelScrollContent, PanelScrollViewport, PanelSection.
abstract final class RaftPanelRecipe {
  static const String recipeName = 'panel';
  static const List<String> slotNames = [
    'root', 'header', 'body', 'scrollViewport', 'nativeScrollViewport', 'scrollContent', 'section', 'footer'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('edge', ['inset', 'attached'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelRecipeStyle resolve({
    RaftPanelRecipeEdge? edge, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([edge?.css], states, tokens);
    return RaftPanelRecipeStyle(
      root: s[0], header: s[1], body: s[2], scrollViewport: s[3], nativeScrollViewport: s[4],
      scrollContent: s[5], section: s[6], footer: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [601, 972, 2850, 1964, 1958],
    [2746],
    [2672, 2292, 1523, 2469],
    [1826, 2292, 727],
    [1826, 2292, 2474, 2477, 727, 640],
    [2308],
    [1024, 2631, 2657, 1017],
    [2672, 1522, 2748, 2049, 2617, 972, 1964, 1958, 2629, 2503, 2130],
    [601, 972, 2850, 1964, 1958, 1758],
    [601, 972, 2850, 1964, 1958, 1758, 1014, 1018, 2120],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7], [8, 1, 2, 3, 4, 5, 6, 7], [9, 1, 2, 3, 4, 5, 6, 7],
  ];
}
