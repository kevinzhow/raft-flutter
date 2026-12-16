// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogSheet`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftDialogSheetRecipe].
class RaftDialogSheetRecipeStyle {
  const RaftDialogSheetRecipeStyle({
    required this.content, required this.overlay, required this.header, required this.title,
    required this.commitSlot, required this.body, required this.barBody, required this.bodyEnd,
    required this.bodyEndLink});
  final RaftSlotStyle content, overlay, header, title, commitSlot, body, barBody, bodyEnd, bodyEndLink;
  Map<String, RaftSlotStyle> get slots => {
    'content': content, 'overlay': overlay, 'header': header, 'title': title, 'commitSlot': commitSlot,
    'body': body, 'barBody': barBody, 'bodyEnd': bodyEnd, 'bodyEndLink': bodyEndLink};
}

/// raft-ui recipe `dialogSheet` (`dist/components/dialog/dialog-sheet-context.mjs`, index.mjs:1080).
///
/// Used by: DialogBody, DialogFooter, DialogHeader, DialogSheetContent, DialogTitle.
abstract final class RaftDialogSheetRecipe {
  static const String recipeName = 'dialogSheet';
  static const List<String> slotNames = [
    'content', 'overlay', 'header', 'title', 'commitSlot', 'body', 'barBody', 'bodyEnd', 'bodyEndLink'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDialogSheetRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftDialogSheetRecipeStyle(
      content: s[0], overlay: s[1], header: s[2], title: s[3], commitSlot: s[4], body: s[5], barBody: s[6],
      bodyEnd: s[7], bodyEndLink: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1517, 2037, 2895, 1025, 2070, 2970, 2173, 2917, 1772, 2094, 2701, 2705, 2592, 2527, 2910, 1488, 1494, 1296, 1439, 1305, 2334],
    [2914, 1484, 1494, 1296, 1434, 1300, 2334],
    [1518, 1775, 2741, 2045, 1586, 2634, 2605, 1002, 1014],
    [2310, 1519, 2920],
    [1518, 2741, 2045, 1495],
    [2288, 1052, 2634, 2611, 1515, 2503],
    [997, 2470],
    [2348, 1495, 2866, 1575, 2842, 2848],
    [2970],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
