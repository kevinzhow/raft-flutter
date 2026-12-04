// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composerSuggestionList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `iconVariant` axis of `composerSuggestionList` (default `avatar`).
enum RaftComposerSuggestionListRecipeIconVariant {
  avatar('avatar'),
  framed('framed'),
  auxiliary('auxiliary'),
  inline('inline');

  const RaftComposerSuggestionListRecipeIconVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// `metaVariant` axis of `composerSuggestionList` (default `text`).
enum RaftComposerSuggestionListRecipeMetaVariant {
  text('text'),
  code('code');

  const RaftComposerSuggestionListRecipeMetaVariant(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftComposerSuggestionListRecipe].
class RaftComposerSuggestionListRecipeStyle {
  const RaftComposerSuggestionListRecipeStyle({
    required this.positioner,
    required this.popup,
    required this.root,
    required this.group,
    required this.groupLabel,
    required this.item,
    required this.content,
    required this.icon,
    required this.title,
    required this.aside,
    required this.meta,
  });

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `popup`.
  final RaftSlotStyle popup;

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `group`.
  final RaftSlotStyle group;

  /// Slot `groupLabel`.
  final RaftSlotStyle groupLabel;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `icon`.
  final RaftSlotStyle icon;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `aside`.
  final RaftSlotStyle aside;

  /// Slot `meta`.
  final RaftSlotStyle meta;

  Map<String, RaftSlotStyle> get slots => {
    'positioner': positioner,
    'popup': popup,
    'root': root,
    'group': group,
    'groupLabel': groupLabel,
    'item': item,
    'content': content,
    'icon': icon,
    'title': title,
    'aside': aside,
    'meta': meta,
  };
}

/// raft-ui recipe `composerSuggestionList` (`dist/components/composer/composer-suggestion-list.mjs`, index.mjs:18198).
///
/// Used by: ComposerSuggestionAside, ComposerSuggestionContent, ComposerSuggestionGroup, ComposerSuggestionGroupLabel, ComposerSuggestionIcon, ComposerSuggestionList, ComposerSuggestionMeta, ComposerSuggestionOption, ComposerSuggestionTitle.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftComposerSuggestionListRecipe {
  static const String recipeName = 'composerSuggestionList';
  static const List<String> slotNames = [
    'positioner',
    'popup',
    'root',
    'group',
    'groupLabel',
    'item',
    'content',
    'icon',
    'title',
    'aside',
    'meta',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('separated', ['true', 'false'], 'false', false),
    RaftRecipeAxis(
      'iconVariant',
      ['avatar', 'framed', 'auxiliary', 'inline'],
      'avatar',
      false,
    ),
    RaftRecipeAxis('metaVariant', ['text', 'code'], 'text', false),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftComposerSuggestionListRecipeStyle resolve({
    bool? separated,
    RaftComposerSuggestionListRecipeIconVariant? iconVariant,
    RaftComposerSuggestionListRecipeMetaVariant? metaVariant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots(
      [separated?.toString(), iconVariant?.css, metaVariant?.css],
      states,
      tokens,
    );
    return RaftComposerSuggestionListRecipeStyle(
      positioner: s[0],
      popup: s[1],
      root: s[2],
      group: s[3],
      groupLabel: s[4],
      item: s[5],
      content: s[6],
      icon: s[7],
      title: s[8],
      aside: s[9],
      meta: s[10],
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
    [1924, 2818, 2758, 2322, 1183, 1182],
    [2322],
    [2797, 1977, 2330, 2539, 2336, 927, 2679, 2522, 2526, 2576],
    [1442, 1446, 176, 2217, 972, 965, 2475, 2454],
    [2491, 2478, 2456, 2350, 1498, 2670, 1491, 2681],
    [
      1442,
      2797,
      1926,
      2694,
      2185,
      1008,
      1509,
      2538,
      2478,
      2490,
      1498,
      2669,
      1495,
      2679,
      1839,
      1042,
      1022,
      1026,
      1023,
    ],
    [1442, 2188, 1443, 1926, 1507, 2694],
    [2579],
    [2188, 2754],
    [2205, 1442, 2030, 2188, 2579, 1926, 1932],
    [2670, 2681, 2188, 1443, 816, 2754],
    [2188, 2754, 1496, 2697, 2681],
    [2579, 1442, 2608, 1926, 1931, 2548, 907, 2684, 485],
    [2579, 170, 2596, 2681],
    [2579, 1442, 2597, 1926, 1931, 476, 2681],
    [1442, 1446],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 12, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 13, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 13, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 14, 8, 9, 10],
    [0, 1, 2, 3, 4, 5, 6, 14, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 10],
    [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 12, 8, 9, 10],
    [0, 1, 2, 15, 4, 5, 6, 12, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 13, 8, 9, 10],
    [0, 1, 2, 15, 4, 5, 6, 13, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 14, 8, 9, 10],
    [0, 1, 2, 15, 4, 5, 6, 14, 8, 9, 11],
  ];
}
