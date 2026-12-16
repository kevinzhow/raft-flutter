// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageActionCard`.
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

/// raft-ui recipe `messageActionCard` (`dist/components/message-action-card/message-action-card.recipe.mjs`, index.mjs:15464).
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
    [1729, 2346],
    [1518, 2047, 1586, 2491, 1685],
    [1518, 2741, 2045, 2050, 376, 2771, 2694, 952, 2848, 380],
    [2310, 1519, 2613],
    [997, 2343, 2842, 1574, 2848],
    [997, 1961, 2343, 1962, 1573, 2861, 1574, 2802, 2845],
    [2328, 2741, 2350, 2834, 1576, 2848],
    _classPrefix0,
    [1518, 2741, 1058, 2045, 2050, 391, 364, 2330, 1376, 1543, 1547, 2357, 184, 2771, 2694, 2848, 1936, 1949, 735, 1551, 1558, 381],
    [..._classPrefix0, 865],
    [..._classPrefix0, 868],
    [..._classPrefix0, 866],
    [..._classPrefix0, 863],
    [..._classPrefix0, 869],
    [..._classPrefix0, 871],
    [..._classPrefix0, 864],
  ];
  static const List<int> _classPrefix0 = [2023, 1815, 2045, 1585, 2701, 1000, 993, 2475, 2737, 2834, 1576, 2848, 915, 914, 909, 874, 876, 880];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8], [0, 1, 2, 3, 4, 5, 6, 9, 8], [0, 1, 2, 3, 4, 5, 6, 10, 8],
    [0, 1, 2, 3, 4, 5, 6, 11, 8], [0, 1, 2, 3, 4, 5, 6, 12, 8], [0, 1, 2, 3, 4, 5, 6, 13, 8],
    [0, 1, 2, 3, 4, 5, 6, 14, 8], [0, 1, 2, 3, 4, 5, 6, 15, 8],
  ];
}
