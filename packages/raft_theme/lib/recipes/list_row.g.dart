// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `listRow`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `listRow` (default `default`).
enum RaftListRowRecipeVariant {
  default_('default'),
  plain('plain'),
  entry('entry');

  const RaftListRowRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftListRowRecipe].
class RaftListRowRecipeStyle {
  const RaftListRowRecipeStyle({
    required this.group,
    required this.root,
    required this.icon,
    required this.body,
    required this.line,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.meta,
    required this.value,
    required this.chevron,
  });

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `line`.
  final RaftSlotStyle line;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `subtitle`.
  final RaftSlotStyle subtitle;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  /// Slot `value`.
  final RaftSlotStyle value;

  /// Slot `chevron`.
  final RaftSlotStyle chevron;

  Map<String, RaftSlotStyle> get slots => {
    'group': group,
    'root': root,
    'icon': icon,
    'body': body,
    'line': line,
    'title': title,
    'subtitle': subtitle,
    'description': description,
    'meta': meta,
    'value': value,
    'chevron': chevron,
  };
}

/// raft-ui recipe `listRow` (`dist/components/list-row/list-row.recipe.mjs`, index.mjs:4241).
///
/// Used by: ListRow, ListRowBody, ListRowBottom, ListRowChevron, ListRowDescription, ListRowGroup, ListRowIcon, ListRowMeta, ListRowSubtitle, ListRowTitle, ListRowTop, ListRowValue.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftListRowRecipe {
  static const String recipeName = 'listRow';
  static const List<String> slotNames = [
    'group',
    'root',
    'icon',
    'body',
    'line',
    'title',
    'subtitle',
    'description',
    'meta',
    'value',
    'chevron',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'plain', 'entry'], 'default', false),
    RaftRecipeAxis('interactive', ['true', 'false'], 'true', false),
    RaftRecipeAxis('attached', ['true', 'false'], 'false', false),
    RaftRecipeAxis('cell', ['false', 'true'], 'false', false),
    RaftRecipeAxis('wrap', ['true', 'false'], 'false', false),
  ];

  static const List<RaftRecipePackBinding> _packBindings = [
    RaftRecipePackBinding(
      'group',
      'border-top-left-radius',
      RaftRecipeTokenKind.number,
      'radius.container',
    ),
    RaftRecipePackBinding(
      'group',
      'border-top-right-radius',
      RaftRecipeTokenKind.number,
      'radius.container',
    ),
    RaftRecipePackBinding(
      'group',
      'border-bottom-left-radius',
      RaftRecipeTokenKind.number,
      'radius.container',
    ),
    RaftRecipePackBinding(
      'group',
      'border-bottom-right-radius',
      RaftRecipeTokenKind.number,
      'radius.container',
    ),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
    bindings: _packBindings,
  );

  static RaftListRowRecipeStyle resolve({
    RaftListRowRecipeVariant? variant,
    bool? interactive,
    bool? attached,
    bool? cell,
    bool? wrap,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [
        variant?.css,
        interactive?.toString(),
        attached?.toString(),
        cell?.toString(),
        wrap?.toString(),
      ],
      states,
      tokens,
    );
    return RaftListRowRecipeStyle(
      group: s[0],
      root: s[1],
      icon: s[2],
      body: s[3],
      line: s[4],
      title: s[5],
      subtitle: s[6],
      description: s[7],
      meta: s[8],
      value: s[9],
      chevron: s[10],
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
    [1442, 2188, 1446, 2327, 2539, 951, 965, 923, 2679],
    [..._classPrefix2, 2273, 2272, 2263, 2270, 2267],
    [1442, 2579, 1926, 1931, 2646, 355, 349, 1612, 1611, 1610],
    [1442, 2188, 1443, 1446, 1505],
    [1442, 2188, 1926, 1508],
    [2188, 1443, 2754, 2667, 1499, 1596, 2645],
    [2188, 1443, 2754, 2678, 1497, 2642],
    [2188, 1443, 2754, 2669, 2643, 2800, 2698],
    [2188, 2754, 1496, 2697, 1497, 2639, 2644],
    [2034, 2579, 2754, 2704, 2644],
    [1442, 2579, 1926, 1931, 2644, 355, 349],
    [2188, 1443, 2754, 2669, 2643],
    [..._classPrefix3, 2255, 2254, 2252, 2253, 2270, 2267],
    [..._classPrefix5, 2273, 2272, 2263, 2270, 2267],
    [..._classPrefix4, 651],
    _classPrefix3,
    _classPrefix5,
    [..._classPrefix8, 2179, 2273, 2272, 2263, 2270, 2267],
    [..._classPrefix10, 2179, 2255, 2254, 2252, 2253, 2270, 2267],
    [..._classPrefix11, 2273, 2272, 2263, 2270, 2267],
    [..._classPrefix9, 2255, 2254, 2252, 2253, 2270, 2267],
    [..._classPrefix8, 862, 823, 873, 864, 849, 855, 838, 836, 651, 652],
    [..._classPrefix10, 652],
    _classPrefix11,
    _classPrefix9,
    [..._classPrefix13, 2273, 2272, 2263, 2270, 2267],
    [..._classPrefix14, 2255, 2254, 2252, 2253, 2270, 2267],
    _classPrefix13,
    _classPrefix14,
  ];
  static const List<int> _classPrefix0 = [
    1662,
    1442,
    2797,
    2188,
    1926,
    1510,
    2694,
    1498,
    2236,
    556,
    554,
    555,
    2642,
    557,
    2269,
    2268,
    2266,
    2265,
    1393,
    1386,
    1384,
    1385,
    782,
    776,
    774,
    775,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    2183,
    2506,
    2423,
    2424,
    559,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix1,
    2511,
    2481,
    2322,
    1463,
    1464,
    1348,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix1,
    1959,
    2511,
    1924,
    945,
    2577,
    2322,
    503,
    504,
    505,
    2084,
    502,
    2440,
    2382,
    862,
    823,
    884,
    833,
    841,
    852,
    863,
    854,
    866,
    834,
    1460,
    1461,
    1347,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix2,
    862,
    823,
    873,
    864,
    849,
    855,
    838,
    836,
  ];
  static const List<int> _classPrefix5 = [..._classPrefix4, 650, 690];
  static const List<int> _classPrefix6 = [..._classPrefix0, 2487, 558];
  static const List<int> _classPrefix7 = [
    ..._classPrefix6,
    2511,
    2481,
    2322,
    1463,
    1464,
    1348,
  ];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2453];
  static const List<int> _classPrefix9 = [
    ..._classPrefix6,
    1959,
    2511,
    1924,
    945,
    2577,
    2322,
    503,
    504,
    505,
    2084,
    502,
    2440,
    2382,
    862,
    823,
    884,
    833,
    841,
    852,
    863,
    854,
    866,
    834,
    1460,
    1461,
    1347,
  ];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2453];
  static const List<int> _classPrefix11 = [
    ..._classPrefix7,
    862,
    823,
    873,
    864,
    849,
    855,
    838,
    836,
    650,
    690,
  ];
  static const List<int> _classPrefix12 = [
    1662,
    1442,
    2797,
    2188,
    1926,
    1510,
    2495,
    2694,
    1498,
    2236,
    556,
    554,
    555,
    2642,
    557,
    2269,
    2268,
    2266,
    2265,
    1393,
    1386,
    1384,
    1385,
    782,
    776,
    774,
    775,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix12,
    2511,
    2481,
    2322,
    1463,
    1464,
    1348,
  ];
  static const List<int> _classPrefix14 = [
    ..._classPrefix12,
    1959,
    2511,
    1924,
    945,
    2577,
    2322,
    503,
    504,
    505,
    2084,
    502,
    2440,
    2382,
    862,
    823,
    884,
    833,
    841,
    852,
    863,
    854,
    866,
    834,
    1460,
    1461,
    1347,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(48, [
    RaftRecipeCombinationColumn([], [0]),
    RaftRecipeCombinationColumn(
      [
        (stride: 16, options: 3),
        (stride: 8, options: 2),
        (stride: 4, options: 2),
        (stride: 2, options: 2),
      ],
      [
        1,
        12,
        13,
        12,
        14,
        15,
        16,
        15,
        17,
        18,
        19,
        20,
        21,
        22,
        23,
        24,
        25,
        26,
        25,
        26,
        27,
        28,
        27,
        28,
      ],
    ),
    RaftRecipeCombinationColumn([], [2]),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([(stride: 1, options: 2)], [7, 11]),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([], [10]),
  ]);
}
