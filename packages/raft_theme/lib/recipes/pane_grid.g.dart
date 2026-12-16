// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `paneGrid`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `orientation` axis of `paneGrid`; `css` is the value as written in the raft-ui source.
enum RaftPaneGridRecipeOrientation {
  horizontal('horizontal'), vertical('vertical');
  const RaftPaneGridRecipeOrientation(this.css); final String css;
}

/// `shown` axis of `paneGrid`; `css` is the value as written in the raft-ui source.
enum RaftPaneGridRecipeShown {
  front('front'), kept('kept'), hidden('hidden');
  const RaftPaneGridRecipeShown(this.css); final String css;
}

/// Resolved slots of [RaftPaneGridRecipe].
class RaftPaneGridRecipeStyle {
  const RaftPaneGridRecipeStyle({
    required this.maximizedRoot, required this.maximizedCell, required this.cell});
  final RaftSlotStyle maximizedRoot, maximizedCell, cell;
  Map<String, RaftSlotStyle> get slots => {
    'maximizedRoot': maximizedRoot, 'maximizedCell': maximizedCell, 'cell': cell};
}

/// raft-ui recipe `paneGrid` (`dist/components/pane-grid/pane-grid.recipe.mjs`, index.mjs:34897).
///
/// Used by: PaneGrid.
abstract final class RaftPaneGridRecipe {
  static const String recipeName = 'paneGrid';
  static const List<String> slotNames = ['maximizedRoot', 'maximizedCell', 'cell'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('orientation', ['horizontal', 'vertical'], null, true),
    RaftRecipeAxis('shown', ['front', 'kept', 'hidden'], null, true),
    RaftRecipeAxis('seam', ['true', 'false'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPaneGridRecipeStyle resolve({
    RaftPaneGridRecipeOrientation? orientation, RaftPaneGridRecipeShown? shown, bool? seam,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([orientation?.css, shown?.css, seam?.toString()], states, tokens);
    return RaftPaneGridRecipeStyle(maximizedRoot: s[0], maximizedCell: s[1], cell: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1518, 2782, 2288, 2310],
    [2665, 2288, 2310, 1523, 2465],
    [2665, 1518, 1523, 2465],
    [2665, 1518, 1523, 2465, 1014],
    [2665, 2288, 2310, 1523, 2465, 1518, 1519],
    [2665, 2288, 2310, 1523, 2465, 1518, 2741],
    [2665, 2288, 2310, 1523, 2465, 1925],
    [2665, 1518, 1523, 2465, 1014, 1010],
    [1518, 2782, 2288, 2310, 1523],
    [2665, 1518, 1523, 2465, 1014, 1020],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [0, 1, 3], [0, 1, 2], [0, 4, 2], [0, 4, 3], [0, 4, 2], [0, 5, 2], [0, 5, 3], [0, 5, 2],
    [0, 6, 2], [0, 6, 3], [0, 6, 2], [0, 1, 2], [0, 1, 7], [0, 1, 2], [0, 4, 2], [0, 4, 7], [0, 4, 2],
    [0, 5, 2], [0, 5, 7], [0, 5, 2], [0, 6, 2], [0, 6, 7], [0, 6, 2], [8, 1, 2], [8, 1, 9], [8, 1, 2],
    [8, 4, 2], [8, 4, 9], [8, 4, 2], [8, 5, 2], [8, 5, 9], [8, 5, 2], [8, 6, 2], [8, 6, 9], [8, 6, 2],
  ];
}
