// GENERATED from raft-ui 0.107.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageCardRecipe].
class RaftMessageCardRecipeStyle {
  const RaftMessageCardRecipeStyle({
    required this.source, required this.sourceIcon, required this.sourceName, required this.sourceHost,
    required this.sourceHostText, required this.sourceFooter, required this.body, required this.eyebrow,
    required this.title, required this.heading, required this.meta, required this.actions,
    required this.actionRow, required this.actionGroup, required this.inset, required this.popover});
  final RaftSlotStyle
    source, sourceIcon, sourceName, sourceHost, sourceHostText, sourceFooter, body, eyebrow, title, heading,
    meta, actions, actionRow, actionGroup, inset, popover;
  Map<String, RaftSlotStyle> get slots => {
    'source': source, 'sourceIcon': sourceIcon, 'sourceName': sourceName, 'sourceHost': sourceHost,
    'sourceHostText': sourceHostText, 'sourceFooter': sourceFooter, 'body': body, 'eyebrow': eyebrow,
    'title': title, 'heading': heading, 'meta': meta, 'actions': actions, 'actionRow': actionRow,
    'actionGroup': actionGroup, 'inset': inset, 'popover': popover};
}

/// raft-ui recipe `messageCard` (`dist/components/message-embed/message-embed.recipe.mjs`, index.mjs:8504).
///
/// Used by: AppLinkCardActions, AppLinkCardBody, AppLinkCardEyebrow, AppLinkCardHeader, AppLinkCardHost, AppLinkCardIcon, AppLinkCardMeta, AppLinkCardName, AppLinkCardPlaceholder, AppLinkCardTitle, CoachMarkContent, MessageActionCardActions, MessageActionCardContent, MessageActionCardHeader, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport, PreviewCardActions, PreviewCardArrow, PreviewCardBody, PreviewCardContent, PreviewCardEyebrow, PreviewCardFooter, PreviewCardHeader, PreviewCardMeta, PreviewCardPopup, PreviewCardSeparator, PreviewCardSubtitle, PreviewCardTitle, PreviewCardTrigger.
abstract final class RaftMessageCardRecipe {
  static const String recipeName = 'messageCard';
  static const List<String> slotNames = [
    'source', 'sourceIcon', 'sourceName', 'sourceHost', 'sourceHostText', 'sourceFooter', 'body', 'eyebrow',
    'title', 'heading', 'meta', 'actions', 'actionRow', 'actionGroup', 'inset', 'popover'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageCardRecipeStyle(
      source: s[0], sourceIcon: s[1], sourceName: s[2], sourceHost: s[3], sourceHostText: s[4],
      sourceFooter: s[5], body: s[6], eyebrow: s[7], title: s[8], heading: s[9], meta: s[10], actions: s[11],
      actionRow: s[12], actionGroup: s[13], inset: s[14], popover: s[15]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1442, 2188, 1926, 1507, 954, 965, 2479, 2493, 1498, 2670, 2684],
    [1908, 2598, 2579, 1926, 1931, 161, 160, 313, 312],
    [2188, 2754, 1499, 2679],
    [1442, 2188, 1925, 871, 860, 842],
    [2188, 2754],
    [1962, 2754, 972, 965, 2479, 2493, 1498, 2670, 2684],
    [1442, 2188, 1446, 1507, 2339],
    [1962, 2754, 1496, 2697, 2684],
    [1962, 1956, 1498, 2704, 1491, 2679, 417, 413, 418, 415, 416, 414],
    [1498, 2704, 1491, 2679],
    [1442, 2188, 1450, 1926, 1522, 1529, 1962, 1498, 2669, 2684],
    [1442, 1450, 1926, 1932, 1508, 2479, 2352],
    [1442, 1450, 1926, 1932, 1508],
    [1442, 2188, 2046, 1450, 1926, 1932, 1508, 2214],
    [2339],
    [2787, 2016],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
