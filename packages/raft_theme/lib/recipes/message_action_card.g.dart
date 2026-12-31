// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageActionCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `tone` axis of `messageActionCard`; `css` is the value as written in the raft-ui source.
enum RaftMessageActionCardRecipeTone {
    neutral('neutral'), primary('primary'), information('information'), accent('accent'), success('success'),
    warning('warning'), danger('danger');
  const RaftMessageActionCardRecipeTone(this.css); final String css;
}

/// Resolved slots of [RaftMessageActionCardRecipe].
class RaftMessageActionCardRecipeStyle {
  const RaftMessageActionCardRecipeStyle({
    required this.root, required this.header, required this.headerIcon, required this.headerTitle,
    required this.headerDescription, required this.headerMeta, required this.headerStatus,
    required this.status, required this.collapseTrigger});
  final RaftSlotStyle
    root, header, headerIcon, headerTitle, headerDescription, headerMeta, headerStatus, status,
    collapseTrigger;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'header': header, 'headerIcon': headerIcon, 'headerTitle': headerTitle,
    'headerDescription': headerDescription, 'headerMeta': headerMeta, 'headerStatus': headerStatus,
    'status': status, 'collapseTrigger': collapseTrigger};
}

/// raft-ui recipe `messageActionCard` (`dist/components/message-action-card/message-action-card.recipe.mjs`, index.mjs:15469).
///
/// Used by: MessageActionCard, MessageActionCardCollapseTrigger, MessageActionCardHeader, MessageActionCardHeaderDescription, MessageActionCardHeaderIcon, MessageActionCardHeaderMeta, MessageActionCardHeaderStatus, MessageActionCardHeaderTitle, MessageActionCardStatus.
abstract final class RaftMessageActionCardRecipe {
  static const String recipeName = 'messageActionCard';
  static const List<String> slotNames = [
    'root', 'header', 'headerIcon', 'headerTitle', 'headerDescription', 'headerMeta', 'headerStatus',
    'status', 'collapseTrigger'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('tone', ['neutral', 'primary', 'information', 'accent', 'success', 'warning', 'danger'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageActionCardRecipeStyle resolve({
    RaftMessageActionCardRecipeTone? tone, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([tone?.css], states, tokens);
    return RaftMessageActionCardRecipeStyle(
      root: s[0], header: s[1], headerIcon: s[2], headerTitle: s[3], headerDescription: s[4],
      headerMeta: s[5], headerStatus: s[6], status: s[7], collapseTrigger: s[8]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1733, 2350],
    [1522, 2051, 1590, 2495, 1689],
    [1522, 2748, 2049, 2054, 378, 2778, 2701, 956, 2855, 382],
    [2314, 1523, 2620],
    [1001, 2347, 2849, 1578, 2855],
    [1001, 1965, 2347, 1966, 1577, 2868, 1578, 2809, 2852],
    [2332, 2748, 2354, 2841, 1580, 2855],
    _classPrefix0,
    [1522, 2748, 1062, 2049, 2054, 393, 366, 2334, 1380, 1547, 1551, 2361, 185, 2778, 2701, 2855, 1940, 1953, 739, 1555, 1562, 383],
    [..._classPrefix0, 869],
    [..._classPrefix0, 872],
    [..._classPrefix0, 870],
    [..._classPrefix0, 867],
    [..._classPrefix0, 873],
    [..._classPrefix0, 875],
    [..._classPrefix0, 868],
  ];
  static const List<int> _classPrefix0 = [2027, 1819, 2049, 1589, 2708, 1004, 997, 2479, 2744, 2841, 1580, 2855, 919, 918, 913, 878, 880, 884];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 10, 8],
    [0, 1, 2, 3, 4, 5, 6, 11, 8], [0, 1, 2, 3, 4, 5, 6, 12, 8], [0, 1, 2, 3, 4, 5, 6, 13, 8],
    [0, 1, 2, 3, 4, 5, 6, 14, 8], [0, 1, 2, 3, 4, 5, 6, 15, 8],
  ];
}
