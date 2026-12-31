// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `avatar`.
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
    [2789, 2435, 2697],
    [1522, 2789, 2049, 2054, 383, 660, 662, 667, 2469, 2697, 1579, 2829, 2071, 1572, 2906, 2874, 697, 666, 661, 664, 668, 657, 659, 665, 663, 656, 658],
    [733, 2992, 2726, 2774, 201, 178, 2697, 2461, 2466, 2463, 1674, 1670, 1669, 1658, 1657, 1656, 1662, 1666, 1665, 1664, 1679, 1676, 1675, 1648, 1645, 1644, 1653, 1650, 1649],
    [2027, 2049, 2054, 2461, 367, 1672, 1671, 1655, 1654, 1661, 1660, 1678, 1647, 1652, 2697, 1005, 1022, 942, 2874, 2463, 1673, 1677, 1646, 1651],
    [1736, 1522, 2049, 2792],
    [2672, 2027, 2748, 1062, 2049, 2480, 2701, 1004, 997, 2233, 2241, 2269, 2266, 1505, 1500, 2464, 1562, 1470],
    [..._classPrefix2, 2781, 2740],
    [..._classPrefix1, 2780],
    [..._classPrefix1, 2779],
    [..._classPrefix1, 2778],
    [..._classPrefix1, 2777],
    [..._classPrefix1, 2766],
    _classPrefix3,
    [..._classPrefix2, 966, 2781, 2740],
    [..._classPrefix3, 2780],
    [..._classPrefix3, 2779],
    [..._classPrefix3, 2778],
    [..._classPrefix3, 2777],
    [..._classPrefix3, 2766],
    _classPrefix4,
    [..._classPrefix2, 983, 2781, 2740],
    [..._classPrefix4, 2780],
    [..._classPrefix4, 2779],
    [..._classPrefix4, 2778],
    [..._classPrefix4, 2777],
    [..._classPrefix4, 2766],
    _classPrefix5,
    [..._classPrefix2, 988, 2781, 2740],
    [..._classPrefix5, 2780],
    [..._classPrefix5, 2779],
    [..._classPrefix5, 2778],
    [..._classPrefix5, 2777],
    [..._classPrefix5, 2766],
  ];
  static const List<int> _classPrefix0 = [1735, 2672, 1522, 2748, 2049, 2054, 2726, 2711, 1005, 1022, 2874];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2741, 2047, 795, 770, 782, 806, 798, 1720, 1632];
  static const List<int> _classPrefix2 = [..._classPrefix0, 2047, 795, 770, 782, 806, 798, 1720, 1632];
  static const List<int> _classPrefix3 = [..._classPrefix1, 966];
  static const List<int> _classPrefix4 = [..._classPrefix1, 983];
  static const List<int> _classPrefix5 = [..._classPrefix1, 988];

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
