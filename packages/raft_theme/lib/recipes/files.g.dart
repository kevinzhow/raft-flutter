// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `files`.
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

/// raft-ui recipe `files` (`dist/components/files/files.recipe.mjs`, index.mjs:18802).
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
    [1522, 2292, 1523, 1527, 972, 2850],
    [2292, 1523],
    [1522, 1527, 1590, 2631, 2655, 2132],
    [1746, 1522, 2977, 2314, 1592, 2639, 2049, 2702, 1003, 1017, 973, 2654, 2586, 2520, 2744, 644, 1861, 1922, 1862],
    [1522, 2314, 1523, 1592, 2865, 1554, 1556, 2049, 2464, 1555],
    [1522, 2748, 2049, 2054, 2469, 506, 501, 1887, 1886, 1885, 2773, 2701, 1004, 956, 2855, 1860],
    [1001, 2789, 1093, 1094, 973],
    [1522, 2314, 1523, 1527, 2054, 1587],
    [1001, 2927, 1579, 2840, 1580, 2850],
    [1522, 2314, 1531, 2049, 1611, 2346, 1603, 1577, 2868, 2852],
    [2027, 2049, 1588, 503, 501],
    [1522, 2748, 2732, 2049, 1589],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11],
  ];
}
