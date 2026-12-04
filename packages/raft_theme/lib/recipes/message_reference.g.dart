// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageReference`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `messageReference` (default `muted`).
enum RaftMessageReferenceRecipeVariant {
  primary('primary'),
  secondary('secondary'),
  accent('accent'),
  muted('muted'),
  info('info'),
  link('link'),
  pending('pending'),
  unavailable('unavailable');

  const RaftMessageReferenceRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMessageReferenceRecipe].
class RaftMessageReferenceRecipeStyle {
  const RaftMessageReferenceRecipeStyle({
    required this.root,
    required this.chipLabel,
    required this.suffix,
    required this.icon,
    required this.indicator,
    required this.readMark,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `chipLabel`.
  final RaftSlotStyle chipLabel;

  /// Slot `suffix`.
  final RaftSlotStyle suffix;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `indicator`.
  final RaftSlotStyle indicator;

  /// Slot `readMark`.
  final RaftSlotStyle readMark;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'chipLabel': chipLabel,
    'suffix': suffix,
    'icon': icon,
    'indicator': indicator,
    'readMark': readMark,
  };
}

/// raft-ui recipe `messageReference` (`dist/components/message-item/message-reference.recipe.mjs`, index.mjs:13417).
///
/// Used by: MessageReferenceChip, MessageReferenceIcon, MessageReferenceIndicator, MessageReferenceLabel, MessageReferencePending, MessageReferenceReadMark, MessageReferenceSuffix, MessageReferenceText, MessageReferenceUnavailable.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageReferenceRecipe {
  static const String recipeName = 'messageReference';
  static const List<String> slotNames = [
    'root',
    'chipLabel',
    'suffix',
    'icon',
    'indicator',
    'readMark',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'variant',
      [
        'primary',
        'secondary',
        'accent',
        'muted',
        'info',
        'link',
        'pending',
        'unavailable',
      ],
      'muted',
      false,
    ),
    RaftRecipeAxis('capped', ['true', 'false'], null, true),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftMessageReferenceRecipeStyle resolve({
    RaftMessageReferenceRecipeVariant? variant,
    bool? capped,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [variant?.css, capped?.toString()],
      states,
      tokens,
    );
    return RaftMessageReferenceRecipeStyle(
      root: s[0],
      chipLabel: s[1],
      suffix: s[2],
      icon: s[3],
      indicator: s[4],
      readMark: s[5],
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
    [
      2046,
      2754,
      2565,
      2322,
      1481,
      483,
      473,
      472,
      128,
      1752,
      1750,
      1749,
      1751,
      1908,
      1008,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      562,
      2703,
      2236,
      948,
      1914,
      1917,
      1851,
      705,
    ],
    [2188, 2754],
    [2511, 2579, 2727, 1496, 2692, 1948, 1497, 2681],
    [1908, 2597, 2579, 1926, 1931, 2567, 161, 160, 313, 312],
    [2418, 697, 185, 2722, 1908, 2594, 2579, 1926, 1931, 134],
    [2418, 697, 186, 2722, 1908, 2595, 2579, 1926, 1931, 351, 362],
    [
      2754,
      2565,
      2322,
      1481,
      483,
      473,
      472,
      128,
      1752,
      1750,
      1749,
      1751,
      1908,
      1008,
      1925,
      1506,
      2476,
      2488,
      766,
      1757,
      684,
      1947,
      1499,
      2548,
      562,
      2703,
      2236,
      948,
      1914,
      1917,
      1851,
      705,
      2041,
    ],
    [
      1925,
      1506,
      2488,
      766,
      685,
      1943,
      2046,
      2754,
      2565,
      2236,
      2322,
      1481,
      483,
      473,
      472,
      128,
      1752,
      1750,
      1749,
      1751,
      1906,
      1008,
      1491,
      2679,
      1379,
      1378,
      2757,
      1856,
    ],
    [
      1925,
      1506,
      2488,
      766,
      685,
      1943,
      2754,
      2565,
      2236,
      2322,
      1481,
      483,
      473,
      472,
      128,
      1752,
      1750,
      1749,
      1751,
      1906,
      1008,
      1491,
      2679,
      1379,
      1378,
      2757,
      1856,
      2041,
    ],
    [..._classPrefix0, 898, 2679, 1008, 1850, 704],
    [..._classPrefix1, 898, 2679, 1008, 1850, 704, 2041],
    [..._classPrefix0, 917, 2679, 1008, 1850, 704],
    [..._classPrefix1, 917, 2679, 1008, 1850, 704, 2041],
    [..._classPrefix0, 919, 2679, 1008, 1850, 704],
    [..._classPrefix1, 919, 2679, 1008, 1850, 704, 2041],
    [..._classPrefix0, 1009, 917, 2684],
    [..._classPrefix1, 1009, 917, 2684, 2041],
    [..._classPrefix0, 1004, 917, 2681],
    [..._classPrefix1, 1004, 917, 2681, 2041],
  ];
  static const List<int> _classPrefix0 = [
    1908,
    2046,
    2754,
    2565,
    2236,
    2322,
    1481,
    473,
    472,
    128,
    1752,
    1750,
    1749,
    1751,
    1925,
    1506,
    2476,
    2488,
    766,
    1757,
    684,
    1947,
    1499,
    2548,
    562,
    476,
    491,
  ];
  static const List<int> _classPrefix1 = [
    1908,
    2754,
    2565,
    2236,
    2322,
    1481,
    473,
    472,
    128,
    1752,
    1750,
    1749,
    1751,
    1925,
    1506,
    2476,
    2488,
    766,
    1757,
    684,
    1947,
    1499,
    2548,
    562,
    476,
    491,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5],
    [6, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5],
    [7, 1, 2, 3, 4, 5],
    [8, 1, 2, 3, 4, 5],
    [7, 1, 2, 3, 4, 5],
    [9, 1, 2, 3, 4, 5],
    [10, 1, 2, 3, 4, 5],
    [9, 1, 2, 3, 4, 5],
    [11, 1, 2, 3, 4, 5],
    [12, 1, 2, 3, 4, 5],
    [11, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5],
    [14, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5],
    [14, 1, 2, 3, 4, 5],
    [13, 1, 2, 3, 4, 5],
    [15, 1, 2, 3, 4, 5],
    [16, 1, 2, 3, 4, 5],
    [15, 1, 2, 3, 4, 5],
    [17, 1, 2, 3, 4, 5],
    [18, 1, 2, 3, 4, 5],
    [17, 1, 2, 3, 4, 5],
  ];
}
