// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `alertDialog`.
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
    [1517, 2025, 2987, 966],
    [1517, 2888, 2072, 2987, 1611, 2961, 207, 2460, 2139, 2464, 2697, 973, 2843, 2736, 2677, 2681],
    [1611, 1620, 2045, 2310, 1586, 2624, 2604, 292, 295],
    [2310, 2624, 2607, 2487, 1511, 1575, 2868, 2843],
    [1518, 2310, 2045, 2051, 1427, 1429, 1425, 1426, 1586, 2624, 2487, 1511, 667],
    [2081, 2310, 2843, 1575, 2854, 1568],
    [2081, 1575, 2868, 2848],
    [1517, 2025, 2987, 967],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6], [0, 1, 2, 3, 4, 5, 6], [7, 1, 2, 3, 4, 5, 6],
  ];
}
