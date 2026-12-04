// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `heading`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `level` axis of `heading` (default `1`).
enum RaftHeadingRecipeLevel {
  v1('1'),
  v2('2'),
  v3('3'),
  v4('4'),
  v5('5'),
  v6('6');

  const RaftHeadingRecipeLevel(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `heading`.
enum RaftHeadingRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  note('note'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftHeadingRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftHeadingRecipe].
class RaftHeadingRecipeStyle {
  const RaftHeadingRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `heading` (`dist/components/text/text.mjs`, index.mjs:16741).
///
/// Used by: TextHeading.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftHeadingRecipe {
  static const String recipeName = 'heading';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('level', ['1', '2', '3', '4', '5', '6'], '1', false),
    RaftRecipeAxis(
      'variant',
      [
        'default',
        'primary',
        'information',
        'note',
        'accent',
        'success',
        'warning',
        'danger',
      ],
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

  static RaftHeadingRecipeStyle resolve({
    RaftHeadingRecipeLevel? level,
    RaftHeadingRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([level?.css, variant?.css], states, tokens);
    return RaftHeadingRecipeStyle(base: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1962, 1494, 1495, 2679, 2663, 2735],
    [1962, 1494, 1495, 2663, 2735, 2679],
    [1962, 1494, 1495, 2663, 2735, 2668],
    [1962, 1494, 1495, 2663, 2735, 2691],
    [1962, 1494, 1495, 2663, 2735, 2681],
    [1962, 1494, 1495, 2663, 2735, 2664],
    [1962, 1494, 1495, 2663, 2735, 2705],
    [1962, 1494, 1495, 2663, 2735, 2713],
    [1962, 1494, 1495, 2663, 2735, 2675],
    [1962, 1494, 1495, 2679, 2650, 2735],
    [1962, 1494, 1495, 2650, 2735, 2679],
    [1962, 1494, 1495, 2650, 2735, 2668],
    [1962, 1494, 1495, 2650, 2735, 2691],
    [1962, 1494, 1495, 2650, 2735, 2681],
    [1962, 1494, 1495, 2650, 2735, 2664],
    [1962, 1494, 1495, 2650, 2735, 2705],
    [1962, 1494, 1495, 2650, 2735, 2713],
    [1962, 1494, 1495, 2650, 2735, 2675],
    [1962, 1494, 1495, 2679, 2661, 2735],
    [1962, 1494, 1495, 2661, 2735, 2679],
    [1962, 1494, 1495, 2661, 2735, 2668],
    [1962, 1494, 1495, 2661, 2735, 2691],
    [1962, 1494, 1495, 2661, 2735, 2681],
    [1962, 1494, 1495, 2661, 2735, 2664],
    [1962, 1494, 1495, 2661, 2735, 2705],
    [1962, 1494, 1495, 2661, 2735, 2713],
    [1962, 1494, 1495, 2661, 2735, 2675],
    [1962, 1494, 1495, 2679, 2660, 2734],
    [1962, 1494, 1495, 2660, 2734, 2679],
    [1962, 1494, 1495, 2660, 2734, 2668],
    [1962, 1494, 1495, 2660, 2734, 2691],
    [1962, 1494, 1495, 2660, 2734, 2681],
    [1962, 1494, 1495, 2660, 2734, 2664],
    [1962, 1494, 1495, 2660, 2734, 2705],
    [1962, 1494, 1495, 2660, 2734, 2713],
    [1962, 1494, 1495, 2660, 2734, 2675],
    [1962, 1494, 1495, 2679, 2649],
    [1962, 1494, 1495, 2649, 2679],
    [1962, 1494, 1495, 2649, 2668],
    [1962, 1494, 1495, 2649, 2691],
    [1962, 1494, 1495, 2649, 2681],
    [1962, 1494, 1495, 2649, 2664],
    [1962, 1494, 1495, 2649, 2705],
    [1962, 1494, 1495, 2649, 2713],
    [1962, 1494, 1495, 2649, 2675],
    [1962, 1494, 1495, 2679, 2717],
    [1962, 1494, 1495, 2717, 2679],
    [1962, 1494, 1495, 2717, 2668],
    [1962, 1494, 1495, 2717, 2691],
    [1962, 1494, 1495, 2717, 2681],
    [1962, 1494, 1495, 2717, 2664],
    [1962, 1494, 1495, 2717, 2705],
    [1962, 1494, 1495, 2717, 2713],
    [1962, 1494, 1495, 2717, 2675],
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
    [32],
    [33],
    [34],
    [35],
    [36],
    [37],
    [38],
    [39],
    [40],
    [41],
    [42],
    [43],
    [44],
    [45],
    [46],
    [47],
    [48],
    [49],
    [50],
    [51],
    [52],
    [53],
  ];
}
