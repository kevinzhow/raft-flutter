// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `inputGroup`.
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
    [1750, 2672, 1522, 2977, 2314, 2049, 1882, 1005, 1016, 973, 2850, 2744, 2922, 1491, 1497, 1928, 1870, 1869, 1868, 1867, 1865, 1866, 1824, 2703, 2470, 577, 2215, 113, 114, 537, 156, 155],
    [..._classPrefix1, 526, 2589, 98, 97, 300, 298],
    [..._classPrefix3, 526, 2584],
    [2314, 2927],
    [2314, 1523, 997, 2521, 2464, 2581, 1826, 2648, 1575, 2848, 1574, 2850, 2533, 1471, 1481, 1477],
    [..._classPrefix1, 2735, 576, 1017, 956, 1020],
    [..._classPrefix3, 2735, 578, 1017, 956, 1020],
    [..._classPrefix4, 2519, 98, 97, 300, 299],
    [..._classPrefix5, 2516],
    [..._classPrefix4, 2735, 576, 1017, 956, 1014],
    [..._classPrefix5, 2735, 578, 1017, 956, 1014],
    [1750, 2672, 1522, 2977, 2314, 2049, 1882, 1820, 2469, 2693, 1005, 1016, 973, 2850, 2744, 2922, 1491, 1497, 1928, 1870, 1869, 1868, 1867, 1865, 1866],
  ];
  static const List<int> _classPrefix0 = [1522, 2748, 2049, 2054, 1590, 2639, 2726, 2810, 356];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2453];
  static const List<int> _classPrefix2 = [1522, 2314, 2142, 2748, 2049, 2639, 2726, 1577, 2867, 2811];
  static const List<int> _classPrefix3 = [..._classPrefix2, 2453];
  static const List<int> _classPrefix4 = [..._classPrefix0, 2454];
  static const List<int> _classPrefix5 = [..._classPrefix2, 2454];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4], [0, 5, 6, 3, 4], [0, 7, 8, 3, 4], [0, 9, 10, 3, 4], [11, 1, 2, 3, 4], [11, 5, 6, 3, 4],
    [11, 7, 8, 3, 4], [11, 9, 10, 3, 4],
  ];
}
