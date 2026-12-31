// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageVideoPreview`.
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

/// raft-ui recipe `messageVideoPreview` (`dist/components/message-attachment/message-video-preview.recipe.mjs`, index.mjs:16524).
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
    [1770, 2672, 851, 2977, 2469, 948, 2865, 2172, 2702, 1003, 1017, 951],
    [1001, 2789, 948, 2434],
    [1522, 2789, 2049, 2054, 948, 2885],
    [1522, 2153, 1527, 2049, 2641, 2843, 1590, 1579, 2841, 1580],
    [509, 517],
    [],
    [2027, 1062, 2049, 1588, 1004, 997, 2479, 2886, 722, 1456, 2930, 1954, 1955, 2460, 2465, 2467, 1553, 514],
    [733, 1522, 2049, 2054, 2462, 2465, 2467, 1548, 1470, 501, 2901, 2681, 2772, 2701, 1005, 1019, 973, 2850, 1949, 742, 2464, 1562, 1468, 1465, 1466, 1481, 505],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7],
  ];
}
