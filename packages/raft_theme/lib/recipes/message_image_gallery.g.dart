// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageImageGallery`.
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

/// raft-ui recipe `messageImageGallery` (`dist/components/message-attachment/message-image-gallery.recipe.mjs`, index.mjs:16001).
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
    [216, 2977, 2172, 2793],
    [1615, 1588],
    _classPrefix0,
    [1001, 2789],
    [733, 2029, 1522, 2049, 2054, 979],
    [733, 2029, 1942, 2464, 1544, 1545],
    [733, 3000, 1929, 2049, 2054, 1570, 1722, 2681, 1037, 2772, 2701, 1005, 1019, 973, 2850, 1949, 742, 2464, 1562, 505],
    [..._classPrefix0, 456],
    [..._classPrefix0, 455, 453],
    _classPrefix1,
    [..._classPrefix1, 456],
    [..._classPrefix1, 455, 453],
    _classPrefix2,
    [..._classPrefix2, 456],
    [..._classPrefix2, 455, 453],
    _classPrefix3,
    [..._classPrefix3, 456],
    [..._classPrefix3, 455, 453],
    [1615, 1588, 1616],
    [1615, 1588, 1617],
    [1615, 1588, 1618],
  ];
  static const List<int> _classPrefix0 = [1748, 2672, 2469, 2865, 1003, 1017, 956, 2026, 2976, 2154, 2057, 2702];
  static const List<int> _classPrefix1 = [..._classPrefix0, 454, 458];
  static const List<int> _classPrefix2 = [1748, 2672, 2469, 2865, 2703, 1003, 1017, 956];
  static const List<int> _classPrefix3 = [..._classPrefix2, 454, 458];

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
