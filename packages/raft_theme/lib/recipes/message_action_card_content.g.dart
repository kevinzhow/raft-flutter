// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageActionCardContent`.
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

/// raft-ui recipe `messageActionCardContent` (`dist/components/message-action-card/message-action-card-content.recipe.mjs`, index.mjs:15510).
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
    [1518, 1523, 1586, 2605],
    [1771, 2465, 2905, 1482, 1493, 2334, 1433, 1298],
    [2081, 1611, 1428, 1621, 2044, 1603, 1606],
    [1053],
    [2142, 2310, 2980, 2842, 1572, 2845, 688],
    [2081, 2310, 2980, 2297, 2644, 2833, 2843, 689, 690],
    [2342, 2787],
    [2090],
    [2787, 2578],
    [2842, 1572, 2845],
    [2310, 999, 2477, 2696, 1013, 969, 2631, 2646],
    [1036, 1573, 2861, 1574, 2843],
    [2343, 2842, 2862, 2848],
    [1011, 1014, 2516, 2842, 2848, 684],
    [1518, 2047, 1586, 380, 376, 2176, 2696, 952, 2631, 2646, 2842, 2848, 369, 388],
    [2023, 2045, 1585, 2842, 2848, 381, 376, 386],
    [2344],
    [2310, 856, 2842, 2848],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 9, 13, 14, 15, 16, 17],
  ];
}
