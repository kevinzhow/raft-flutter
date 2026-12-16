// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `card`.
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
    [1518, 2310, 1523, 2465, 2843, 2695, 999, 1013, 969, 2737],
    [..._classPrefix0, 2480, 1826],
    [2709, 2310, 1045, 1575, 2835, 1569, 2843],
    [1047, 2707, 2709, 1518, 2741, 2045, 2727, 381, 376, 2285],
    [2710, 2310, 1045, 1575, 2833, 2862, 2848],
    [2710, 2310, 1045, 1575, 2833, 2862, 2843],
    [2709, 1046, 1518, 2741, 2045, 2725, 2052],
    [2310, 2480],
    [..._classPrefix1, 1020, 1013, 2634, 2648],
    [1518, 2310, 1523, 2465, 2843, 2696, 1001, 1012, 969, 2737],
    [1734, 1611, 2310, 853, 1612, 2047, 1607, 1837, 1839, 1838, 1835, 1836, 1602, 2479],
    [2709, 2310, 1045, 2843, 1575, 2833, 1576],
    [2710, 2310, 1045, 2862, 1575, 2842, 2848],
    [2710, 2310, 1045, 2862, 2843, 1575, 2842],
    [2310, 2632, 2492],
    _classPrefix1,
    [..._classPrefix0, 2634, 2648],
    [2310, 1020, 1013, 2480, 1509],
  ];
  static const List<int> _classPrefix0 = [1734, 1611, 2310, 853, 1612, 2047, 1603, 1607, 1837, 1839, 1838, 1835, 1836];
  static const List<int> _classPrefix1 = [1518, 2310, 1586, 1525, 2045, 1575, 2834, 2845, 380, 376, 291];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [9, 10, 11, 3, 12, 13, 6, 14, 15], [0, 16, 2, 3, 4, 5, 6, 17, 8],
  ];
}
