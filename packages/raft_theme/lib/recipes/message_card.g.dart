// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageCard`.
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
    required this.title, required this.heading, required this.meta, required this.metaLine,
    required this.actions, required this.actionRow, required this.actionGroup, required this.inset,
    required this.popover});
  final RaftSlotStyle
    source, sourceIcon, sourceName, sourceHost, sourceHostText, sourceFooter, body, eyebrow, title, heading,
    meta, metaLine, actions, actionRow, actionGroup, inset, popover;
  Map<String, RaftSlotStyle> get slots => {
    'source': source, 'sourceIcon': sourceIcon, 'sourceName': sourceName, 'sourceHost': sourceHost,
    'sourceHostText': sourceHostText, 'sourceFooter': sourceFooter, 'body': body, 'eyebrow': eyebrow,
    'title': title, 'heading': heading, 'meta': meta, 'metaLine': metaLine, 'actions': actions,
    'actionRow': actionRow, 'actionGroup': actionGroup, 'inset': inset, 'popover': popover};
}

/// raft-ui recipe `messageCard` (`dist/components/message-embed/message-embed.recipe.mjs`, index.mjs:8676).
///
/// Used by: AppLinkCardActions, AppLinkCardBody, AppLinkCardEyebrow, AppLinkCardHeader, AppLinkCardHost, AppLinkCardIcon, AppLinkCardMeta, AppLinkCardName, AppLinkCardPlaceholder, AppLinkCardTitle, CoachMarkContent, MessageActionCardActions, MessageActionCardContent, MessageActionCardHeader, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport, PreviewCardActions, PreviewCardArrow, PreviewCardBody, PreviewCardContent, PreviewCardEyebrow, PreviewCardFooter, PreviewCardHeader, PreviewCardMeta, PreviewCardPopup, PreviewCardSeparator, PreviewCardSubtitle, PreviewCardTitle, PreviewCardTrigger.
abstract final class RaftMessageCardRecipe {
  static const String recipeName = 'messageCard';
  static const List<String> slotNames = [
    'source', 'sourceIcon', 'sourceName', 'sourceHost', 'sourceHostText', 'sourceFooter', 'body', 'eyebrow',
    'title', 'heading', 'meta', 'metaLine', 'actions', 'actionRow', 'actionGroup', 'inset', 'popover'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageCardRecipeStyle(
      source: s[0], sourceIcon: s[1], sourceName: s[2], sourceHost: s[3], sourceHostText: s[4],
      sourceFooter: s[5], body: s[6], eyebrow: s[7], title: s[8], heading: s[9], meta: s[10], metaLine: s[11],
      actions: s[12], actionRow: s[13], actionGroup: s[14], inset: s[15], popover: s[16]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 2314, 2049, 1589, 1006, 1017, 2639, 2653, 1579, 2841, 2855],
    [2027, 2767, 2748, 2049, 2054, 175, 174, 339, 338],
    [2314, 2927, 1580, 2850],
    [1522, 2314, 2048, 918, 906, 885],
    [2314, 2927],
    [2085, 2927, 1024, 1017, 2639, 2653, 1579, 2841, 2855],
    [1522, 2314, 1527, 1589, 2483],
    [2085, 2927, 1577, 2868, 2855],
    [2085, 2079, 1579, 2875, 1572, 2850, 445, 441, 446, 443, 444, 442],
    [1579, 2875, 1572, 2850],
    [1522, 2314, 1531, 2049, 1604, 1611, 2085, 1579, 2840, 2855],
    [1522, 2314, 2049, 1589, 2981, 2085, 1579, 2841, 2855],
    [1522, 1531, 2049, 2055, 1590, 2639, 2496],
    [1522, 1531, 2049, 2055, 1590],
    [1522, 2314, 2174, 1531, 2049, 2055, 1590, 2345],
    [2483],
    [2965, 2141],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16],
  ];
}
