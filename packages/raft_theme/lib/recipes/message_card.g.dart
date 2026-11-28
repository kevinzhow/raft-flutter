// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftMessageCardRecipe].
class RaftMessageCardRecipeStyle {
  const RaftMessageCardRecipeStyle({
    required this.source,
    required this.sourceIcon,
    required this.sourceName,
    required this.sourceHost,
    required this.sourceHostText,
    required this.sourceFooter,
    required this.body,
    required this.eyebrow,
    required this.title,
    required this.heading,
    required this.meta,
    required this.actions,
    required this.actionRow,
    required this.actionGroup,
    required this.inset,
    required this.popover,
  });

  /// Slot `source`.
  final RaftSlotStyle source;

  /// Slot `sourceIcon`.
  final RaftSlotStyle sourceIcon;

  /// Slot `sourceName`.
  final RaftSlotStyle sourceName;

  /// Slot `sourceHost`.
  final RaftSlotStyle sourceHost;

  /// Slot `sourceHostText`.
  final RaftSlotStyle sourceHostText;

  /// Slot `sourceFooter`.
  final RaftSlotStyle sourceFooter;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `eyebrow`.
  final RaftSlotStyle eyebrow;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `heading`.
  final RaftSlotStyle heading;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `actionRow`.
  final RaftSlotStyle actionRow;

  /// Slot `actionGroup`.
  final RaftSlotStyle actionGroup;

  /// Slot `inset`.
  final RaftSlotStyle inset;

  /// Slot `popover`.
  final RaftSlotStyle popover;

  Map<String, RaftSlotStyle> get slots => {
    'source': source,
    'sourceIcon': sourceIcon,
    'sourceName': sourceName,
    'sourceHost': sourceHost,
    'sourceHostText': sourceHostText,
    'sourceFooter': sourceFooter,
    'body': body,
    'eyebrow': eyebrow,
    'title': title,
    'heading': heading,
    'meta': meta,
    'actions': actions,
    'actionRow': actionRow,
    'actionGroup': actionGroup,
    'inset': inset,
    'popover': popover,
  };
}

/// raft-ui recipe `messageCard` (`dist/components/message-embed/message-embed.recipe.mjs`, index.mjs:7740).
///
/// Used by: AppLinkCardActions, AppLinkCardBody, AppLinkCardEyebrow, AppLinkCardHeader, AppLinkCardHost, AppLinkCardIcon, AppLinkCardMeta, AppLinkCardName, AppLinkCardPlaceholder, AppLinkCardTitle, CoachMarkContent, MessageActionCardActions, MessageActionCardContent, MessageActionCardHeader, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport, PreviewCardActions, PreviewCardArrow, PreviewCardBody, PreviewCardContent, PreviewCardDescription, PreviewCardEyebrow, PreviewCardFooter, PreviewCardHeader, PreviewCardMeta, PreviewCardPopup, PreviewCardSeparator, PreviewCardTitle, PreviewCardTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageCardRecipe {
  static const String recipeName = 'messageCard';
  static const List<String> slotNames = [
    'source',
    'sourceIcon',
    'sourceName',
    'sourceHost',
    'sourceHostText',
    'sourceFooter',
    'body',
    'eyebrow',
    'title',
    'heading',
    'meta',
    'actions',
    'actionRow',
    'actionGroup',
    'inset',
    'popover',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static RaftMessageCardRecipeStyle resolve({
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
    return RaftMessageCardRecipeStyle(
      source: s[0],
      sourceIcon: s[1],
      sourceName: s[2],
      sourceHost: s[3],
      sourceHostText: s[4],
      sourceFooter: s[5],
      body: s[6],
      eyebrow: s[7],
      title: s[8],
      heading: s[9],
      meta: s[10],
      actions: s[11],
      actionRow: s[12],
      actionGroup: s[13],
      inset: s[14],
      popover: s[15],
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
    [1425, 2163, 1897, 1490, 943, 954, 2454, 2468, 1481, 2638, 2653],
    [1879, 2567, 2549, 1897, 1902, 156, 155, 308, 307],
    [2163, 2731, 1482, 2648],
    [1425, 2163, 1896, 859, 848, 830],
    [2163, 2731],
    [1939, 2731, 961, 954, 2454, 2468, 1481, 2638, 2653],
    [1425, 2163, 1429, 1490, 2314],
    [1939, 2731, 1479, 2666, 2653],
    [1939, 1933, 1481, 2672, 1474, 2648, 415, 411, 416, 413, 414, 412],
    [1481, 2672, 1474, 2648],
    [1425, 2163, 1433, 1897, 1504, 1511, 1939, 1481, 2637, 2653],
    [1425, 1433, 1897, 1903, 1491, 2454, 2326],
    [1425, 1433, 1897, 1903, 1491],
    [1425, 2163, 2020, 1433, 1897, 1903, 1491, 2188],
    [2314],
    [2766, 1992],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
