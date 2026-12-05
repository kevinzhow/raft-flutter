// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageForwardedBundleGallery`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `count` axis of `messageForwardedBundleGallery`; `css` is the value as written in the raft-ui source.
enum RaftMessageForwardedBundleGalleryRecipeCount {
  v1('1'), v2('2'), v3('3');
  const RaftMessageForwardedBundleGalleryRecipeCount(this.css); final String css;
}

/// Resolved slots of [RaftMessageForwardedBundleGalleryRecipe].
class RaftMessageForwardedBundleGalleryRecipeStyle {
  const RaftMessageForwardedBundleGalleryRecipeStyle({
    required this.root, required this.row, required this.tile});
  final RaftSlotStyle root, row, tile;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'row': row, 'tile': tile};
}

/// raft-ui recipe `messageForwardedBundleGallery` (`dist/components/message-forwarded-bundle/message-forwarded-bundle.recipe.mjs`, index.mjs:15816).
///
/// Used by: MessageForwardedBundleGallery, MessageForwardedBundleGalleryTile.
abstract final class RaftMessageForwardedBundleGalleryRecipe {
  static const String recipeName = 'messageForwardedBundleGallery';
  static const List<String> slotNames = ['root', 'row', 'tile'];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('count', ['1', '2', '3'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageForwardedBundleGalleryRecipeStyle resolve({
    RaftMessageForwardedBundleGalleryRecipeCount? count, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([count?.css], states, tokens);
    return RaftMessageForwardedBundleGalleryRecipeStyle(root: s[0], row: s[1], tile: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [197, 2797, 2188],
    [1532, 1508],
    [426, 430, 428],
    [1532, 1508, 1533, 811, 238],
    [1532, 1508, 1534, 811, 238],
    [1532, 1508, 1535, 810, 237],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [0, 3, 2], [0, 4, 2], [0, 5, 2],
  ];
}
