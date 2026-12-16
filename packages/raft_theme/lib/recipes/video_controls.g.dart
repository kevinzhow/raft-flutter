// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `videoControls`.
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

/// raft-ui recipe `videoControls` (`dist/components/video-controls/video-controls.recipe.mjs`, index.mjs:35307).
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
    [218, 1518, 2970, 2310, 1523, 1584, 2843, 229, 1020, 1014, 968, 2632, 2606, 2491],
    [1518, 2310, 2045, 292, 295],
    [2310, 1519],
    [2741, 2838, 486],
    [2741, 2838, 486, 2630, 1573, 2861, 2802],
    [218, 1518, 2970, 2310, 1523, 1584, 229, 729, 2037, 1025, 2993, 978, 1578, 2884, 2630, 2612, 2490, 2850, 610, 608, 609, 67],
    [2741, 2838, 486, 1933, 732, 2442],
    [2741, 2838, 486, 1933, 732, 2442, 2630, 1573, 2861, 2802],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [0, 1, 2, 4], [5, 1, 2, 6], [5, 1, 2, 7],
  ];
}
