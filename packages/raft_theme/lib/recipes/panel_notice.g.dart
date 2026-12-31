// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `panelNotice`.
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

/// raft-ui recipe `panelNotice` (`dist/components/panel/panel-notice.mjs`, index.mjs:22184).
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
    [..._classPrefix0, 956],
    [1055, 2314],
    [1054, 1522, 2748, 2049, 197, 2343, 1592, 233, 231, 235, 234, 232, 294, 297],
    [..._classPrefix0, 999],
    [..._classPrefix0, 954],
    [..._classPrefix0, 969],
    [..._classPrefix0, 991],
  ];
  static const List<int> _classPrefix0 = [213, 1615, 2748, 1620, 2051, 1613, 2293, 1006, 1018, 2629, 2654, 1579, 2840, 1580, 2850, 368, 365, 370, 130, 135, 133, 139, 134];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2], [3, 1, 2], [4, 1, 2], [5, 1, 2], [6, 1, 2],
  ];
}
