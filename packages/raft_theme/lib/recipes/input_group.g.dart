// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inputGroup`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `inputGroup` (default `lg`); `css` is the value as written in the raft-ui source.
enum RaftInputGroupRecipeSize {
  md('md'), lg('lg');
  const RaftInputGroupRecipeSize(this.css); final String css;
}

/// `align` axis of `inputGroup` (default `inline-start`); `css` is the value as written in the raft-ui source.
enum RaftInputGroupRecipeAlign {
  inlineStart('inline-start'), inlineEnd('inline-end');
  const RaftInputGroupRecipeAlign(this.css); final String css;
}

/// `variant` axis of `inputGroup` (default `default`); `css` is the value as written in the raft-ui source.
enum RaftInputGroupRecipeVariant {
  default_('default'), container('container');
  const RaftInputGroupRecipeVariant(this.css); final String css;
}

/// Resolved slots of [RaftInputGroupRecipe].
class RaftInputGroupRecipeStyle {
  const RaftInputGroupRecipeStyle({
    required this.root, required this.addon, required this.text, required this.textInner,
    required this.control});
  final RaftSlotStyle root, addon, text, textInner, control;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'addon': addon, 'text': text, 'textInner': textInner, 'control': control};
}

/// raft-ui recipe `inputGroup` (`dist/components/input-group/input-group.mjs`, index.mjs:9562).
///
/// Used by: InputGroup, InputGroupAddon, InputGroupInput.
abstract final class RaftInputGroupRecipe {
  static const String recipeName = 'inputGroup';
  static const List<String> slotNames = ['root', 'addon', 'text', 'textInner', 'control'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['md', 'lg'], 'lg', false),
    RaftRecipeAxis('align', ['inline-start', 'inline-end'], 'inline-start', false),
    RaftRecipeAxis('variant', ['default', 'container'], 'default', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftInputGroupRecipeStyle resolve({
    RaftInputGroupRecipeSize? size, RaftInputGroupRecipeAlign? align, RaftInputGroupRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css, align?.css, variant?.css], states, tokens);
    return RaftInputGroupRecipeStyle(root: s[0], addon: s[1], text: s[2], textInner: s[3], control: s[4]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1746, 2665, 1518, 2970, 2310, 2045, 1878, 1001, 1012, 969, 2843, 2737, 2915, 1487, 1493, 1924, 1866, 1865, 1864, 1863, 1861, 1862, 1820, 2696, 2466, 575, 2211, 112, 113, 535, 155, 154],
    [..._classPrefix1, 524, 2582, 98, 97, 299, 297],
    [..._classPrefix3, 524, 2577],
    [2310, 2920],
    [2310, 1519, 993, 2517, 2460, 2574, 1822, 2641, 1571, 2841, 1570, 2843, 2529, 1467, 1477, 1473],
    [..._classPrefix1, 2728, 574, 1013, 952, 1016],
    [..._classPrefix3, 2728, 576, 1013, 952, 1016],
    [..._classPrefix4, 2515, 98, 97, 299, 298],
    [..._classPrefix5, 2512],
    [..._classPrefix4, 2728, 574, 1013, 952, 1010],
    [..._classPrefix5, 2728, 576, 1013, 952, 1010],
    [1746, 2665, 1518, 2970, 2310, 2045, 1878, 1816, 2465, 2686, 1001, 1012, 969, 2843, 2737, 2915, 1487, 1493, 1924, 1866, 1865, 1864, 1863, 1861, 1862],
  ];
  static const List<int> _classPrefix0 = [1518, 2741, 2045, 2050, 1586, 2632, 2719, 2803, 354];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2449];
  static const List<int> _classPrefix2 = [1518, 2310, 2138, 2741, 2045, 2632, 2719, 1573, 2860, 2804];
  static const List<int> _classPrefix3 = [..._classPrefix2, 2449];
  static const List<int> _classPrefix4 = [..._classPrefix0, 2450];
  static const List<int> _classPrefix5 = [..._classPrefix2, 2450];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 6, 3, 4], [0, 7, 8, 3, 4], [0, 9, 10, 3, 4], [11, 1, 2, 3, 4], [11, 5, 6, 3, 4],
    [11, 7, 8, 3, 4], [11, 9, 10, 3, 4],
  ];
}
