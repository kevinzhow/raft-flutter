// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialogSheet`.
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

/// raft-ui recipe `dialogSheet` (`dist/components/dialog/dialog-sheet-context.mjs`, index.mjs:949).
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
    [1441, 1919, 2731, 977, 1951, 2797, 2049, 2752, 1683, 1975, 2545, 2549, 2442, 2384, 2745, 1412, 1417, 1233, 1370, 1242, 2211],
    [2749, 1408, 1417, 1233, 1365, 1237, 2211],
    [1442, 1686, 2579, 1926, 1508, 2481, 2453, 954, 966],
    [2188, 1443, 2754],
    [1442, 2579, 1926, 1418],
    [2166, 1002, 2481, 2459, 1439, 2363],
    [949, 2331],
    [2221, 1418, 2702, 1498, 2678, 2684],
    [2797],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8],
  ];
}
