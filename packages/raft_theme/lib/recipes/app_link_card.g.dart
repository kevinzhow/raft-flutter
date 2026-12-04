// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `appLinkCard`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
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

/// raft-ui recipe `appLinkCard` (`dist/components/app-link-card/app-link-card.mjs`, index.mjs:27973).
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

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftAppLinkCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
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
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [1442, 1446, 2231, 1434, 1939],
    [2275, 2278, 2276, 499, 1011, 2277],
    [1442, 1731, 1926],
    [1728, 2773, 2540],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
