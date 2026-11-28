// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dialogSheet`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftDialogSheetRecipe].
class RaftDialogSheetRecipeStyle {
  const RaftDialogSheetRecipeStyle({
    required this.content,
    required this.overlay,
    required this.header,
    required this.title,
    required this.commitSlot,
    required this.body,
    required this.barBody,
    required this.bodyEnd,
  });

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `overlay`.
  final RaftSlotStyle overlay;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `commitSlot`.
  final RaftSlotStyle commitSlot;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `barBody`.
  final RaftSlotStyle barBody;

  /// Slot `bodyEnd`.
  final RaftSlotStyle bodyEnd;

  Map<String, RaftSlotStyle> get slots => {
    'content': content,
    'overlay': overlay,
    'header': header,
    'title': title,
    'commitSlot': commitSlot,
    'body': body,
    'barBody': barBody,
    'bodyEnd': bodyEnd,
  };
}

/// raft-ui recipe `dialogSheet` (`dist/components/dialog/dialog-sheet-context.mjs`, index.mjs:862).
///
/// Used by: DialogBody, DialogHeader, DialogSheetContent, DialogTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDialogSheetRecipe {
  static const String recipeName = 'dialogSheet';
  static const List<String> slotNames = [
    'content',
    'overlay',
    'header',
    'title',
    'commitSlot',
    'body',
    'barBody',
    'bodyEnd',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static RaftDialogSheetRecipeStyle resolve({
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
    return RaftDialogSheetRecipeStyle(
      content: s[0],
      overlay: s[1],
      header: s[2],
      title: s[3],
      commitSlot: s[4],
      body: s[5],
      barBody: s[6],
      bodyEnd: s[7],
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
      1424,
      1890,
      2699,
      966,
      1928,
      1697,
      1956,
      2775,
      2023,
      2729,
      2518,
      2522,
      2417,
      2359,
      2728,
      1393,
      1401,
      1219,
      1354,
      1228,
      2185,
    ],
    [2726, 1393, 1401, 1219, 1349, 1223, 2185],
    [1425, 1664, 2549, 1897, 1491, 2456, 2428, 943, 955],
    [2163, 1426, 2731],
    [1425, 2549, 1897, 1402],
    [2145, 991, 2456, 2434, 1422, 2337],
    [938, 2306],
    [2195, 1402, 2670, 1481, 2647, 2653, 137],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
