// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageForwardedBundleGallery`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `count` axis of `messageForwardedBundleGallery`.
enum RaftMessageForwardedBundleGalleryRecipeCount {
  v1('1'),
  v2('2'),
  v3('3');

  const RaftMessageForwardedBundleGalleryRecipeCount(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMessageForwardedBundleGalleryRecipe].
class RaftMessageForwardedBundleGalleryRecipeStyle {
  const RaftMessageForwardedBundleGalleryRecipeStyle({
    required this.root,
    required this.row,
    required this.tile,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `row`.
  final RaftSlotStyle row;

  /// Slot `tile`.
  final RaftSlotStyle tile;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'row': row,
    'tile': tile,
  };
}

/// raft-ui recipe `messageForwardedBundleGallery` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:15019).
///
/// Used by: MessageForwardedBundleGallery, MessageForwardedBundleGalleryTile.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageForwardedBundleGalleryRecipe {
  static const String recipeName = 'messageForwardedBundleGallery';
  static const List<String> slotNames = ['root', 'row', 'tile'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['1', '2', '3'], null, true),
  ];

  static RaftMessageForwardedBundleGalleryRecipeStyle resolve({
    RaftMessageForwardedBundleGalleryRecipeCount? count,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [count?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftMessageForwardedBundleGalleryRecipeStyle(
      root: s[0],
      row: s[1],
      tile: s[2],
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
    [190, 2775, 2163],
    [1514, 1491],
    [424, 428, 426],
    [1514, 1491, 1515, 800, 231],
    [1514, 1491, 1516, 800, 231],
    [1514, 1491, 1517, 799, 230],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
    [0, 3, 2],
    [0, 4, 2],
    [0, 5, 2],
  ];
}
