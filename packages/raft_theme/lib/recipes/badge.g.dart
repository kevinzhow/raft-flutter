// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `badge`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `appearance` axis of `badge` (default `solid`).
enum RaftBadgeRecipeAppearance {
  solid('solid'),
  soft('soft'),
  outline('outline');

  const RaftBadgeRecipeAppearance(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `badge` (default `default`).
enum RaftBadgeRecipeVariant {
  default_('default'),
  primary('primary'),
  you('you'),
  busy('busy'),
  information('information'),
  muted('muted'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftBadgeRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftBadgeRecipe].
class RaftBadgeRecipeStyle {
  const RaftBadgeRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `badge` (`dist/components/badge/badge.mjs`, index.mjs:3619).
///
/// Used by: Badge.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftBadgeRecipe {
  static const String recipeName = 'badge';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['solid', 'soft', 'outline'], 'solid', false),
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
        'you',
        'busy',
        'information',
        'muted',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      'default',
      false,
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

  static RaftBadgeRecipeStyle resolve({
    RaftBadgeRecipeAppearance? appearance,
    RaftBadgeRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [appearance?.css, variant?.css],
      states,
      tokens,
    );
    return RaftBadgeRecipeStyle(root: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [..._classPrefix1, 937],
    [..._classPrefix1, 900],
    [..._classPrefix1, 948],
    [..._classPrefix1, 933],
    [..._classPrefix1, 918],
    [..._classPrefix1, 916],
    [
      ..._classPrefix0,
      2237,
      2736,
      473,
      391,
      392,
      132,
      1393,
      1387,
      1403,
      1396,
      1395,
      2631,
      2632,
      2634,
      2635,
      2633,
      2637,
      2636,
      1708,
      2195,
      1931,
      2548,
      1491,
      2639,
      2703,
      1914,
      1917,
      2523,
      2527,
      486,
      1426,
      1421,
      896,
      1496,
      2697,
    ],
    [..._classPrefix1, 938],
    [..._classPrefix1, 946],
    [..._classPrefix1, 904],
    [..._classPrefix3, 907],
    [..._classPrefix3, 901],
    _classPrefix3,
    [..._classPrefix3, 934],
    [..._classPrefix3, 919],
    [..._classPrefix3, 917],
    [..._classPrefix3, 898],
    [..._classPrefix3, 939],
    [..._classPrefix3, 947],
    [..._classPrefix3, 905],
    [..._classPrefix4, 2684, 1912, 1915, 1424, 1419],
    [..._classPrefix5, 2668],
    [..._classPrefix5, 2691],
    [..._classPrefix5, 2664],
    [..._classPrefix5, 2705],
    [..._classPrefix5, 2713],
    [..._classPrefix5, 2675],
  ];
  static const List<int> _classPrefix0 = [
    1908,
    2796,
    2046,
    2579,
    1926,
    1506,
    2327,
    2801,
    2476,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    1498,
    2670,
    2237,
    2736,
    473,
    391,
    392,
    132,
    1393,
    1387,
    1403,
    1396,
    1395,
    2631,
    2632,
    2634,
    2635,
    2633,
    2637,
    2636,
    1708,
    2195,
    1931,
    2548,
    1491,
    2639,
    2703,
    1914,
    1917,
    2523,
    2527,
    486,
    1426,
    1421,
  ];
  static const List<int> _classPrefix2 = [
    1908,
    1718,
    2796,
    2188,
    2046,
    2579,
    1926,
    1506,
    2327,
    2801,
    2538,
    2476,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix2,
    1498,
    2670,
    1499,
    2237,
    2736,
    476,
    473,
    391,
    392,
    132,
    1393,
    1387,
    1403,
    1396,
    1395,
    2631,
    2632,
    2634,
    2635,
    2633,
    2637,
    2636,
    2105,
    2143,
    2679,
    1425,
    1420,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix2,
    2237,
    2736,
    476,
    473,
    391,
    392,
    132,
    1393,
    1387,
    1403,
    1396,
    1395,
    2631,
    2632,
    2634,
    2635,
    2633,
    2637,
    2636,
    2105,
    2143,
    1496,
    2697,
    1497,
    945,
  ];
  static const List<int> _classPrefix5 = [
    ..._classPrefix4,
    1912,
    1915,
    1424,
    1419,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
    [2],
    [3],
    [4],
    [5],
    [6],
    [7],
    [8],
    [9],
    [10],
    [11],
    [12],
    [13],
    [14],
    [15],
    [16],
    [17],
    [18],
    [19],
    [20],
    [21],
    [20],
    [20],
    [22],
    [20],
    [23],
    [24],
    [25],
    [26],
  ];
}
