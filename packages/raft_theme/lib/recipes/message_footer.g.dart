// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `messageFooter`.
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

/// raft-ui recipe `messageFooter` (`dist/components/message-item/message-footer.recipe.mjs`, index.mjs:14392).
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
    [..._classPrefix0, 2842, 1568, 2848, 1945, 738, 2460, 1558, 2050, 2475, 2765, 2696, 993, 513, 517],
    [2328, 2023, 2741, 2045, 1584, 2974, 499, 1809, 1573, 2861, 2845, 501],
    [..._classPrefix1, 2848, 952, 1945, 738, 502],
    [2853],
    [..._classPrefix0, 1801, 2694, 2586, 2522, 2842, 1568, 2848, 952, 1945, 738, 2460, 1558, 502, 516],
    [..._classPrefix1, 952, 1945, 738, 502, 2843],
  ];
  static const List<int> _classPrefix0 = [2023, 2310, 2170, 2045, 1584, 2465, 2974, 2719, 499];
  static const List<int> _classPrefix1 = [2023, 2310, 2170, 2045, 2465, 2974, 2719, 499, 1801, 1584, 2694, 1000, 2630, 2737, 2842, 1568];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 2, 3], [4, 1, 2, 3], [0, 1, 5, 3], [4, 1, 5, 3],
  ];
}
