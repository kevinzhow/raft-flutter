// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inputGroup`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `inputGroup` (default `lg`).
enum RaftInputGroupRecipeSize {
  md('md'),
  lg('lg');

  const RaftInputGroupRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `align` axis of `inputGroup` (default `inline-start`).
enum RaftInputGroupRecipeAlign {
  inlineStart('inline-start'),
  inlineEnd('inline-end');

  const RaftInputGroupRecipeAlign(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `variant` axis of `inputGroup` (default `default`).
enum RaftInputGroupRecipeVariant {
  default_('default'),
  container('container');

  const RaftInputGroupRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftInputGroupRecipe].
class RaftInputGroupRecipeStyle {
  const RaftInputGroupRecipeStyle({
    required this.root,
    required this.addon,
    required this.text,
    required this.textInner,
    required this.control,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `addon`.
  final RaftSlotStyle addon;

  /// Slot `text`.
  final RaftSlotStyle text;

  /// Slot `textInner`.
  final RaftSlotStyle textInner;

  /// Slot `control`.
  final RaftSlotStyle control;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'addon': addon,
    'text': text,
    'textInner': textInner,
    'control': control,
  };
}

/// raft-ui recipe `inputGroup` (`dist/components/input-group/input-group.mjs`, index.mjs:8576).
///
/// Used by: InputGroup, InputGroupAddon, InputGroupInput.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftInputGroupRecipe {
  static const String recipeName = 'inputGroup';
  static const List<String> slotNames = [
    'root',
    'addon',
    'text',
    'textInner',
    'control',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['md', 'lg'], 'lg', false),
    RaftRecipeAxis(
      'align',
      ['inline-start', 'inline-end'],
      'inline-start',
      false,
    ),
    RaftRecipeAxis('variant', ['default', 'container'], 'default', false),
  ];

  static RaftInputGroupRecipeStyle resolve({
    RaftInputGroupRecipeSize? size,
    RaftInputGroupRecipeAlign? align,
    RaftInputGroupRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [size?.css, align?.css, variant?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftInputGroupRecipeStyle(
      root: s[0],
      addon: s[1],
      text: s[2],
      textInner: s[3],
      control: s[4],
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
      1638,
      2484,
      1425,
      2775,
      2163,
      1897,
      1762,
      942,
      953,
      912,
      2648,
      2547,
      2727,
      1397,
      1400,
      1807,
      1751,
      1750,
      1749,
      1748,
      1746,
      1747,
      1690,
      2084,
      2513,
      2303,
      545,
      2063,
      104,
      105,
      506,
      2060,
      139,
      138,
    ],
    [
      1425,
      2549,
      1897,
      1902,
      1491,
      2454,
      2533,
      2607,
      324,
      2286,
      495,
      2408,
      92,
      91,
      265,
      263,
    ],
    [
      1425,
      2163,
      1993,
      2549,
      1897,
      2454,
      2533,
      1479,
      2665,
      2608,
      2286,
      495,
      2403,
    ],
    [2163, 2731],
    [
      2163,
      1426,
      934,
      2349,
      2297,
      2400,
      1707,
      2463,
      1477,
      2646,
      1476,
      2648,
      2360,
      1377,
      1387,
      1383,
    ],
    [
      1425,
      2549,
      1897,
      1902,
      1491,
      2454,
      2533,
      2607,
      324,
      2286,
      2540,
      544,
      954,
      896,
      957,
    ],
    [
      1425,
      2163,
      1993,
      2549,
      1897,
      2454,
      2533,
      1479,
      2665,
      2608,
      2286,
      2540,
      546,
      954,
      896,
      957,
    ],
    [
      1425,
      2549,
      1897,
      1902,
      1491,
      2454,
      2533,
      2607,
      324,
      2287,
      2347,
      92,
      91,
      265,
      264,
    ],
    [1425, 2163, 1993, 2549, 1897, 2454, 2533, 1479, 2665, 2608, 2287, 2345],
    [
      1425,
      2549,
      1897,
      1902,
      1491,
      2454,
      2533,
      2607,
      324,
      2287,
      2540,
      544,
      954,
      896,
      951,
    ],
    [
      1425,
      2163,
      1993,
      2549,
      1897,
      2454,
      2533,
      1479,
      2665,
      2608,
      2287,
      2540,
      546,
      954,
      896,
      951,
    ],
    [
      1638,
      2484,
      1425,
      2775,
      2163,
      1897,
      1762,
      1703,
      2302,
      2504,
      942,
      953,
      912,
      2648,
      2547,
      2727,
      1397,
      1400,
      1807,
      1751,
      1750,
      1749,
      1748,
      1746,
      1747,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4],
    [0, 5, 6, 3, 4],
    [0, 7, 8, 3, 4],
    [0, 9, 10, 3, 4],
    [11, 1, 2, 3, 4],
    [11, 5, 6, 3, 4],
    [11, 7, 8, 3, 4],
    [11, 9, 10, 3, 4],
  ];
}
