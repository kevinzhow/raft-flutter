// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `banner`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `status` axis of `banner`.
enum RaftBannerRecipeStatus {
  default_('default'),
  destructive('destructive'),
  warning('warning'),
  info('info'),
  success('success');

  const RaftBannerRecipeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `banner` (default `md`).
enum RaftBannerRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftBannerRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftBannerRecipe].
class RaftBannerRecipeStyle {
  const RaftBannerRecipeStyle({
    required this.root,
    required this.title,
    required this.description,
    required this.action,
    required this.close,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `close`.
  final RaftSlotStyle close;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'title': title,
    'description': description,
    'action': action,
    'close': close,
  };
}

/// raft-ui recipe `banner` (`dist/components/banner/banner.mjs`, index.mjs:18885).
///
/// Used by: Banner, BannerAction, BannerClose, BannerDescription, BannerTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftBannerRecipe {
  static const String recipeName = 'banner';
  static const List<String> slotNames = [
    'root',
    'title',
    'description',
    'action',
    'close',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['default', 'destructive', 'warning', 'info', 'success'],
      null,
      true,
    ),
    RaftRecipeAxis('size', ['sm', 'md', 'lg'], 'md', false),
  ];

  static RaftBannerRecipeStyle resolve({
    RaftBannerRecipeStatus? status,
    RaftBannerRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [status?.css, size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftBannerRecipeStyle(
      root: s[0],
      title: s[1],
      description: s[2],
      action: s[3],
      close: s[4],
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
    [..._classPrefix1, 1504, 2454, 2468, 1736, 1732, 338, 348, 497, 2057, 1717],
    [2163, 2784, 2648, 2526, 1474, 985, 234],
    [2163, 2784, 1480, 2648, 985, 2525],
    [
      2193,
      1425,
      2549,
      1433,
      1897,
      1903,
      1491,
      2539,
      985,
      981,
      236,
      235,
      240,
      239,
      238,
      237,
      241,
    ],
    [990, 2526, 2539, 173, 163],
    [..._classPrefix2, 2455, 2470],
    [..._classPrefix2, 2456, 2471],
    [
      ..._classPrefix1,
      896,
      1504,
      2454,
      2468,
      1736,
      1732,
      338,
      348,
      497,
      2057,
      1717,
    ],
    [..._classPrefix3, 2455, 2470],
    [..._classPrefix3, 2456, 2471],
    [
      ..._classPrefix1,
      894,
      1504,
      2454,
      2468,
      1736,
      1732,
      338,
      348,
      497,
      2057,
      1717,
    ],
    [..._classPrefix4, 2455, 2470],
    [..._classPrefix4, 2456, 2471],
    [
      ..._classPrefix1,
      936,
      1504,
      2454,
      2468,
      1736,
      1732,
      338,
      348,
      497,
      2057,
      1717,
    ],
    [..._classPrefix5, 2455, 2470],
    [..._classPrefix5, 2456, 2471],
    [
      ..._classPrefix1,
      908,
      1504,
      2454,
      2468,
      1736,
      1732,
      338,
      348,
      497,
      2057,
      1717,
    ],
    [..._classPrefix6, 2455, 2470],
    [..._classPrefix6, 2456, 2471],
    [
      ..._classPrefix1,
      928,
      1504,
      2454,
      2468,
      1736,
      1732,
      338,
      348,
      497,
      2057,
      1717,
    ],
    [..._classPrefix7, 2455, 2470],
    [..._classPrefix7, 2456, 2471],
  ];
  static const List<int> _classPrefix0 = [
    1626,
    188,
    1514,
    1509,
    332,
    344,
    119,
    124,
    2775,
    1519,
    1899,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    2512,
    941,
    1481,
    2637,
    2648,
    2495,
    2498,
    2497,
    342,
    354,
    120,
    123,
    126,
    121,
    1735,
    1731,
    1719,
    1718,
    1712,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix0,
    1505,
    2512,
    941,
    1481,
    2637,
    2648,
    2495,
    2498,
    2497,
    1737,
    1733,
    342,
    349,
    354,
    339,
    120,
    123,
    126,
    121,
    1735,
    1731,
    1719,
    1718,
    1712,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 896];
  static const List<int> _classPrefix4 = [..._classPrefix2, 894];
  static const List<int> _classPrefix5 = [..._classPrefix2, 936];
  static const List<int> _classPrefix6 = [..._classPrefix2, 908];
  static const List<int> _classPrefix7 = [..._classPrefix2, 928];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [5, 1, 2, 3, 4],
    [6, 1, 2, 3, 4],
    [7, 1, 2, 3, 4],
    [8, 1, 2, 3, 4],
    [9, 1, 2, 3, 4],
    [10, 1, 2, 3, 4],
    [11, 1, 2, 3, 4],
    [12, 1, 2, 3, 4],
    [13, 1, 2, 3, 4],
    [14, 1, 2, 3, 4],
    [15, 1, 2, 3, 4],
    [16, 1, 2, 3, 4],
    [17, 1, 2, 3, 4],
    [18, 1, 2, 3, 4],
    [19, 1, 2, 3, 4],
    [20, 1, 2, 3, 4],
    [21, 1, 2, 3, 4],
  ];
}
