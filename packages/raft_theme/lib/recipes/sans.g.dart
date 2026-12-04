// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `sans`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `sans` (default `body`).
enum RaftSansRecipeSize {
  large('large'),
  body('body'),
  small('small'),
  caption('caption'),
  group('group');

  const RaftSansRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `sans`.
enum RaftSansRecipeVariant {
  default_('default'),
  primary('primary'),
  information('information'),
  note('note'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger'),
  muted('muted');

  const RaftSansRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftSansRecipe].
class RaftSansRecipeStyle {
  const RaftSansRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `sans` (`dist/components/text/text.mjs`, index.mjs:16756).
///
/// Used by: TextSans.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftSansRecipe {
  static const String recipeName = 'sans';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'size',
      ['large', 'body', 'small', 'caption', 'group'],
      'body',
      false,
    ),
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
        'muted',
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

  static RaftSansRecipeStyle resolve({
    RaftSansRecipeSize? size,
    RaftSansRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([size?.css, variant?.css], states, tokens);
    return RaftSansRecipeStyle(base: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1962, 1498, 1497, 2695, 2679],
    [1962, 1498, 1497, 2695, 2668],
    [1962, 1498, 1497, 2695, 2691],
    [1962, 1498, 1497, 2695, 2681],
    [1962, 1498, 1497, 2695, 2664],
    [1962, 1498, 1497, 2695, 2705],
    [1962, 1498, 1497, 2695, 2713],
    [1962, 1498, 1497, 2695, 2675],
    [1962, 1498, 1497, 2695, 2684],
    [1962, 1498, 1497, 2666, 2679],
    [1962, 1498, 1497, 2666, 2668],
    [1962, 1498, 1497, 2666, 2691],
    [1962, 1498, 1497, 2666, 2681],
    [1962, 1498, 1497, 2666, 2664],
    [1962, 1498, 1497, 2666, 2705],
    [1962, 1498, 1497, 2666, 2713],
    [1962, 1498, 1497, 2666, 2675],
    [1962, 1498, 1497, 2666, 2684],
    [1962, 1498, 1497, 2701, 2679],
    [1962, 1498, 1497, 2701, 2668],
    [1962, 1498, 1497, 2701, 2691],
    [1962, 1498, 1497, 2701, 2681],
    [1962, 1498, 1497, 2701, 2664],
    [1962, 1498, 1497, 2701, 2705],
    [1962, 1498, 1497, 2701, 2713],
    [1962, 1498, 1497, 2701, 2675],
    [1962, 1498, 1497, 2701, 2684],
    [1962, 1498, 1497, 2719, 2679],
    [1962, 1498, 1497, 2719, 2668],
    [1962, 1498, 1497, 2719, 2691],
    [1962, 1498, 1497, 2719, 2681],
    [1962, 1498, 1497, 2719, 2664],
    [1962, 1498, 1497, 2719, 2705],
    [1962, 1498, 1497, 2719, 2713],
    [1962, 1498, 1497, 2719, 2675],
    [1962, 1498, 1497, 2719, 2684],
    [1962, 1498, 2678, 1491, 2681],
    [1962, 1498, 2678, 1491, 2679],
    [1962, 1498, 2678, 1491, 2668],
    [1962, 1498, 2678, 1491, 2691],
    [1962, 1498, 2678, 1491, 2664],
    [1962, 1498, 2678, 1491, 2705],
    [1962, 1498, 2678, 1491, 2713],
    [1962, 1498, 2678, 1491, 2675],
    [1962, 1498, 2678, 1491, 2684],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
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
    [36],
    [40],
    [41],
    [42],
    [43],
    [44],
  ];
}
