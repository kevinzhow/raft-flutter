// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `mobileNavServer`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `mobileNavServer` (`dist/components/mobile-nav/mobile-nav-server.mjs`, index.mjs:26808).
///
/// Used by: MobileNavServerItem, MobileNavServerPopoverContent, MobileNavServerPopoverDestination, MobileNavServerPopoverDestinations, MobileNavServerPopoverGroup, MobileNavServerPopoverList, MobileNavServerPopoverRow, MobileNavServerPopoverRowBody, MobileNavServerPopoverRowDescription, MobileNavServerPopoverRowLabel.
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

  static RaftMobileNavServerRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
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
    [2533, 602, 82, 1298],
    [1425, 1429, 2768, 2163, 1992, 1954],
    [1425, 2145, 1429],
    [1425, 2156, 1426, 1429, 2311],
    [1425, 2549, 1429, 2311],
    [
      1425,
      2775,
      2549,
      993,
      2533,
      1897,
      2663,
      2297,
      2725,
      2160,
      1492,
      2511,
      2453,
      2481,
      1481,
      2637,
      1478,
      2648,
      1815,
      695,
      1440,
      766,
      468,
      470,
      323,
      356,
      81,
      80,
    ],
    [2163, 1426, 2731],
    [1425, 2163, 1426, 1429],
    [2163, 2731, 1479, 2666, 1480, 2650],
    [1514, 2549, 1526, 798, 1489, 2311, 1039, 1038],
    [
      2484,
      1425,
      2163,
      993,
      2533,
      1429,
      1897,
      1902,
      2297,
      2725,
      1489,
      2511,
      2450,
      2468,
      1481,
      2647,
      1478,
      2648,
      1815,
      695,
      1440,
      468,
      476,
      470,
      488,
      317,
      318,
      128,
      132,
      130,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
  ];
}
