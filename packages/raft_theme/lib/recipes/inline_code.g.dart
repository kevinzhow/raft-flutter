// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inlineCode`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `appearance` axis of `inlineCode` (default `default`).
enum RaftInlineCodeRecipeAppearance {
  default_('default'),
  message('message');

  const RaftInlineCodeRecipeAppearance(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftInlineCodeRecipe].
class RaftInlineCodeRecipeStyle {
  const RaftInlineCodeRecipeStyle({required this.root});

  /// Slot `root`.
  final RaftSlotStyle root;

  Map<String, RaftSlotStyle> get slots => {'root': root};
}

/// raft-ui recipe `inlineCode` (`dist/components/inline-code/inline-code.mjs`, index.mjs:13137).
///
/// Used by: InlineCode.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftInlineCodeRecipe {
  static const String recipeName = 'inlineCode';
  static const List<String> slotNames = ['root'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('appearance', ['default', 'message'], 'default', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftInlineCodeRecipeStyle resolve({
    RaftInlineCodeRecipeAppearance? appearance,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([appearance?.css], states, tokens);
    return RaftInlineCodeRecipeStyle(root: s[0]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [2548, 2475, 2509, 1496, 2651, 1497, 2679, 2805, 907],
    [
      2509,
      1496,
      2651,
      1906,
      952,
      2475,
      766,
      684,
      1944,
      1497,
      2805,
      2548,
      907,
      2461,
      2356,
      2679,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
  ];
}
