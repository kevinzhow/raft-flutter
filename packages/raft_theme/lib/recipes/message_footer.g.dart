// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageFooter`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `badgeStatus` axis of `messageFooter`; `css` is the value as written in the raft-ui source.
enum RaftMessageFooterRecipeBadgeStatus {
  read('read'), unread('unread');
  const RaftMessageFooterRecipeBadgeStatus(this.css); final String css;
}

/// Resolved slots of [RaftMessageFooterRecipe].
class RaftMessageFooterRecipeStyle {
  const RaftMessageFooterRecipeStyle({
    required this.savedIndicator, required this.readReceipt, required this.badge, required this.badgeSeparator});
  final RaftSlotStyle savedIndicator, readReceipt, badge, badgeSeparator;
  Map<String, RaftSlotStyle> get slots => {
    'savedIndicator': savedIndicator, 'readReceipt': readReceipt, 'badge': badge,
    'badgeSeparator': badgeSeparator};
}

/// raft-ui recipe `messageFooter` (`dist/components/message-item/message-footer.recipe.mjs`, index.mjs:14397).
///
/// Used by: MessageItemBadge, MessageItemBadgeSeparator, MessageItemReadReceipt, MessageItemSavedIndicator.
abstract final class RaftMessageFooterRecipe {
  static const String recipeName = 'messageFooter';
  static const List<String> slotNames = ['savedIndicator', 'readReceipt', 'badge', 'badgeSeparator'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('badgeStatus', ['read', 'unread'], null, true),
    RaftRecipeAxis('iconOnly', ['true', 'false'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMessageFooterRecipeStyle resolve({
    RaftMessageFooterRecipeBadgeStatus? badgeStatus, bool? iconOnly,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([badgeStatus?.css, iconOnly?.toString()], states, tokens);
    return RaftMessageFooterRecipeStyle(
      savedIndicator: s[0], readReceipt: s[1], badge: s[2], badgeSeparator: s[3]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [..._classPrefix0, 2849, 1572, 2855, 1949, 742, 2464, 1562, 2054, 2479, 2772, 2703, 997, 515, 519],
    [2332, 2027, 2748, 2049, 1588, 2981, 501, 1813, 1577, 2868, 2852, 503],
    [..._classPrefix1, 2855, 956, 1949, 742, 504],
    [2860],
    [..._classPrefix0, 1805, 2701, 2593, 2526, 2849, 1572, 2855, 956, 1949, 742, 2464, 1562, 504, 518],
    [..._classPrefix1, 956, 1949, 742, 504, 2850],
  ];
  static const List<int> _classPrefix0 = [2027, 2314, 2174, 2049, 1588, 2469, 2981, 2726, 501];
  static const List<int> _classPrefix1 = [2027, 2314, 2174, 2049, 2469, 2981, 2726, 501, 1805, 1588, 2701, 1004, 2637, 2744, 2849, 1572];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 5, 3], [4, 1, 5, 3],
  ];
}
