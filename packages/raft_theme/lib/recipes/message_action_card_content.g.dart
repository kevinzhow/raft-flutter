// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageActionCardContent`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// Resolved slots of [RaftMessageActionCardContentRecipe].
class RaftMessageActionCardContentRecipeStyle {
  const RaftMessageActionCardContentRecipeStyle({
    required this.root, required this.panel, required this.properties, required this.property,
    required this.propertyLabel, required this.propertyValue, required this.scopeList,
    required this.scopeListViewport, required this.scopeListViewportContent, required this.scopeListLabel,
    required this.scope, required this.scopeName, required this.scopeDescription, required this.hintLabel,
    required this.hint, required this.notice, required this.completion, required this.actions,
    required this.actionsNote});
  final RaftSlotStyle
    root, panel, properties, property, propertyLabel, propertyValue, scopeList, scopeListViewport,
    scopeListViewportContent, scopeListLabel, scope, scopeName, scopeDescription, hintLabel, hint, notice,
    completion, actions, actionsNote;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'panel': panel, 'properties': properties, 'property': property,
    'propertyLabel': propertyLabel, 'propertyValue': propertyValue, 'scopeList': scopeList,
    'scopeListViewport': scopeListViewport, 'scopeListViewportContent': scopeListViewportContent,
    'scopeListLabel': scopeListLabel, 'scope': scope, 'scopeName': scopeName,
    'scopeDescription': scopeDescription, 'hintLabel': hintLabel, 'hint': hint, 'notice': notice,
    'completion': completion, 'actions': actions, 'actionsNote': actionsNote};
}

/// raft-ui recipe `messageActionCardContent` (`dist/components/message-action-card/message-action-card-content.recipe.mjs`, index.mjs:15515).
///
/// Used by: MessageActionCardActions, MessageActionCardActionsNote, MessageActionCardCompletion, MessageActionCardContent, MessageActionCardHint, MessageActionCardHintLabel, MessageActionCardNotice, MessageActionCardProperties, MessageActionCardProperty, MessageActionCardPropertyLabel, MessageActionCardPropertyValue, MessageActionCardScope, MessageActionCardScopeDescription, MessageActionCardScopeList, MessageActionCardScopeListLabel, MessageActionCardScopeListViewport, MessageActionCardScopeName.
abstract final class RaftMessageActionCardContentRecipe {
  static const String recipeName = 'messageActionCardContent';
  static const List<String> slotNames = [
    'root', 'panel', 'properties', 'property', 'propertyLabel', 'propertyValue', 'scopeList',
    'scopeListViewport', 'scopeListViewportContent', 'scopeListLabel', 'scope', 'scopeName',
    'scopeDescription', 'hintLabel', 'hint', 'notice', 'completion', 'actions', 'actionsNote'
  ];
  static const List<RaftRecipeAxis> axes = [];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageActionCardContentRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftMessageActionCardContentRecipeStyle(
      root: s[0], panel: s[1], properties: s[2], property: s[3], propertyLabel: s[4], propertyValue: s[5],
      scopeList: s[6], scopeListViewport: s[7], scopeListViewportContent: s[8], scopeListLabel: s[9],
      scope: s[10], scopeName: s[11], scopeDescription: s[12], hintLabel: s[13], hint: s[14], notice: s[15],
      completion: s[16], actions: s[17], actionsNote: s[18]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 1527, 1590, 2612],
    [1775, 2469, 2912, 1486, 1497, 2338, 1437, 1302],
    [2085, 1615, 1432, 1625, 2048, 1607, 1610],
    [1057],
    [2146, 2314, 2987, 2849, 1576, 2852, 692],
    [2085, 2314, 2987, 2301, 2651, 2840, 2850, 693, 694],
    [2346, 2794],
    [2094],
    [2794, 2585],
    [2849, 1576, 2852],
    [2314, 1003, 2481, 2703, 1017, 973, 2638, 2653],
    [1040, 1577, 2868, 1578, 2850],
    [2347, 2849, 2869, 2855],
    [1015, 1018, 2520, 2849, 2855, 688],
    [1522, 2051, 1590, 382, 378, 2180, 2703, 956, 2638, 2653, 2849, 2855, 371, 390],
    [2027, 2049, 1589, 2849, 2855, 383, 378, 388],
    [2348],
    [2314, 860, 2849, 2855],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 9, 13, 14, 15, 16, 17],
  ];
}
