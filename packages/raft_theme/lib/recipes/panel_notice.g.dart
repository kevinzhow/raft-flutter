// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelNotice`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `status` axis of `panelNotice` (default `warning`); `css` is the value as written in the raft-ui source.
enum RaftPanelNoticeRecipeStatus {
  default_('default'), warning('warning'), destructive('destructive'), info('info'), success('success');
  const RaftPanelNoticeRecipeStatus(this.css); final String css;
}

/// Resolved slots of [RaftPanelNoticeRecipe].
class RaftPanelNoticeRecipeStyle {
  const RaftPanelNoticeRecipeStyle({required this.root, required this.content, required this.actions});
  final RaftSlotStyle root, content, actions;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'content': content, 'actions': actions};
}

/// raft-ui recipe `panelNotice` (`dist/components/panel/panel-notice.mjs`, index.mjs:22179).
///
/// Used by: PanelNotice, PanelNoticeActions, PanelNoticeContent.
abstract final class RaftPanelNoticeRecipe {
  static const String recipeName = 'panelNotice';
  static const List<String> slotNames = ['root', 'content', 'actions'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('status', ['default', 'warning', 'destructive', 'info', 'success'], 'warning', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftPanelNoticeRecipeStyle resolve({
    RaftPanelNoticeRecipeStatus? status, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([status?.css], states, tokens);
    return RaftPanelNoticeRecipeStyle(root: s[0], content: s[1], actions: s[2]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 952],
    [1051, 2310],
    [1050, 1518, 2741, 2045, 196, 2339, 1588, 232, 230, 234, 233, 231, 293, 296],
    [..._classPrefix0, 995],
    [..._classPrefix0, 950],
    [..._classPrefix0, 965],
    [..._classPrefix0, 987],
  ];
  static const List<int> _classPrefix0 = [212, 1611, 2741, 1616, 2047, 1609, 2289, 1002, 1014, 2622, 2647, 1575, 2833, 1576, 2843, 366, 363, 368, 129, 134, 132, 138, 133];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2], [4, 1, 2], [5, 1, 2], [6, 1, 2],
  ];
}
