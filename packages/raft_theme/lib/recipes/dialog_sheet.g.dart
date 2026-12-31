// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogSheet`.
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
    [1521, 2041, 2902, 1029, 2074, 2977, 2177, 2924, 1776, 2098, 2708, 2712, 2599, 2531, 2917, 1492, 1498, 1300, 1443, 1309, 2338],
    [2921, 1488, 1498, 1300, 1438, 1304, 2338],
    [1522, 1779, 2748, 2049, 1590, 2641, 2612, 1006, 1018],
    [2314, 1523, 2927],
    [1522, 2748, 2049, 1499],
    [2292, 1056, 2641, 2618, 1519, 2507],
    [1001, 2474],
    [2352, 1499, 2873, 1579, 2849, 2855],
    [2977],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
