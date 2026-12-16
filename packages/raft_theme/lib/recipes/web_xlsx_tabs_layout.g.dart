// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `webXlsxTabsLayout`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftWebXlsxTabsLayoutRecipe].
class RaftWebXlsxTabsLayoutRecipeStyle {
  const RaftWebXlsxTabsLayoutRecipeStyle({required this.root});
  final RaftSlotStyle root;
  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `webXlsxTabsLayout` (`Web src/components/message/attachmentPreviewSurfaces.tsx sha256:7fb96bb50512da5516109b78af88c5030d2bcde81b76c0e4aaec6fa55a436d28`, index.mjs:1).
///
/// Used by: XlsxPreviewPaneTabs.
abstract final class RaftWebXlsxTabsLayoutRecipe {
  static const String recipeName = 'webXlsxTabsLayout';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftWebXlsxTabsLayoutRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftWebXlsxTabsLayoutRecipeStyle(root: s[0]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2180, 2310, 2170],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
  ];
}
