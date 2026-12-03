// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `badge`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `badge` (`dist/components/badge/badge.mjs`, index.mjs:3445).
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

  static RaftBadgeRecipeStyle resolve({
    RaftBadgeRecipeAppearance? appearance,
    RaftBadgeRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [appearance?.css, variant?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftBadgeRecipeStyle(root: s[0]);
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
    [..._classPrefix1, 926],
    [..._classPrefix1, 889],
    [..._classPrefix1, 937],
    [..._classPrefix1, 922],
    [..._classPrefix1, 907],
    [..._classPrefix1, 905],
    [
      ..._classPrefix0,
      2211,
      2704,
      2717,
      1389,
      470,
      388,
      389,
      129,
      1377,
      1371,
      1387,
      1380,
      1379,
      2598,
      2599,
      2601,
      2602,
      2600,
      2604,
      2603,
      1685,
      2170,
      1902,
      2521,
      1474,
      2606,
      2671,
      1885,
      1888,
      2496,
      2500,
      483,
      1410,
      1405,
      885,
      1479,
      2666,
    ],
    [..._classPrefix1, 927],
    [..._classPrefix1, 935],
    [..._classPrefix1, 893],
    [..._classPrefix3, 896],
    [..._classPrefix3, 890],
    _classPrefix3,
    [..._classPrefix3, 923],
    [..._classPrefix3, 908],
    [..._classPrefix3, 906],
    [..._classPrefix3, 887],
    [..._classPrefix3, 928],
    [..._classPrefix3, 936],
    [..._classPrefix3, 894],
    [..._classPrefix4, 2653, 1883, 1886, 1408, 1403],
    [..._classPrefix5, 2636],
    [..._classPrefix5, 2660],
    [..._classPrefix5, 2632],
    [..._classPrefix5, 2674],
    [..._classPrefix5, 2683],
    [..._classPrefix5, 2644],
  ];
  static const List<int> _classPrefix0 = [
    1879,
    2774,
    2020,
    2549,
    1897,
    1489,
    2302,
    2779,
    2451,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    1481,
    2638,
    2211,
    2704,
    2717,
    1389,
    470,
    388,
    389,
    129,
    1377,
    1371,
    1387,
    1380,
    1379,
    2598,
    2599,
    2601,
    2602,
    2600,
    2604,
    2603,
    1685,
    2170,
    1902,
    2521,
    1474,
    2606,
    2671,
    1885,
    1888,
    2496,
    2500,
    483,
    1410,
    1405,
  ];
  static const List<int> _classPrefix2 = [
    1879,
    1695,
    2774,
    2163,
    2020,
    2549,
    1897,
    1489,
    2302,
    2779,
    2511,
    2451,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix2,
    1481,
    2638,
    1482,
    2211,
    2704,
    2717,
    1389,
    473,
    470,
    388,
    389,
    129,
    1377,
    1371,
    1387,
    1380,
    1379,
    2598,
    2599,
    2601,
    2602,
    2600,
    2604,
    2603,
    2082,
    2124,
    2648,
    1409,
    1404,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix2,
    2211,
    2704,
    2717,
    1389,
    473,
    470,
    388,
    389,
    129,
    1377,
    1371,
    1387,
    1380,
    1379,
    2598,
    2599,
    2601,
    2602,
    2600,
    2604,
    2603,
    2082,
    2124,
    1479,
    2666,
    1480,
    934,
  ];
  static const List<int> _classPrefix5 = [
    ..._classPrefix4,
    1883,
    1886,
    1408,
    1403,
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
