// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `avatar`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `type` axis of `avatar`.
enum RaftAvatarRecipeType {
  agent('agent'),
  human('human'),
  server('server');

  const RaftAvatarRecipeType(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `avatar`.
enum RaftAvatarRecipeSize {
  xl('xl'),
  lg('lg'),
  md('md'),
  sm('sm'),
  xs('xs'),
  v2xs('2xs'),
  v3xs('3xs');

  const RaftAvatarRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftAvatarRecipe].
class RaftAvatarRecipeStyle {
  const RaftAvatarRecipeStyle({
    required this.root,
    required this.image,
    required this.fallback,
    required this.badge,
    required this.dot,
    required this.group,
    required this.groupButton,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `image`.
  final RaftSlotStyle image;

  /// Slot `fallback`.
  final RaftSlotStyle fallback;

  /// Slot `badge`.
  final RaftSlotStyle badge;

  /// Slot `dot`.
  final RaftSlotStyle dot;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `groupButton`.
  final RaftSlotStyle groupButton;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'image': image,
    'fallback': fallback,
    'badge': badge,
    'dot': dot,
    'group': group,
    'groupButton': groupButton,
  };
}

/// raft-ui recipe `avatar` (`dist/components/avatar/avatar.mjs`, index.mjs:11884).
///
/// Used by: Avatar, AvatarBadge, AvatarFallback, AvatarGroup, AvatarGroupButton, AvatarGroupCount, AvatarImage.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftAvatarRecipe {
  static const String recipeName = 'avatar';
  static const List<String> slotNames = [
    'root',
    'image',
    'fallback',
    'badge',
    'dot',
    'group',
    'groupButton',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('type', ['agent', 'human', 'server'], null, true),
    RaftRecipeAxis(
      'size',
      ['xl', 'lg', 'md', 'sm', 'xs', '2xs', '3xs'],
      null,
      true,
    ),
  ];

  static RaftAvatarRecipeStyle resolve({
    RaftAvatarRecipeType? type_,
    RaftAvatarRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [type_?.css, size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftAvatarRecipeStyle(
      root: s[0],
      image: s[1],
      fallback: s[2],
      badge: s[3],
      dot: s[4],
      group: s[5],
      groupButton: s[6],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classList0,
    [2588, 2274, 2507],
    [
      1425,
      2588,
      1897,
      1902,
      348,
      621,
      623,
      628,
      2302,
      2507,
      1481,
      2625,
      1925,
      1474,
      2703,
      2671,
      656,
      627,
      622,
      625,
      629,
      618,
      620,
      626,
      624,
      617,
      619,
    ],
    [
      691,
      2797,
      2533,
      2574,
      176,
      159,
      2507,
      2294,
      2299,
      2296,
      1571,
      1567,
      1566,
      1555,
      1554,
      1553,
      1559,
      1563,
      1562,
      1561,
      1576,
      1573,
      1572,
      1545,
      1542,
      1541,
      1550,
      1547,
      1546,
    ],
    [
      1879,
      1897,
      1902,
      2294,
      334,
      1569,
      1568,
      1552,
      1551,
      1558,
      1557,
      1575,
      1544,
      1549,
      2507,
      942,
      959,
      881,
      2671,
      2296,
      1570,
      1574,
      1543,
      1548,
    ],
    [1625, 1425, 1897, 2590],
    [
      2484,
      1879,
      2549,
      997,
      1897,
      2311,
      2511,
      941,
      934,
      2081,
      2090,
      2122,
      2118,
      2725,
      1408,
      1403,
      2297,
      1464,
      1376,
    ],
    [
      1624,
      2484,
      1425,
      2549,
      1897,
      1902,
      2533,
      2521,
      942,
      959,
      2671,
      2581,
      2543,
    ],
    [..._classList0, 2580],
    [..._classList0, 2579],
    [..._classList0, 2578],
    [..._classList0, 2577],
    [..._classList0, 2566],
    _classList13,
    [
      1624,
      2484,
      1425,
      2549,
      1897,
      1902,
      2533,
      2521,
      942,
      959,
      2671,
      905,
      2581,
      2543,
    ],
    [..._classList13, 2580],
    [..._classList13, 2579],
    [..._classList13, 2578],
    [..._classList13, 2577],
    [..._classList13, 2566],
    _classList20,
    [
      1624,
      2484,
      1425,
      2549,
      1897,
      1902,
      2533,
      2521,
      942,
      959,
      2671,
      921,
      2581,
      2543,
    ],
    [..._classList20, 2580],
    [..._classList20, 2579],
    [..._classList20, 2578],
    [..._classList20, 2577],
    [..._classList20, 2566],
    _classList27,
    [
      1624,
      2484,
      1425,
      2549,
      1897,
      1902,
      2533,
      2521,
      942,
      959,
      2671,
      925,
      2581,
      2543,
    ],
    [..._classList27, 2580],
    [..._classList27, 2579],
    [..._classList27, 2578],
    [..._classList27, 2577],
    [..._classList27, 2566],
  ];
  static const List<int> _classList0 = [
    1624,
    2484,
    1425,
    2549,
    1897,
    1902,
    2533,
    2521,
    942,
    959,
    2671,
    2544,
  ];
  static const List<int> _classList13 = [..._classList0, 905];
  static const List<int> _classList20 = [..._classList0, 921];
  static const List<int> _classList27 = [..._classList0, 925];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
    [7, 1, 2, 3, 4, 5, 6],
    [8, 1, 2, 3, 4, 5, 6],
    [9, 1, 2, 3, 4, 5, 6],
    [10, 1, 2, 3, 4, 5, 6],
    [11, 1, 2, 3, 4, 5, 6],
    [11, 1, 2, 3, 4, 5, 6],
    [12, 1, 2, 3, 4, 5, 6],
    [13, 1, 2, 3, 4, 5, 6],
    [14, 1, 2, 3, 4, 5, 6],
    [15, 1, 2, 3, 4, 5, 6],
    [16, 1, 2, 3, 4, 5, 6],
    [17, 1, 2, 3, 4, 5, 6],
    [18, 1, 2, 3, 4, 5, 6],
    [18, 1, 2, 3, 4, 5, 6],
    [19, 1, 2, 3, 4, 5, 6],
    [20, 1, 2, 3, 4, 5, 6],
    [21, 1, 2, 3, 4, 5, 6],
    [22, 1, 2, 3, 4, 5, 6],
    [23, 1, 2, 3, 4, 5, 6],
    [24, 1, 2, 3, 4, 5, 6],
    [25, 1, 2, 3, 4, 5, 6],
    [25, 1, 2, 3, 4, 5, 6],
    [26, 1, 2, 3, 4, 5, 6],
    [27, 1, 2, 3, 4, 5, 6],
    [28, 1, 2, 3, 4, 5, 6],
    [29, 1, 2, 3, 4, 5, 6],
    [30, 1, 2, 3, 4, 5, 6],
    [31, 1, 2, 3, 4, 5, 6],
    [32, 1, 2, 3, 4, 5, 6],
    [32, 1, 2, 3, 4, 5, 6],
    [33, 1, 2, 3, 4, 5, 6],
  ];
}
