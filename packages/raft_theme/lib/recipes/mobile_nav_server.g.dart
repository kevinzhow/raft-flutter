// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `mobileNavServer`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMobileNavServerRecipe].
class RaftMobileNavServerRecipeStyle {
  const RaftMobileNavServerRecipeStyle({
    required this.item,
    required this.content,
    required this.scroll,
    required this.list,
    required this.group,
    required this.row,
    required this.rowLabel,
    required this.rowBody,
    required this.rowDescription,
    required this.destinations,
    required this.destination,
  });

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `scroll`.
  final RaftSlotStyle scroll;

  /// Slot `list`.
  final RaftSlotStyle list;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `row`.
  final RaftSlotStyle row;

  /// Slot `rowLabel`.
  final RaftSlotStyle rowLabel;

  /// Slot `rowBody`.
  final RaftSlotStyle rowBody;

  /// Slot `rowDescription`.
  final RaftSlotStyle rowDescription;

  /// Slot `destinations`.
  final RaftSlotStyle destinations;

  /// Slot `destination`.
  final RaftSlotStyle destination;

  Map<String, RaftSlotStyle> get slots => {
    'item': item,
    'content': content,
    'scroll': scroll,
    'list': list,
    'group': group,
    'row': row,
    'rowLabel': rowLabel,
    'rowBody': rowBody,
    'rowDescription': rowDescription,
    'destinations': destinations,
    'destination': destination,
  };
}

/// raft-ui recipe `mobileNavServer` (`dist/components/mobile-nav/mobile-nav-server.mjs`, index.mjs:27563).
///
/// Used by: MobileNavServerItem, MobileNavServerPopoverContent, MobileNavServerPopoverDestination, MobileNavServerPopoverDestinations, MobileNavServerPopoverGroup, MobileNavServerPopoverList, MobileNavServerPopoverRow, MobileNavServerPopoverRowBody, MobileNavServerPopoverRowLabel, MobileNavServerPopoverRowSubtitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMobileNavServerRecipe {
  static const String recipeName = 'mobileNavServer';
  static const List<String> slotNames = [
    'item',
    'content',
    'scroll',
    'list',
    'group',
    'row',
    'rowLabel',
    'rowBody',
    'rowDescription',
    'destinations',
    'destination',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftMobileNavServerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMobileNavServerRecipeStyle(
      item: s[0],
      content: s[1],
      scroll: s[2],
      list: s[3],
      group: s[4],
      row: s[5],
      rowLabel: s[6],
      rowBody: s[7],
      rowDescription: s[8],
      destinations: s[9],
      destination: s[10],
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
    [2563, 607, 82, 1314],
    [1442, 1446, 2789, 2188, 2016, 1978],
    [1442, 2166, 1446],
    [1442, 2178, 1443, 1446, 2336],
    [1442, 2579, 1446, 2336],
    [
      1442,
      2797,
      2579,
      1004,
      2563,
      1926,
      2694,
      2322,
      2185,
      1509,
      2538,
      2478,
      2508,
      1498,
      2669,
      1495,
      2679,
      1839,
      700,
      1457,
      773,
      471,
      473,
      328,
      361,
      81,
      80,
    ],
    [2188, 1443, 2754],
    [1442, 2188, 1443, 1446],
    [2188, 2754, 1496, 2697, 1497, 2681],
    [1532, 2579, 1544, 809, 1506, 2336, 1051, 1050],
    [
      2511,
      1442,
      2188,
      1004,
      2563,
      1446,
      1926,
      1931,
      2322,
      1506,
      2538,
      2475,
      2493,
      1498,
      2678,
      1495,
      2679,
      1839,
      700,
      1457,
      471,
      479,
      473,
      491,
      322,
      323,
      131,
      135,
      133,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
