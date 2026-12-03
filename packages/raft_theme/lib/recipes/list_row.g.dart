// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `listRow`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `listRow` (`dist/components/list-row/list-row.recipe.mjs`, index.mjs:4052).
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

  static RaftListRowRecipeStyle resolve({
    RaftListRowRecipeVariant? variant,
    bool? interactive,
    bool? attached,
    bool? cell,
    bool? wrap,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [
        variant?.css,
        interactive?.toString(),
        attached?.toString(),
        cell?.toString(),
        wrap?.toString(),
      ],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
      bindings: _packBindings,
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
      bindings: _packBindings,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1425, 2163, 1429, 2302, 2512, 940, 954, 912, 2648],
    [..._classPrefix2, 2248, 2247, 2238, 2245, 2242],
    [1425, 2549, 1897, 1902, 2613, 349, 344, 1592, 1591],
    [1425, 2163, 1426, 1429, 1488],
    [1425, 2163, 1897, 1491],
    [2163, 1426, 2731, 2635, 1482, 1577, 2612],
    [2163, 1426, 2731, 2647, 1480, 2609],
    [2163, 1426, 2731, 2637, 2610, 2778, 2667],
    [2163, 2731, 1479, 2666, 1480, 2606, 2611],
    [2010, 2549, 2731, 2672, 2611],
    [1425, 2549, 1897, 1902, 2611, 349, 344],
    [2163, 1426, 2731, 2637, 2610],
    [..._classPrefix3, 2229, 2228, 694, 2226, 2227, 2245, 2242],
    [..._classPrefix5, 2248, 2247, 2238, 2245, 2242],
    [..._classPrefix4, 645],
    _classPrefix3,
    _classPrefix5,
    [..._classPrefix8, 2157, 2248, 2247, 2238, 2245, 2242],
    [..._classPrefix10, 2157, 2229, 2228, 694, 2226, 2227, 2245, 2242],
    [..._classPrefix11, 2248, 2247, 2238, 2245, 2242],
    [..._classPrefix9, 2229, 2228, 694, 2226, 2227, 2245, 2242],
    [..._classPrefix8, 850, 811, 861, 852, 839, 843, 826, 824, 645, 646],
    [..._classPrefix10, 646],
    _classPrefix11,
    _classPrefix9,
    [..._classPrefix12, 2248, 2247, 2238, 2245, 2242],
    [..._classPrefix13, 2229, 2228, 694, 2226, 2227, 2245, 2242],
    _classPrefix12,
    _classPrefix13,
  ];
  static const List<int> _classPrefix0 = [
    1641,
    1425,
    2775,
    2163,
    1897,
    1493,
    2470,
    2663,
    1481,
    2210,
    552,
    550,
    551,
    2609,
    553,
    2244,
    2243,
    2241,
    2240,
    1377,
    1370,
    1368,
    1369,
    777,
    769,
    767,
    768,
  ];
  static const List<int> _classPrefix1 = [
    ..._classPrefix0,
    2149,
    2385,
    2391,
    555,
  ];
  static const List<int> _classPrefix2 = [
    ..._classPrefix1,
    2484,
    2456,
    2725,
    1389,
    2297,
    1446,
    1447,
    1332,
  ];
  static const List<int> _classPrefix3 = [
    ..._classPrefix1,
    1936,
    2484,
    1895,
    934,
    2547,
    2297,
    500,
    501,
    502,
    2058,
    499,
    2415,
    2357,
    850,
    811,
    873,
    821,
    829,
    841,
    851,
    842,
    854,
    822,
    866,
    831,
    832,
    1443,
    1444,
    1331,
  ];
  static const List<int> _classPrefix4 = [
    ..._classPrefix2,
    850,
    811,
    861,
    852,
    839,
    843,
    826,
    824,
  ];
  static const List<int> _classPrefix5 = [..._classPrefix4, 644, 684];
  static const List<int> _classPrefix6 = [
    1641,
    1425,
    2775,
    2163,
    1897,
    1493,
    2663,
    1481,
    2210,
    552,
    550,
    551,
    2609,
    553,
    2244,
    2243,
    2241,
    2240,
    1377,
    1370,
    1368,
    1369,
    777,
    769,
    767,
    768,
    2462,
    554,
  ];
  static const List<int> _classPrefix7 = [
    ..._classPrefix6,
    2484,
    2456,
    2725,
    1389,
    2297,
    1446,
    1447,
    1332,
  ];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2428];
  static const List<int> _classPrefix9 = [
    ..._classPrefix6,
    1936,
    2484,
    1895,
    934,
    2547,
    2297,
    500,
    501,
    502,
    2058,
    499,
    2415,
    2357,
    850,
    811,
    873,
    821,
    829,
    841,
    851,
    842,
    854,
    822,
    866,
    831,
    832,
    1443,
    1444,
    1331,
  ];
  static const List<int> _classPrefix10 = [..._classPrefix9, 2428];
  static const List<int> _classPrefix11 = [
    ..._classPrefix7,
    850,
    811,
    861,
    852,
    839,
    843,
    826,
    824,
    644,
    684,
  ];
  static const List<int> _classPrefix12 = [
    ..._classPrefix0,
    2484,
    2456,
    2725,
    1389,
    2297,
    1446,
    1447,
    1332,
  ];
  static const List<int> _classPrefix13 = [
    ..._classPrefix0,
    1936,
    2484,
    1895,
    934,
    2547,
    2297,
    500,
    501,
    502,
    2058,
    499,
    2415,
    2357,
    850,
    811,
    873,
    821,
    829,
    841,
    851,
    842,
    854,
    822,
    866,
    831,
    832,
    1443,
    1444,
    1331,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    ..._combinationBlock0,
    [0, 13, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 13, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    ..._combinationBlock0,
    [0, 14, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 14, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    ..._combinationBlock1,
    [0, 16, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 16, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    ..._combinationBlock1,
    [0, 17, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 17, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 18, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 18, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 19, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 19, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 20, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 20, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 21, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 21, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 22, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 22, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 23, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 23, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 24, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 24, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    ..._combinationBlock2,
    ..._combinationBlock2,
    ..._combinationBlock3,
    ..._combinationBlock3,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [0, 12, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 12, 2, 3, 4, 5, 6, 11, 8, 9, 10],
  ];

  static const List<List<int>> _combinationBlock1 = [
    [0, 15, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 15, 2, 3, 4, 5, 6, 11, 8, 9, 10],
  ];

  static const List<List<int>> _combinationBlock2 = [
    [0, 25, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 25, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 26, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 26, 2, 3, 4, 5, 6, 11, 8, 9, 10],
  ];

  static const List<List<int>> _combinationBlock3 = [
    [0, 27, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 27, 2, 3, 4, 5, 6, 11, 8, 9, 10],
    [0, 28, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 28, 2, 3, 4, 5, 6, 11, 8, 9, 10],
  ];
}
