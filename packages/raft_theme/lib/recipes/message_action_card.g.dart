// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageActionCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `tone` axis of `messageActionCard`.
enum RaftMessageActionCardRecipeTone {
  neutral('neutral'),
  primary('primary'),
  information('information'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftMessageActionCardRecipeTone(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMessageActionCardRecipe].
class RaftMessageActionCardRecipeStyle {
  const RaftMessageActionCardRecipeStyle({
    required this.root,
    required this.header,
    required this.headerIcon,
    required this.headerTitle,
    required this.headerDescription,
    required this.headerMeta,
    required this.headerStatus,
    required this.status,
    required this.collapseTrigger,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `headerIcon`.
  final RaftSlotStyle headerIcon;

  /// Slot `headerTitle`.
  final RaftSlotStyle headerTitle;

  /// Slot `headerDescription`.
  final RaftSlotStyle headerDescription;

  /// Slot `headerMeta`.
  final RaftSlotStyle headerMeta;

  /// Slot `headerStatus`.
  final RaftSlotStyle headerStatus;

  /// Slot `status`.
  final RaftSlotStyle status;

  /// Slot `collapseTrigger`.
  final RaftSlotStyle collapseTrigger;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'header': header,
    'headerIcon': headerIcon,
    'headerTitle': headerTitle,
    'headerDescription': headerDescription,
    'headerMeta': headerMeta,
    'headerStatus': headerStatus,
    'status': status,
    'collapseTrigger': collapseTrigger,
  };
}

/// raft-ui recipe `messageActionCard` (`dist/components/message-action-card/message-action-card.recipe.mjs`, index.mjs:14270).
///
/// Used by: MessageActionCard, MessageActionCardCollapseTrigger, MessageActionCardHeader, MessageActionCardHeaderDescription, MessageActionCardHeaderIcon, MessageActionCardHeaderMeta, MessageActionCardHeaderStatus, MessageActionCardHeaderTitle, MessageActionCardStatus.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageActionCardRecipe {
  static const String recipeName = 'messageActionCard';
  static const List<String> slotNames = [
    'root',
    'header',
    'headerIcon',
    'headerTitle',
    'headerDescription',
    'headerMeta',
    'headerStatus',
    'status',
    'collapseTrigger',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'tone',
      [
        'neutral',
        'primary',
        'information',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      null,
      true,
    ),
  ];

  static RaftMessageActionCardRecipeStyle resolve({
    RaftMessageActionCardRecipeTone? tone,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [tone?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftMessageActionCardRecipeStyle(
      root: s[0],
      header: s[1],
      headerIcon: s[2],
      headerTitle: s[3],
      headerDescription: s[4],
      headerMeta: s[5],
      headerStatus: s[6],
      status: s[7],
      collapseTrigger: s[8],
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
    [1622, 2193],
    [1425, 1899, 1491, 2325, 1585],
    [1425, 2549, 1897, 1902, 344, 2578, 2511, 896, 2653, 347],
    [2163, 1426, 2435],
    [938, 2190, 2647, 1480, 2653],
    [938, 1835, 2190, 1836, 1479, 2666, 1480, 2606, 2650],
    [2179, 2549, 2197, 2638, 1482, 2653],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
    ],
    [
      1425,
      2549,
      997,
      1897,
      1902,
      359,
      333,
      2181,
      1292,
      1449,
      1453,
      2203,
      165,
      2578,
      2511,
      2653,
      1817,
      1830,
      697,
      1457,
      1464,
      348,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      814,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      817,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      815,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      812,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      818,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      820,
    ],
    [
      1879,
      1702,
      1897,
      1490,
      2518,
      941,
      934,
      2310,
      2547,
      2638,
      1482,
      2653,
      860,
      859,
      855,
      823,
      825,
      829,
      813,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
    [0, 1, 2, 3, 4, 5, 6, 9, 8],
    [0, 1, 2, 3, 4, 5, 6, 10, 8],
    [0, 1, 2, 3, 4, 5, 6, 11, 8],
    [0, 1, 2, 3, 4, 5, 6, 12, 8],
    [0, 1, 2, 3, 4, 5, 6, 13, 8],
    [0, 1, 2, 3, 4, 5, 6, 14, 8],
    [0, 1, 2, 3, 4, 5, 6, 15, 8],
  ];
}
