// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `appLinkCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftAppLinkCardRecipe].
class RaftAppLinkCardRecipeStyle {
  const RaftAppLinkCardRecipeStyle({
    required this.root,
    required this.badgeFill,
    required this.placeholderLine,
    required this.placeholderButton,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `badgeFill`.
  final RaftSlotStyle badgeFill;

  /// Slot `placeholderLine`.
  final RaftSlotStyle placeholderLine;

  /// Slot `placeholderButton`.
  final RaftSlotStyle placeholderButton;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'badgeFill': badgeFill,
    'placeholderLine': placeholderLine,
    'placeholderButton': placeholderButton,
  };
}

/// raft-ui recipe `appLinkCard` (`dist/components/app-link-card/app-link-card.mjs`, index.mjs:27216).
///
/// Used by: AppLinkCard, AppLinkCardBadge, AppLinkCardPlaceholder.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftAppLinkCardRecipe {
  static const String recipeName = 'appLinkCard';
  static const List<String> slotNames = [
    'root',
    'badgeFill',
    'placeholderLine',
    'placeholderButton',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static RaftAppLinkCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftAppLinkCardRecipeStyle(
      root: s[0],
      badgeFill: s[1],
      placeholderLine: s[2],
      placeholderButton: s[3],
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
    [1425, 1429, 2205, 1417, 1909],
    [2250, 2253, 2251, 496, 1000, 2252],
    [1425, 1708, 1897],
    [1690, 2084, 2750, 2513],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
