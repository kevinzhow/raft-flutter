// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageVideoPreview`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageVideoPreviewRecipe].
class RaftMessageVideoPreviewRecipeStyle {
  const RaftMessageVideoPreviewRecipeStyle({
    required this.root, required this.media, required this.fallback, required this.failureContent,
    required this.failureIcon, required this.failureTitle, required this.failureAction, required this.action});
  final RaftSlotStyle root, media, fallback, failureContent, failureIcon, failureTitle, failureAction, action;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'media': media, 'fallback': fallback, 'failureContent': failureContent,
    'failureIcon': failureIcon, 'failureTitle': failureTitle, 'failureAction': failureAction, 'action': action};
}

/// raft-ui recipe `messageVideoPreview` (`dist/components/message-attachment/message-video-preview.recipe.mjs`, index.mjs:16519).
///
/// Used by: MessageVideoPreview, MessageVideoPreviewAction, MessageVideoPreviewFailureAction, MessageVideoPreviewFailureContent, MessageVideoPreviewFailureIcon, MessageVideoPreviewFailureTitle, MessageVideoPreviewFallback, MessageVideoPreviewMedia.
abstract final class RaftMessageVideoPreviewRecipe {
  static const String recipeName = 'messageVideoPreview';
  static const List<String> slotNames = [
    'root', 'media', 'fallback', 'failureContent', 'failureIcon', 'failureTitle', 'failureAction', 'action'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageVideoPreviewRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageVideoPreviewRecipeStyle(
      root: s[0], media: s[1], fallback: s[2], failureContent: s[3], failureIcon: s[4], failureTitle: s[5],
      failureAction: s[6], action: s[7]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1766, 2665, 847, 2970, 2465, 944, 2858, 2168, 2695, 999, 1013, 947],
    [997, 2782, 944, 2430],
    [1518, 2782, 2045, 2050, 944, 2878],
    [1518, 2149, 1523, 2045, 2634, 2836, 1586, 1575, 2834, 1576],
    [507, 515],
    [],
    [2023, 1058, 2045, 1584, 1000, 993, 2475, 2879, 718, 1452, 2923, 1950, 1951, 2456, 2461, 2463, 1549, 512],
    [729, 1518, 2045, 2050, 2458, 2461, 2463, 1544, 1466, 499, 2894, 2674, 2765, 2694, 1001, 1015, 969, 2843, 1945, 738, 2460, 1558, 1464, 1461, 1462, 1477, 503],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
