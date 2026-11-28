// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `textLinkVariants`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `variant` axis of `textLinkVariants` (default `muted`).
enum RaftTextLinkRecipeVariant {
  muted('muted'),
  strong('strong');

  const RaftTextLinkRecipeVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftTextLinkRecipe].
class RaftTextLinkRecipeStyle {
  const RaftTextLinkRecipeStyle({required this.base});

  /// Slot `base`.
  final RaftSlotStyle base;

  Map<String, RaftSlotStyle> get slots => {'base': base};
}

/// raft-ui recipe `textLinkVariants` (`dist/components/text-link/text-link.mjs`, index.mjs:2101).
///
/// Used by: TextLink.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTextLinkRecipe {
  static const String recipeName = 'textLinkVariants';
  static const List<String> slotNames = ['base'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['muted', 'strong'], 'muted', false),
    RaftRecipeAxis('inline', ['true', 'false'], null, true),
  ];

  static RaftTextLinkRecipeStyle resolve({
    RaftTextLinkRecipeVariant? variant,
    bool? inline,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [variant?.css, inline?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftTextLinkRecipeStyle(base: s[0]);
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
    [2507, 1362, 2734, 2239, 2297, 1464, 1377, 1387, 1478, 2653, 1830],
    [
      2507,
      1362,
      2734,
      2239,
      2297,
      1464,
      1377,
      1387,
      1478,
      2653,
      1830,
      976,
      777,
      784,
      778,
    ],
    [2507, 1362, 2734, 2239, 2297, 1464, 1377, 1387, 1482, 2648],
    [
      2507,
      1362,
      2734,
      2239,
      2297,
      1464,
      1377,
      1387,
      1482,
      2648,
      976,
      777,
      784,
      778,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0],
    [1],
    [0],
    [2],
    [3],
    [2],
  ];
}
