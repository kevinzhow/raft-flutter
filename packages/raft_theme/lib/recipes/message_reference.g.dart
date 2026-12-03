// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageReference`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `messageReference` (`dist/components/message-item/message-reference.recipe.mjs`, index.mjs:12627).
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

  static RaftMessageReferenceRecipeStyle resolve({
    RaftMessageReferenceRecipeVariant? variant,
    bool? capped,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [variant?.css, capped?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [
      2020,
      2731,
      2535,
      2297,
      1464,
      480,
      470,
      469,
      125,
      1729,
      1727,
      1726,
      1728,
      1879,
      997,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      558,
      2671,
      2210,
      937,
      1885,
      1888,
      1827,
      700,
    ],
    [2163, 2731],
    [2484, 2549, 2695, 1479, 2661, 1925, 1480, 2650],
    [1879, 2566, 2549, 1897, 1902, 2537, 156, 155, 308, 307],
    [2395, 691, 178, 2690, 1879, 2563, 2549, 1897, 1902, 131],
    [2395, 691, 179, 2690, 1879, 2564, 2549, 1897, 1902, 345, 357],
    [
      2731,
      2535,
      2297,
      1464,
      480,
      470,
      469,
      125,
      1729,
      1727,
      1726,
      1728,
      1879,
      997,
      1896,
      1489,
      2451,
      2463,
      759,
      1734,
      678,
      1924,
      1482,
      2521,
      558,
      2671,
      2210,
      937,
      1885,
      1888,
      1827,
      700,
      2015,
    ],
    [
      1896,
      1489,
      2463,
      759,
      679,
      1920,
      2020,
      2731,
      2535,
      2210,
      2297,
      1464,
      480,
      470,
      469,
      125,
      1729,
      1727,
      1726,
      1728,
      1877,
      997,
      1474,
      2648,
      1363,
      1362,
      2734,
      1832,
    ],
    [
      1896,
      1489,
      2463,
      759,
      679,
      1920,
      2731,
      2535,
      2210,
      2297,
      1464,
      480,
      470,
      469,
      125,
      1729,
      1727,
      1726,
      1728,
      1877,
      997,
      1474,
      2648,
      1363,
      1362,
      2734,
      1832,
      2015,
    ],
    [..._classPrefix0, 887, 2648, 997, 1826, 699],
    [..._classPrefix1, 887, 2648, 997, 1826, 699, 2015],
    [..._classPrefix0, 906, 2648, 997, 1826, 699],
    [..._classPrefix1, 906, 2648, 997, 1826, 699, 2015],
    [..._classPrefix0, 908, 2648, 997, 1826, 699],
    [..._classPrefix1, 908, 2648, 997, 1826, 699, 2015],
    [..._classPrefix0, 998, 906, 2653],
    [..._classPrefix1, 998, 906, 2653, 2015],
    [..._classPrefix0, 993, 906, 2650],
    [..._classPrefix1, 993, 906, 2650, 2015],
  ];
  static const List<int> _classPrefix0 = [
    1879,
    2020,
    2731,
    2535,
    2210,
    2297,
    1464,
    470,
    469,
    125,
    1729,
    1727,
    1726,
    1728,
    1896,
    1489,
    2451,
    2463,
    759,
    1734,
    678,
    1924,
    1482,
    2521,
    558,
    473,
    488,
  ];
  static const List<int> _classPrefix1 = [
    1879,
    2731,
    2535,
    2210,
    2297,
    1464,
    470,
    469,
    125,
    1729,
    1727,
    1726,
    1728,
    1896,
    1489,
    2451,
    2463,
    759,
    1734,
    678,
    1924,
    1482,
    2521,
    558,
    473,
    488,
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
