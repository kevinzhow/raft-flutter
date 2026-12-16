// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `files`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftFilesRecipe].
class RaftFilesRecipeStyle {
  const RaftFilesRecipeStyle({
    required this.panel, required this.viewport, required this.list, required this.row, required this.rowOpen,
    required this.thumbnail, required this.image, required this.content, required this.name_,
    required this.meta, required this.metaItem, required this.actions});
  final RaftSlotStyle
    panel, viewport, list, row, rowOpen, thumbnail, image, content, name_, meta, metaItem, actions;
  Map<String, RaftSlotStyle> get slots => {
    'panel': panel, 'viewport': viewport, 'list': list, 'row': row, 'rowOpen': rowOpen,
    'thumbnail': thumbnail, 'image': image, 'content': content, 'name': name_, 'meta': meta,
    'metaItem': metaItem, 'actions': actions};
}

/// raft-ui recipe `files` (`dist/components/files/files.recipe.mjs`, index.mjs:18797).
///
/// Used by: FileActions, FileContent, FileImage, FileMeta, FileMetaItem, FileName, FileRow, FileRowOpen, FileThumbnail, FilesList, FilesPanel, FilesViewport.
abstract final class RaftFilesRecipe {
  static const String recipeName = 'files';
  static const List<String> slotNames = [
    'panel', 'viewport', 'list', 'row', 'rowOpen', 'thumbnail', 'image', 'content', 'name', 'meta',
    'metaItem', 'actions'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFilesRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftFilesRecipeStyle(
      panel: s[0], viewport: s[1], list: s[2], row: s[3], rowOpen: s[4], thumbnail: s[5], image: s[6],
      content: s[7], name_: s[8], meta: s[9], metaItem: s[10], actions: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2288, 1519, 1523, 968, 2843],
    [2288, 1519],
    [1518, 1523, 1586, 2624, 2648, 2128],
    [1742, 1518, 2970, 2310, 1588, 2632, 2045, 2695, 999, 1013, 969, 2647, 2579, 2516, 2737, 642, 1857, 1918, 1858],
    [1518, 2310, 1519, 1588, 2858, 1550, 1552, 2045, 2460, 1551],
    [1518, 2741, 2045, 2050, 2465, 504, 499, 1883, 1882, 1881, 2766, 2694, 1000, 952, 2848, 1856],
    [997, 2782, 1089, 1090, 969],
    [1518, 2310, 1519, 1523, 2050, 1583],
    [997, 2920, 1575, 2833, 1576, 2843],
    [1518, 2310, 1527, 2045, 1607, 2342, 1599, 1573, 2861, 2845],
    [2023, 2045, 1584, 501, 499],
    [1518, 2741, 2725, 2045, 1585],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
