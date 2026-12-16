// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `avatar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `type` axis of `avatar`; `css` is the value as written in the raft-ui source.
enum RaftAvatarRecipeType {
  agent('agent'), human('human'), server('server');
  const RaftAvatarRecipeType(this.css); final String css;
}

/// `size` axis of `avatar`; `css` is the value as written in the raft-ui source.
enum RaftAvatarRecipeSize {
  xl('xl'), lg('lg'), md('md'), sm('sm'), xs('xs'), v2xs('2xs'), v3xs('3xs');
  const RaftAvatarRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftAvatarRecipe].
class RaftAvatarRecipeStyle {
  const RaftAvatarRecipeStyle({
    required this.root, required this.image, required this.fallback, required this.badge, required this.dot,
    required this.group, required this.groupButton});
  final RaftSlotStyle root, image, fallback, badge, dot, group, groupButton;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'image': image, 'fallback': fallback, 'badge': badge, 'dot': dot, 'group': group,
    'groupButton': groupButton};
}

/// raft-ui recipe `avatar` (`dist/components/avatar/avatar.mjs`, index.mjs:12938).
///
/// Used by: Avatar, AvatarBadge, AvatarFallback, AvatarGroup, AvatarGroupButton, AvatarGroupCount, AvatarImage.
abstract final class RaftAvatarRecipe {
  static const String recipeName = 'avatar';
  static const List<String> slotNames = ['root', 'image', 'fallback', 'badge', 'dot', 'group', 'groupButton'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('type', ['agent', 'human', 'server'], null, true),
    RaftRecipeAxis('size', ['xl', 'lg', 'md', 'sm', 'xs', '2xs', '3xs'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAvatarRecipeStyle resolve({
    RaftAvatarRecipeType? type_, RaftAvatarRecipeSize? size, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([type_?.css, size?.css], states, tokens);
    return RaftAvatarRecipeStyle(
      root: s[0], image: s[1], fallback: s[2], badge: s[3], dot: s[4], group: s[5], groupButton: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    _classPrefix1,
    [2782, 2431, 2690],
    [1518, 2782, 2045, 2050, 381, 658, 660, 665, 2465, 2690, 1575, 2822, 2067, 1568, 2899, 2867, 693, 664, 659, 662, 666, 655, 657, 663, 661, 654, 656],
    [729, 2985, 2719, 2767, 200, 177, 2690, 2457, 2462, 2459, 1670, 1666, 1665, 1654, 1653, 1652, 1658, 1662, 1661, 1660, 1675, 1672, 1671, 1644, 1641, 1640, 1649, 1646, 1645],
    [2023, 2045, 2050, 2457, 365, 1668, 1667, 1651, 1650, 1657, 1656, 1674, 1643, 1648, 2690, 1001, 1018, 938, 2867, 2459, 1669, 1673, 1642, 1647],
    [1732, 1518, 2045, 2785],
    [2665, 2023, 2741, 1058, 2045, 2476, 2694, 1000, 993, 2229, 2237, 2265, 2262, 1501, 1496, 2460, 1558, 1466],
    [..._classPrefix2, 2774, 2733],
    [..._classPrefix1, 2773],
    [..._classPrefix1, 2772],
    [..._classPrefix1, 2771],
    [..._classPrefix1, 2770],
    [..._classPrefix1, 2759],
    _classPrefix3,
    [..._classPrefix2, 962, 2774, 2733],
    [..._classPrefix3, 2773],
    [..._classPrefix3, 2772],
    [..._classPrefix3, 2771],
    [..._classPrefix3, 2770],
    [..._classPrefix3, 2759],
    _classPrefix4,
    [..._classPrefix2, 979, 2774, 2733],
    [..._classPrefix4, 2773],
    [..._classPrefix4, 2772],
    [..._classPrefix4, 2771],
    [..._classPrefix4, 2770],
    [..._classPrefix4, 2759],
    _classPrefix5,
    [..._classPrefix2, 984, 2774, 2733],
    [..._classPrefix5, 2773],
    [..._classPrefix5, 2772],
    [..._classPrefix5, 2771],
    [..._classPrefix5, 2770],
    [..._classPrefix5, 2759],
  ];
  static const List<int> _classPrefix0 = [1731, 2665, 1518, 2741, 2045, 2050, 2719, 2704, 1001, 1018, 2867];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2734, 2043, 791, 766, 778, 802, 794, 1716, 1628];
  static const List<int> _classPrefix2 = [..._classPrefix0, 2043, 791, 766, 778, 802, 794, 1716, 1628];
  static const List<int> _classPrefix3 = [..._classPrefix1, 962];
  static const List<int> _classPrefix4 = [..._classPrefix1, 979];
  static const List<int> _classPrefix5 = [..._classPrefix1, 984];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6], [7, 1, 2, 3, 4, 5, 6], [8, 1, 2, 3, 4, 5, 6], [9, 1, 2, 3, 4, 5, 6],
    [10, 1, 2, 3, 4, 5, 6], [11, 1, 2, 3, 4, 5, 6], [11, 1, 2, 3, 4, 5, 6], [12, 1, 2, 3, 4, 5, 6],
    [13, 1, 2, 3, 4, 5, 6], [14, 1, 2, 3, 4, 5, 6], [15, 1, 2, 3, 4, 5, 6], [16, 1, 2, 3, 4, 5, 6],
    [17, 1, 2, 3, 4, 5, 6], [18, 1, 2, 3, 4, 5, 6], [18, 1, 2, 3, 4, 5, 6], [19, 1, 2, 3, 4, 5, 6],
    [20, 1, 2, 3, 4, 5, 6], [21, 1, 2, 3, 4, 5, 6], [22, 1, 2, 3, 4, 5, 6], [23, 1, 2, 3, 4, 5, 6],
    [24, 1, 2, 3, 4, 5, 6], [25, 1, 2, 3, 4, 5, 6], [25, 1, 2, 3, 4, 5, 6], [26, 1, 2, 3, 4, 5, 6],
    [27, 1, 2, 3, 4, 5, 6], [28, 1, 2, 3, 4, 5, 6], [29, 1, 2, 3, 4, 5, 6], [30, 1, 2, 3, 4, 5, 6],
    [31, 1, 2, 3, 4, 5, 6], [32, 1, 2, 3, 4, 5, 6], [32, 1, 2, 3, 4, 5, 6], [33, 1, 2, 3, 4, 5, 6],
  ];
}
