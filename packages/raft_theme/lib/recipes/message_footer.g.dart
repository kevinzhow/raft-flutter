// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageFooter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `badgeStatus` axis of `messageFooter`.
enum RaftMessageFooterRecipeBadgeStatus {
  read('read'),
  unread('unread');

  const RaftMessageFooterRecipeBadgeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftMessageFooterRecipe].
class RaftMessageFooterRecipeStyle {
  const RaftMessageFooterRecipeStyle({
    required this.savedIndicator,
    required this.readReceipt,
    required this.badge,
    required this.badgeSeparator,
  });

  /// Slot `savedIndicator`.
  final RaftSlotStyle savedIndicator;

  /// Slot `readReceipt`.
  final RaftSlotStyle readReceipt;

  /// Slot `badge`.
  final RaftSlotStyle badge;

  /// Slot `badgeSeparator`.
  final RaftSlotStyle badgeSeparator;

  Map<String, RaftSlotStyle> get slots => {
    'savedIndicator': savedIndicator,
    'readReceipt': readReceipt,
    'badge': badge,
    'badgeSeparator': badgeSeparator,
  };
}

/// raft-ui recipe `messageFooter` (`dist/components/message-item/message-footer.recipe.mjs`, index.mjs:13240).
///
/// Used by: MessageItemBadge, MessageItemBadgeSeparator, MessageItemReadReceipt, MessageItemSavedIndicator.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftMessageFooterRecipe {
  static const String recipeName = 'messageFooter';
  static const List<String> slotNames = [
    'savedIndicator',
    'readReceipt',
    'badge',
    'badgeSeparator',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('badgeStatus', ['read', 'unread'], null, true),
    RaftRecipeAxis('iconOnly', ['true', 'false'], 'false', false),
  ];

  static RaftMessageFooterRecipeStyle resolve({
    RaftMessageFooterRecipeBadgeStatus? badgeStatus,
    bool? iconOnly,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [badgeStatus?.css, iconOnly?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftMessageFooterRecipeStyle(
      savedIndicator: s[0],
      readReceipt: s[1],
      badge: s[2],
      badgeSeparator: s[3],
    );
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [for (final a in axes) props[a.name]],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return {for (var i = 0; i < slotNames.length; i++) slotNames[i]: s[i]};
  }

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [
      1879,
      2163,
      2020,
      1897,
      1489,
      2302,
      2779,
      2533,
      470,
      2647,
      1474,
      2653,
      1826,
      699,
      2297,
      1464,
      1902,
      2310,
      2572,
      2513,
      934,
      484,
      488,
    ],
    [2179, 1879, 2549, 1897, 1489, 2779, 470, 1695, 1479, 2666, 2650, 472],
    [
      1879,
      2163,
      2020,
      1897,
      2302,
      2779,
      2533,
      2725,
      470,
      1687,
      1489,
      2511,
      941,
      2452,
      2547,
      2647,
      1474,
      2653,
      896,
      1826,
      699,
      473,
    ],
    [2658],
    [
      1879,
      2163,
      2020,
      1897,
      1489,
      2302,
      2779,
      2533,
      470,
      1687,
      2511,
      2411,
      2354,
      2647,
      1474,
      2653,
      896,
      1826,
      699,
      2297,
      1464,
      473,
      487,
    ],
    [
      1879,
      2163,
      2020,
      1897,
      2302,
      2779,
      2533,
      2725,
      470,
      1687,
      1489,
      2511,
      941,
      2452,
      2547,
      2647,
      1474,
      896,
      1826,
      699,
      473,
      2648,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 2, 3],
    [4, 1, 2, 3],
    [0, 1, 5, 3],
    [4, 1, 5, 3],
  ];
}
