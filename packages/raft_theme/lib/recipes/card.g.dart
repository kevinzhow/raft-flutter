// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `card`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `card` (default `default`).
enum RaftCardRecipeVariant {
  default_('default'),
  option('option'),
  inset('inset');

  const RaftCardRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftCardRecipe].
class RaftCardRecipeStyle {
  const RaftCardRecipeStyle({
    required this.root,
    required this.header,
    required this.title,
    required this.leading,
    required this.description,
    required this.subtitle,
    required this.trailing,
    required this.content,
    required this.footer,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `leading`.
  final RaftSlotStyle leading;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `subtitle`.
  final RaftSlotStyle subtitle;

  /// Slot `trailing`.
  final RaftSlotStyle trailing;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'title': title,
    'leading': leading,
    'description': description,
    'subtitle': subtitle,
    'trailing': trailing,
    'content': content,
    'footer': footer,
  };
}

/// raft-ui recipe `card` (`dist/components/card/card.recipe.mjs`, index.mjs:4024).
///
/// Used by: Card, CardContent, CardDescription, CardFooter, CardHeader, CardLeading, CardSubtitle, CardTitle, CardTrailing.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftCardRecipe {
  static const String recipeName = 'card';
  static const List<String> slotNames = [
    'root',
    'header',
    'title',
    'leading',
    'description',
    'subtitle',
    'trailing',
    'content',
    'footer',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'option', 'inset'], 'default', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftCardRecipeStyle resolve({
    RaftCardRecipeVariant? variant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([variant?.css], states, tokens);
    return RaftCardRecipeStyle(
      root: s[0],
      header: s[1],
      title: s[2],
      leading: s[3],
      description: s[4],
      subtitle: s[5],
      trailing: s[6],
      content: s[7],
      footer: s[8],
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
    [1442, 2188, 1446, 2327, 2679, 2539, 951, 965, 923, 2577],
    [..._classPrefix0, 2340, 1734],
    [2553, 2188, 997, 1498, 2671, 1492, 2679],
    [999, 2551, 2553, 1442, 2579, 1926, 2569, 354, 349, 2163],
    [2554, 2188, 997, 1498, 2669, 2698, 2684],
    [2554, 2188, 997, 1498, 2669, 2698, 2679],
    [2553, 998, 1442, 2579, 1926, 2567, 1933],
    [2188, 2340],
    [..._classPrefix1, 972, 965, 2481, 2495],
    [1442, 2188, 1446, 2327, 2679, 2540, 953, 964, 923, 2577],
    [
      1648,
      1532,
      2188,
      814,
      1533,
      1928,
      1529,
      1745,
      1747,
      1746,
      1743,
      1744,
      1524,
      2339,
    ],
    [2553, 2188, 997, 2679, 1498, 2669, 1499],
    [2554, 2188, 997, 2698, 1498, 2678, 2684],
    [2554, 2188, 997, 2698, 2679, 1498, 2678],
    [2188, 2479, 2352],
    _classPrefix1,
    [..._classPrefix0, 2481, 2495],
    [2188, 972, 965, 2340, 1433],
  ];
  static const List<int> _classPrefix0 = [
    1648,
    1532,
    2188,
    814,
    1533,
    1928,
    1525,
    1529,
    1745,
    1747,
    1746,
    1743,
    1744,
  ];
  static const List<int> _classPrefix1 = [
    1442,
    2188,
    1508,
    1448,
    1926,
    1498,
    2670,
    2681,
    353,
    349,
    267,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [9, 10, 11, 3, 12, 13, 6, 14, 15],
    [0, 16, 2, 3, 4, 5, 6, 17, 8],
  ];
}
