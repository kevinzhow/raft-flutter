// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composer`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftComposerRecipe].
class RaftComposerRecipeStyle {
  const RaftComposerRecipeStyle({
    required this.root,
    required this.inputFrame,
    required this.input,
    required this.toolbar,
    required this.actions,
    required this.meta,
    required this.iconButton,
    required this.submit,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `inputFrame`.
  final RaftSlotStyle inputFrame;

  /// Slot `input`.
  final RaftSlotStyle input;

  /// Slot `toolbar`.
  final RaftSlotStyle toolbar;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  /// Slot `iconButton`.
  final RaftSlotStyle iconButton;

  /// Slot `submit`.
  final RaftSlotStyle submit;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'inputFrame': inputFrame,
    'input': input,
    'toolbar': toolbar,
    'actions': actions,
    'meta': meta,
    'iconButton': iconButton,
    'submit': submit,
  };
}

/// raft-ui recipe `composer` (`dist/components/composer/composer.recipe.mjs`, index.mjs:16880).
///
/// Used by: Composer, ComposerActions, ComposerIconButton, ComposerInput, ComposerMeta, ComposerSubmit, ComposerToolbar.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftComposerRecipe {
  static const String recipeName = 'composer';
  static const List<String> slotNames = [
    'root',
    'inputFrame',
    'input',
    'toolbar',
    'actions',
    'meta',
    'iconButton',
    'submit',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('icon', ['true', 'false'], null, true),
  ];

  static RaftComposerRecipeStyle resolve({
    bool? icon,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [icon?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftComposerRecipeStyle(
      root: s[0],
      inputFrame: s[1],
      input: s[2],
      toolbar: s[3],
      actions: s[4],
      meta: s[5],
      iconButton: s[6],
      submit: s[7],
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
      1425,
      2775,
      1429,
      1491,
      2313,
      2512,
      942,
      2454,
      2433,
      2334,
      953,
      912,
      2648,
      2547,
      1807,
    ],
    [2775, 2163, 573],
    [
      1944,
      2775,
      2485,
      934,
      2297,
      1412,
      2151,
      2449,
      1481,
      2635,
      1480,
      2648,
      2360,
    ],
    [1425, 1897, 1901, 2201, 1500, 2096],
    [1425, 1897, 1500],
    [2572, 2511, 2653, 2125, 2122, 2067, 2061, 1375, 1373, 776, 774, 457],
    [2511],
    [2511, 2125, 2122, 2067, 2061],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 4, 5, 6],
    [0, 1, 2, 3, 4, 4, 5, 7],
    [0, 1, 2, 3, 4, 4, 5, 6],
  ];
}
