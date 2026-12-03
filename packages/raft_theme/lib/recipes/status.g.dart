// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `status`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `status` (default `default`).
enum RaftStatusRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  muted('muted'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftStatusRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `size` axis of `status` (default `md`).
enum RaftStatusRecipeSize {
  xs('xs'),
  sm('sm'),
  md('md'),
  lg('lg');

  const RaftStatusRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftStatusRecipe].
class RaftStatusRecipeStyle {
  const RaftStatusRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `status` (`dist/components/status/status.mjs`, index.mjs:4357).
///
/// Used by: Status.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftStatusRecipe {
  static const String recipeName = 'status';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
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
    RaftRecipeAxis('size', ['xs', 'sm', 'md', 'lg'], 'md', false),
  ];

  static RaftStatusRecipeStyle resolve({
    RaftStatusRecipeVariant? variant,
    RaftStatusRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [variant?.css, size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftStatusRecipeStyle(root: s[0]);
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
    [2484, 1878, 2549, 881, 959, 588, 2558, 2506, 940],
    [..._classPrefix0, 2563],
    [..._classPrefix0, 2564],
    [..._classPrefix0, 2574],
    [2484, 1878, 2549, 881, 959, 587, 2558, 2506, 940],
    [..._classPrefix1, 2563],
    [..._classPrefix1, 2564],
    [..._classPrefix1, 2574],
    [2484, 1878, 2549, 881, 959, 585, 2558, 2506, 940],
    [..._classPrefix2, 2563],
    [..._classPrefix2, 2564],
    [..._classPrefix2, 2574],
    [2484, 1878, 2549, 881, 959, 586, 2558, 2506, 940],
    [..._classPrefix3, 2563],
    [..._classPrefix3, 2564],
    [..._classPrefix3, 2574],
    [2484, 1878, 2549, 881, 959, 583, 2558, 2506, 940],
    [..._classPrefix4, 2563],
    [..._classPrefix4, 2564],
    [..._classPrefix4, 2574],
    [2484, 1878, 2549, 881, 959, 589, 2558, 2506, 940],
    [..._classPrefix5, 2563],
    [..._classPrefix5, 2564],
    [..._classPrefix5, 2574],
    [2484, 1878, 2549, 881, 959, 590, 2558, 2506, 940],
    [..._classPrefix6, 2563],
    [..._classPrefix6, 2564],
    [..._classPrefix6, 2574],
    [2484, 1878, 2549, 881, 959, 584, 2558, 2506, 940],
    [..._classPrefix7, 2563],
    [..._classPrefix7, 2564],
    [..._classPrefix7, 2574],
  ];
  static const List<int> _classPrefix0 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    588,
  ];
  static const List<int> _classPrefix1 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    587,
  ];
  static const List<int> _classPrefix2 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    585,
  ];
  static const List<int> _classPrefix3 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    586,
  ];
  static const List<int> _classPrefix4 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    583,
  ];
  static const List<int> _classPrefix5 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    589,
  ];
  static const List<int> _classPrefix6 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    590,
  ];
  static const List<int> _classPrefix7 = [
    2484,
    1878,
    2549,
    881,
    2507,
    942,
    959,
    584,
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
    [22],
    [23],
    [24],
    [25],
    [26],
    [27],
    [28],
    [29],
    [30],
    [31],
  ];
}
