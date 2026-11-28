// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `kbdButton`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftKbdButtonRecipe].
class RaftKbdButtonRecipeStyle {
  const RaftKbdButtonRecipeStyle({
    required this.root,
    required this.placeholder,
    required this.caret,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `placeholder`.
  final RaftSlotStyle placeholder;

  /// Slot `caret`.
  final RaftSlotStyle caret;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'placeholder': placeholder,
    'caret': caret,
  };
}

/// raft-ui recipe `kbdButton` (`dist/components/kbd-button/kbd-button.mjs`, index.mjs:30601).
///
/// Used by: KbdButton, KbdButtonCaret, KbdButtonPlaceholder.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftKbdButtonRecipe {
  static const String recipeName = 'kbdButton';
  static const List<String> slotNames = ['root', 'placeholder', 'caret'];
  static const List<RaftRecipeAxis> axes = [];

  static RaftKbdButtonRecipeStyle resolve({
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
    return RaftKbdButtonRecipeStyle(root: s[0], placeholder: s[1], caret: s[2]);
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
      2484,
      1879,
      2549,
      1897,
      1490,
      761,
      162,
      2511,
      2311,
      997,
      2533,
      2297,
      2710,
      1389,
      723,
      735,
      2237,
      2235,
      2236,
      1464,
      1325,
      1326,
      1324,
      1329,
      1327,
      1328,
      1321,
      1322,
      1320,
      1323,
      1273,
      1275,
      1274,
    ],
    [2449, 2779, 1481, 2637, 2650],
    [938, 1694, 2761, 2549, 898],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
  ];
}
