// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `videoControls`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `placement` axis of `videoControls` (default `docked`); `css` is the value as written in the raft-ui source.
enum RaftVideoControlsRecipePlacement {
  docked('docked'), overlay('overlay');
  const RaftVideoControlsRecipePlacement(this.css); final String css;
}

/// `size` axis of `videoControls` (default `icon`); `css` is the value as written in the raft-ui source.
enum RaftVideoControlsRecipeSize {
  icon('icon'), text('text');
  const RaftVideoControlsRecipeSize(this.css); final String css;
}

/// Resolved slots of [RaftVideoControlsRecipe].
class RaftVideoControlsRecipeStyle {
  const RaftVideoControlsRecipeStyle({
    required this.root, required this.row, required this.spacer, required this.button});
  final RaftSlotStyle root, row, spacer, button;
  Map<String, RaftSlotStyle> get slots => {'root': root, 'row': row, 'spacer': spacer, 'button': button};
}

/// raft-ui recipe `videoControls` (`dist/components/video-controls/video-controls.recipe.mjs`, index.mjs:35312).
///
/// Used by: VideoControls, VideoControlsButton, VideoControlsRow, VideoControlsSpacer.
abstract final class RaftVideoControlsRecipe {
  static const String recipeName = 'videoControls';
  static const List<String> slotNames = ['root', 'row', 'spacer', 'button'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('placement', ['docked', 'overlay'], 'docked', false),
    RaftRecipeAxis('size', ['icon', 'text'], 'icon', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftVideoControlsRecipeStyle resolve({
    RaftVideoControlsRecipePlacement? placement, RaftVideoControlsRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([placement?.css, size?.css], states, tokens);
    return RaftVideoControlsRecipeStyle(root: s[0], row: s[1], spacer: s[2], button: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [219, 1522, 2977, 2314, 1527, 1588, 2850, 230, 1024, 1018, 972, 2639, 2613, 2495],
    [1522, 2314, 2049, 293, 296],
    [2314, 1523],
    [2748, 2845, 488],
    [2748, 2845, 488, 2637, 1577, 2868, 2809],
    [219, 1522, 2977, 2314, 1527, 1588, 230, 733, 2041, 1029, 3000, 982, 1582, 2891, 2637, 2619, 2494, 2857, 612, 610, 611, 67],
    [2748, 2845, 488, 1937, 736, 2446],
    [2748, 2845, 488, 1937, 736, 2446, 2637, 1577, 2868, 2809],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [0, 1, 2, 4], [5, 1, 2, 6], [5, 1, 2, 7],
  ];
}
