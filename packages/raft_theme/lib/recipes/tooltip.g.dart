// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `tooltip`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftTooltipRecipe].
class RaftTooltipRecipeStyle {
  const RaftTooltipRecipeStyle({
    required this.trigger,
    required this.positioner,
    required this.content,
    required this.body,
    required this.bodyIcon,
    required this.bodyText,
    required this.arrow,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `bodyIcon`.
  final RaftSlotStyle bodyIcon;

  /// Slot `bodyText`.
  final RaftSlotStyle bodyText;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'positioner': positioner,
    'content': content,
    'body': body,
    'bodyIcon': bodyIcon,
    'bodyText': bodyText,
    'arrow': arrow,
  };
}

/// raft-ui recipe `tooltip` (`dist/components/tooltip/tooltip.mjs`, index.mjs:7507).
///
/// Used by: TooltipContent, TooltipTrigger.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftTooltipRecipe {
  static const String recipeName = 'tooltip';
  static const List<String> slotNames = [
    'trigger',
    'positioner',
    'content',
    'body',
    'bodyIcon',
    'bodyText',
    'arrow',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('hasLeadingIcon', ['true', 'false'], null, true),
  ];

  static RaftTooltipRecipeStyle resolve({
    bool? hasLeadingIcon,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [hasLeadingIcon?.toString()],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftTooltipRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      content: s[2],
      body: s[3],
      bodyIcon: s[4],
      bodyText: s[5],
      arrow: s[6],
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
    [2533],
    [1895, 2796, 2395, 2297, 1170],
    [
      2395,
      2484,
      1878,
      2016,
      2163,
      2453,
      2465,
      2289,
      2297,
      2719,
      1390,
      1399,
      1350,
      1349,
      1225,
      1223,
      1272,
      2185,
      2511,
      915,
      2655,
      1481,
      1478,
      2546,
      1779,
      1778,
    ],
    [
      938,
      2163,
      2647,
      2778,
      2784,
      35,
      37,
      32,
      28,
      397,
      30,
      31,
      33,
      34,
      398,
      36,
      29,
    ],
    [2549, 331, 347, 344],
    [2163, 1426],
    [
      2395,
      1425,
      2303,
      1115,
      1081,
      1080,
      1105,
      1101,
      1110,
      1111,
      1099,
      1091,
      1089,
      1090,
    ],
    [
      2163,
      2647,
      2778,
      2784,
      35,
      37,
      32,
      28,
      397,
      30,
      31,
      33,
      34,
      398,
      36,
      29,
      1425,
      1897,
      1503,
    ],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6],
    [0, 1, 2, 7, 4, 5, 6],
    [0, 1, 2, 3, 4, 5, 6],
  ];
}
