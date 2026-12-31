// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `card`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `variant` axis of `card` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftCardRecipeVariant {
  default_('default'), option('option'), inset('inset');
  const RaftCardRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftCardRecipe].
class RaftCardRecipeStyle {
  const RaftCardRecipeStyle({
    required this.root, required this.header, required this.title, required this.leading,
    required this.description, required this.subtitle, required this.trailing, required this.content,
    required this.footer});
  final RaftSlotStyle root, header, title, leading, description, subtitle, trailing, content, footer;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'title': title, 'leading': leading, 'description': description,
    'subtitle': subtitle, 'trailing': trailing, 'content': content, 'footer': footer};
}

/// raft-ui recipe `card` (`dist/components/card/card.recipe.mjs`, index.mjs:4118).
///
/// Used by: Card, CardContent, CardDescription, CardFooter, CardHeader, CardLeading, CardSubtitle, CardTitle, CardTrailing.
abstract final class RaftCardRecipe {
  static const String recipeName = 'card';
  static const List<String> slotNames = [
    'root', 'header', 'title', 'leading', 'description', 'subtitle', 'trailing', 'content', 'footer'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'option', 'inset'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftCardRecipeStyle resolve({
    RaftCardRecipeVariant? variant, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([variant?.css], states, tokens);
    return RaftCardRecipeStyle(
      root: s[0], header: s[1], title: s[2], leading: s[3], description: s[4], subtitle: s[5], trailing: s[6],
      content: s[7], footer: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 1527, 2469, 2850, 2702, 1003, 1017, 973, 2744],
    [..._classPrefix0, 2484, 1830],
    [2716, 2314, 1049, 1579, 2842, 1573, 2850],
    [1051, 2714, 2716, 1522, 2748, 2049, 2734, 383, 378, 2289],
    [2717, 2314, 1049, 1579, 2840, 2869, 2855],
    [2717, 2314, 1049, 1579, 2840, 2869, 2850],
    [2716, 1050, 1522, 2748, 2049, 2732, 2056],
    [2314, 2484],
    [..._classPrefix1, 1024, 1017, 2641, 2655],
    [1522, 2314, 1527, 2469, 2850, 2703, 1005, 1016, 973, 2744],
    [1738, 1615, 2314, 857, 1616, 2051, 1611, 1841, 1843, 1842, 1839, 1840, 1606, 2483],
    [2716, 2314, 1049, 2850, 1579, 2840, 1580],
    [2717, 2314, 1049, 2869, 1579, 2849, 2855],
    [2717, 2314, 1049, 2869, 2850, 1579, 2849],
    [2314, 2639, 2496],
    _classPrefix1,
    [..._classPrefix0, 2641, 2655],
    [2314, 1024, 1017, 2484, 1513],
  ];
  static const List<int> _classPrefix0 = [1738, 1615, 2314, 857, 1616, 2051, 1607, 1611, 1841, 1843, 1842, 1839, 1840];
  static const List<int> _classPrefix1 = [1522, 2314, 1590, 1529, 2049, 1579, 2841, 2852, 382, 378, 292];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [9, 10, 11, 3, 12, 13, 6, 14, 15], [0, 16, 2, 3, 4, 5, 6, 17, 8],
  ];
}
