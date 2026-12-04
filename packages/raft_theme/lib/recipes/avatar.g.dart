// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `avatar`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `avatar` (`dist/components/avatar/avatar.mjs`, index.mjs:12672).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftAvatarRecipeStyle resolve({
    RaftAvatarRecipeType? type_,
    RaftAvatarRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([type_?.css, size?.css], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    _classPrefix1,
    [2620, 2299, 2534],
    [
      1442,
      2620,
      1926,
      1931,
      354,
      627,
      629,
      634,
      2327,
      2534,
      1498,
      2658,
      1948,
      1491,
      2735,
      2703,
      662,
      633,
      628,
      631,
      635,
      624,
      626,
      632,
      630,
      623,
      625,
    ],
    [
      697,
      2811,
      2563,
      2605,
      183,
      164,
      2534,
      2319,
      2324,
      2321,
      1590,
      1586,
      1585,
      1574,
      1573,
      1572,
      1578,
      1582,
      1581,
      1580,
      1595,
      1592,
      1591,
      1564,
      1561,
      1560,
      1569,
      1566,
      1565,
    ],
    [
      1908,
      1926,
      1931,
      2319,
      339,
      1588,
      1587,
      1571,
      1570,
      1577,
      1576,
      1594,
      1563,
      1568,
      2534,
      953,
      970,
      892,
      2703,
      2321,
      1589,
      1593,
      1562,
      1567,
    ],
    [1646, 1442, 1926, 2623],
    [
      2511,
      1908,
      2579,
      1008,
      1926,
      2336,
      2538,
      952,
      945,
      2104,
      2113,
      2141,
      2138,
      1424,
      1419,
      2322,
      1481,
      1392,
    ],
    [..._classPrefix2, 2612, 2573],
    [..._classPrefix1, 2611],
    [..._classPrefix1, 2610],
    [..._classPrefix1, 2609],
    [..._classPrefix1, 2608],
    [..._classPrefix1, 2597],
    _classPrefix3,
    [..._classPrefix2, 916, 2612, 2573],
    [..._classPrefix3, 2611],
    [..._classPrefix3, 2610],
    [..._classPrefix3, 2609],
    [..._classPrefix3, 2608],
    [..._classPrefix3, 2597],
    _classPrefix4,
    [..._classPrefix2, 932, 2612, 2573],
    [..._classPrefix4, 2611],
    [..._classPrefix4, 2610],
    [..._classPrefix4, 2609],
    [..._classPrefix4, 2608],
    [..._classPrefix4, 2597],
    _classPrefix5,
    [..._classPrefix2, 936, 2612, 2573],
    [..._classPrefix5, 2611],
    [..._classPrefix5, 2610],
    [..._classPrefix5, 2609],
    [..._classPrefix5, 2608],
    [..._classPrefix5, 2597],
  ];
  static const List<int> _classPrefix0 = [
    1645,
    2511,
    1442,
    2579,
    1926,
    1931,
    2563,
    2548,
    953,
    970,
    2703,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    2574,
    1924,
    754,
    729,
    741,
    765,
    757,
    1631,
    1548,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix0,
    1924,
    754,
    729,
    741,
    765,
    757,
    1631,
    1548,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix1, 916];
  static const List<int> _classPrefix4 = [..._classPrefix1, 932];
  static const List<int> _classPrefix5 = [..._classPrefix1, 936];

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
