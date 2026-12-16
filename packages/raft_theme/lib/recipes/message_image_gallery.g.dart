// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageImageGallery`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `count` axis of `messageImageGallery`; `css` is the value as written in the raft-ui source.
enum RaftMessageImageGalleryRecipeCount {
  v1('1'), v2('2'), v3('3');
  const RaftMessageImageGalleryRecipeCount(this.css); final String css;
}

/// `fit` axis of `messageImageGallery`; `css` is the value as written in the raft-ui source.
enum RaftMessageImageGalleryRecipeFit {
  cover('cover'), contain('contain');
  const RaftMessageImageGalleryRecipeFit(this.css); final String css;
}

/// Resolved slots of [RaftMessageImageGalleryRecipe].
class RaftMessageImageGalleryRecipeStyle {
  const RaftMessageImageGalleryRecipeStyle({
    required this.root, required this.row, required this.item, required this.media, required this.overlay,
    required this.preview, required this.action});
  final RaftSlotStyle root, row, item, media, overlay, preview, action;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'row': row, 'item': item, 'media': media, 'overlay': overlay, 'preview': preview,
    'action': action};
}

/// raft-ui recipe `messageImageGallery` (`dist/components/message-attachment/message-image-gallery.recipe.mjs`, index.mjs:15996).
///
/// Used by: MessageImageGallery, MessageImageGalleryAction, MessageImageGalleryItem, MessageImageGalleryMedia, MessageImageGalleryOverlay, MessageImageGalleryPreview, MessageImageGalleryRow.
abstract final class RaftMessageImageGalleryRecipe {
  static const String recipeName = 'messageImageGallery';
  static const List<String> slotNames = ['root', 'row', 'item', 'media', 'overlay', 'preview', 'action'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('count', ['1', '2', '3'], null, true),
    RaftRecipeAxis('single', ['true', 'false'], 'false', false),
    RaftRecipeAxis('laidOut', ['true', 'false'], null, true),
    RaftRecipeAxis('fit', ['cover', 'contain'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageImageGalleryRecipeStyle resolve({
    RaftMessageImageGalleryRecipeCount? count, bool? single, bool? laidOut,
    RaftMessageImageGalleryRecipeFit? fit, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([count?.css, single?.toString(), laidOut?.toString(), fit?.css], states, tokens);
    return RaftMessageImageGalleryRecipeStyle(
      root: s[0], row: s[1], item: s[2], media: s[3], overlay: s[4], preview: s[5], action: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [215, 2970, 2168, 2786],
    [1611, 1584],
    _classPrefix0,
    [997, 2782],
    [729, 2025, 1518, 2045, 2050, 975],
    [729, 2025, 1938, 2460, 1540, 1541],
    [729, 2993, 1925, 2045, 2050, 1566, 1718, 2674, 1033, 2765, 2694, 1001, 1015, 969, 2843, 1945, 738, 2460, 1558, 503],
    [..._classPrefix0, 454],
    [..._classPrefix0, 453, 451],
    _classPrefix1,
    [..._classPrefix1, 454],
    [..._classPrefix1, 453, 451],
    _classPrefix2,
    [..._classPrefix2, 454],
    [..._classPrefix2, 453, 451],
    _classPrefix3,
    [..._classPrefix3, 454],
    [..._classPrefix3, 453, 451],
    [1611, 1584, 1612],
    [1611, 1584, 1613],
    [1611, 1584, 1614],
  ];
  static const List<int> _classPrefix0 = [1744, 2665, 2465, 2858, 999, 1013, 952, 2022, 2969, 2150, 2053, 2695];
  static const List<int> _classPrefix1 = [..._classPrefix0, 452, 456];
  static const List<int> _classPrefix2 = [1744, 2665, 2465, 2858, 2696, 999, 1013, 952];
  static const List<int> _classPrefix3 = [..._classPrefix2, 452, 456];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(72, [
    RaftRecipeCombinationColumn([], [0]),
    RaftRecipeCombinationColumn([(stride: 18, options: 4)], [1, 18, 19, 20]),
    RaftRecipeCombinationColumn([(stride: 9, options: 2), (stride: 3, options: 3), (stride: 1, options: 3)], [2, 7, 8, 9, 10, 11, 2, 7, 8, 12, 13, 14, 15, 16, 17, 12, 13, 14]),
    RaftRecipeCombinationColumn([], [3]),
    RaftRecipeCombinationColumn([], [4]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
  ]);
}
