// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composerDropOverlay`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftComposerDropOverlayRecipe].
class RaftComposerDropOverlayRecipeStyle {
  const RaftComposerDropOverlayRecipeStyle({
    required this.dropOverlay,
    required this.dropOverlayLabel,
    required this.dropOverlayIconCluster,
    required this.dropOverlayIcon,
  });

  /// Slot `dropOverlay`.
  final RaftSlotStyle dropOverlay;

  /// Slot `dropOverlayLabel`.
  final RaftSlotStyle dropOverlayLabel;

  /// Slot `dropOverlayIconCluster`.
  final RaftSlotStyle dropOverlayIconCluster;

  /// Slot `dropOverlayIcon`.
  final RaftSlotStyle dropOverlayIcon;

  Map<String, RaftSlotStyle> get slots => {
    'dropOverlay': dropOverlay,
    'dropOverlayLabel': dropOverlayLabel,
    'dropOverlayIconCluster': dropOverlayIconCluster,
    'dropOverlayIcon': dropOverlayIcon,
  };
}

/// raft-ui recipe `composerDropOverlay` (`dist/components/composer/composer-drop-overlay.recipe.mjs`, index.mjs:18102).
///
/// Used by: ComposerDropOverlay, ComposerDropOverlayLabel, ComposerDropOverlayPrompt.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftComposerDropOverlayRecipe {
  static const String recipeName = 'composerDropOverlay';
  static const List<String> slotNames = [
    'dropOverlay',
    'dropOverlayLabel',
    'dropOverlayIconCluster',
    'dropOverlayIcon',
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

  static RaftComposerDropOverlayRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftComposerDropOverlayRecipeStyle(
      dropOverlay: s[0],
      dropOverlayLabel: s[1],
      dropOverlayIconCluster: s[2],
      dropOverlayIcon: s[3],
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
    [697, 1910, 2816, 1442, 1926, 1931, 2539, 953, 957, 966, 923, 894],
    [1442, 1446, 1926, 952, 2335, 2672, 1510, 1498, 2669, 1499, 2679],
    [2511, 1442, 1926, 1931, 1699, 2772],
    [2540, 2338, 923, 2577, 2522, 2525, 477],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
