// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `status`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `status` (`dist/components/status/status.mjs`, index.mjs:4551).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftStatusRecipeStyle resolve({
    RaftStatusRecipeVariant? variant,
    RaftStatusRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([variant?.css, size?.css], states, tokens);
    return RaftStatusRecipeStyle(root: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2511, 1907, 2579, 892, 970, 593, 2589, 2533, 951],
    [..._classPrefix0, 2594],
    [..._classPrefix0, 2595],
    [..._classPrefix0, 2605],
    [2511, 1907, 2579, 892, 970, 592, 2589, 2533, 951],
    [..._classPrefix1, 2594],
    [..._classPrefix1, 2595],
    [..._classPrefix1, 2605],
    [2511, 1907, 2579, 892, 970, 590, 2589, 2533, 951],
    [..._classPrefix2, 2594],
    [..._classPrefix2, 2595],
    [..._classPrefix2, 2605],
    [2511, 1907, 2579, 892, 970, 591, 2589, 2533, 951],
    [..._classPrefix3, 2594],
    [..._classPrefix3, 2595],
    [..._classPrefix3, 2605],
    [2511, 1907, 2579, 892, 970, 588, 2589, 2533, 951],
    [..._classPrefix4, 2594],
    [..._classPrefix4, 2595],
    [..._classPrefix4, 2605],
    [2511, 1907, 2579, 892, 970, 594, 2589, 2533, 951],
    [..._classPrefix5, 2594],
    [..._classPrefix5, 2595],
    [..._classPrefix5, 2605],
    [2511, 1907, 2579, 892, 970, 595, 2589, 2533, 951],
    [..._classPrefix6, 2594],
    [..._classPrefix6, 2595],
    [..._classPrefix6, 2605],
    [2511, 1907, 2579, 892, 970, 589, 2589, 2533, 951],
    [..._classPrefix7, 2594],
    [..._classPrefix7, 2595],
    [..._classPrefix7, 2605],
  ];
  static const List<int> _classPrefix0 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    593,
  ];
  static const List<int> _classPrefix1 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    592,
  ];
  static const List<int> _classPrefix2 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    590,
  ];
  static const List<int> _classPrefix3 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    591,
  ];
  static const List<int> _classPrefix4 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    588,
  ];
  static const List<int> _classPrefix5 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    594,
  ];
  static const List<int> _classPrefix6 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    595,
  ];
  static const List<int> _classPrefix7 = [
    2511,
    1907,
    2579,
    892,
    2534,
    953,
    970,
    589,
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
