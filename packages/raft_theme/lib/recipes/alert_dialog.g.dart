// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `alertDialog`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftAlertDialogRecipe].
class RaftAlertDialogRecipeStyle {
  const RaftAlertDialogRecipeStyle({
    required this.overlay, required this.content, required this.header, required this.body,
    required this.footer, required this.title, required this.description});
  final RaftSlotStyle overlay, content, header, body, footer, title, description;
  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay, 'content': content, 'header': header, 'body': body, 'footer': footer, 'title': title,
    'description': description};
}

/// raft-ui recipe `alertDialog` (`dist/components/alert-dialog/alert-dialog.mjs`, index.mjs:1108).
///
/// Used by: AlertDialogBody, AlertDialogContent, AlertDialogDescription, AlertDialogFooter, AlertDialogHeader, AlertDialogOverlay, AlertDialogTitle.
abstract final class RaftAlertDialogRecipe {
  static const String recipeName = 'alertDialog';
  static const List<String> slotNames = [
    'overlay', 'content', 'header', 'body', 'footer', 'title', 'description'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('nested', ['false', 'true'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftAlertDialogRecipeStyle resolve({
    bool? nested, RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([nested?.toString()], states, tokens);
    return RaftAlertDialogRecipeStyle(
      overlay: s[0], content: s[1], header: s[2], body: s[3], footer: s[4], title: s[5], description: s[6]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1521, 2029, 2994, 970],
    [1521, 2895, 2076, 2994, 1615, 2968, 208, 2464, 2143, 2468, 2704, 977, 2850, 2743, 2684, 2688],
    [1615, 1624, 2049, 2314, 1590, 2631, 2611, 293, 296],
    [2314, 2631, 2614, 2491, 1515, 1579, 2875, 2850],
    [1522, 2314, 2049, 2055, 1431, 1433, 1429, 1430, 1590, 2631, 2491, 1515, 669],
    [2085, 2314, 2850, 1579, 2861, 1572],
    [2085, 1579, 2875, 2855],
    [1521, 2029, 2994, 971],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [7, 1, 2, 3, 4, 5, 6],
  ];
}
