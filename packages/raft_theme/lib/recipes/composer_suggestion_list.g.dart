// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composerSuggestionList`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `composerSuggestionList` (`dist/components/composer/composer-suggestion-list.mjs`, index.mjs:17506).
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

  static RaftComposerSuggestionListRecipeStyle resolve({
    bool? separated,
    RaftComposerSuggestionListRecipeIconVariant? iconVariant,
    RaftComposerSuggestionListRecipeMetaVariant? metaVariant,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [separated?.toString(), iconVariant?.css, metaVariant?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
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
    [1895, 2796, 2735, 2297, 1171, 1170],
    [2297],
    [2775, 1953, 2305, 2512, 2311, 916, 2648, 2495, 2499, 2546],
    [1425, 1429, 170, 2191, 961, 954, 2450, 2429],
    [2466, 2453, 2431, 2324, 1481, 2638, 1474, 2650],
    [
      1425,
      2775,
      1897,
      2663,
      2160,
      997,
      1492,
      2511,
      2453,
      2465,
      1481,
      2637,
      1478,
      2648,
      1815,
      1030,
      1010,
      1014,
      1011,
    ],
    [1425, 2163, 1426, 1897, 1490, 2663],
    [2549],
    [2163, 2731],
    [2179, 1425, 2006, 2163, 2549, 1897, 1903],
    [2638, 2650, 2163, 1426, 805, 2731],
    [2163, 2731, 1479, 2666, 2650],
    [2549, 1425, 2577, 1897, 1902, 2521, 896, 2653, 482],
    [2549, 164, 2565, 2650],
    [2549, 1425, 2566, 1897, 1902, 473, 2650],
    [1425, 1429],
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
