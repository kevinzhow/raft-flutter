// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inputGroup`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `inputGroup` (`dist/components/input-group/input-group.mjs`, index.mjs:9360).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftInputGroupRecipeStyle resolve({
    RaftInputGroupRecipeSize? size,
    RaftInputGroupRecipeAlign? align,
    RaftInputGroupRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [size?.css, align?.css, variant?.css],
      states,
      tokens,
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1659,
      2511,
      1442,
      2797,
      2188,
      1926,
      1785,
      953,
      964,
      923,
      2679,
      2577,
      2750,
      1411,
      1416,
      1831,
      1774,
      1773,
      1772,
      1771,
      1769,
      1770,
      1728,
      2540,
      2328,
      549,
      2087,
      106,
      107,
      509,
      144,
      143,
    ],
    [..._classPrefix1, 498, 2433, 92, 91, 273, 271],
    [..._classPrefix3, 498, 2428],
    [2188, 2754],
    [
      2188,
      1443,
      945,
      2374,
      2322,
      2425,
      1730,
      2488,
      1494,
      2677,
      1493,
      2679,
      2385,
      1393,
      1403,
      1399,
    ],
    [..._classPrefix1, 2570, 548, 965, 907, 968],
    [..._classPrefix3, 2570, 550, 965, 907, 968],
    [..._classPrefix4, 2372, 92, 91, 273, 272],
    [..._classPrefix5, 2370],
    [..._classPrefix4, 2570, 548, 965, 907, 962],
    [..._classPrefix5, 2570, 550, 965, 907, 962],
    [
      1659,
      2511,
      1442,
      2797,
      2188,
      1926,
      1785,
      1725,
      2327,
      2531,
      953,
      964,
      923,
      2679,
      2577,
      2750,
      1411,
      1416,
      1831,
      1774,
      1773,
      1772,
      1771,
      1769,
      1770,
    ],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    2579,
    1926,
    1931,
    1508,
    2479,
    2563,
    2640,
    329,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2311];
  static const List<int> _classPrefix2 = [
    1442,
    2188,
    2017,
    2579,
    1926,
    2479,
    2563,
    1496,
    2696,
    2641,
  ];
  static const List<int> _classPrefix3 = [..._classPrefix2, 2311];
  static const List<int> _classPrefix4 = [..._classPrefix0, 2312];
  static const List<int> _classPrefix5 = [..._classPrefix2, 2312];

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
