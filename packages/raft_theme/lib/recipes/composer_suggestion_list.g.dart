// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerSuggestionList`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `iconVariant` axis of `composerSuggestionList` (default `avatar`); `css` is the value as written in the raft-ui source.
enum RaftComposerSuggestionListRecipeIconVariant {
  avatar('avatar'), framed('framed'), auxiliary('auxiliary'), inline('inline');
  const RaftComposerSuggestionListRecipeIconVariant(this.css); final String css;
}

/// `metaVariant` axis of `composerSuggestionList` (default `text`); `css` is the value as written in the raft-ui source.
enum RaftComposerSuggestionListRecipeMetaVariant {
  text('text'), code('code');
  const RaftComposerSuggestionListRecipeMetaVariant(this.css); final String css;
}

/// Resolved slots of [RaftComposerSuggestionListRecipe].
class RaftComposerSuggestionListRecipeStyle {
  const RaftComposerSuggestionListRecipeStyle({
    required this.positioner, required this.popup, required this.root, required this.group,
    required this.groupLabel, required this.item, required this.content, required this.icon,
    required this.title, required this.aside, required this.meta});
  final RaftSlotStyle positioner, popup, root, group, groupLabel, item, content, icon, title, aside, meta;
  Map<String, RaftSlotStyle> get slots => {
    'positioner': positioner, 'popup': popup, 'root': root, 'group': group, 'groupLabel': groupLabel,
    'item': item, 'content': content, 'icon': icon, 'title': title, 'aside': aside, 'meta': meta};
}

/// raft-ui recipe `composerSuggestionList` (`dist/components/composer/composer-suggestion-list.mjs`, index.mjs:18600).
///
/// Used by: ComposerSuggestionAside, ComposerSuggestionContent, ComposerSuggestionGroup, ComposerSuggestionGroupLabel, ComposerSuggestionIcon, ComposerSuggestionList, ComposerSuggestionMeta, ComposerSuggestionOption, ComposerSuggestionTitle.
abstract final class RaftComposerSuggestionListRecipe {
  static const String recipeName = 'composerSuggestionList';
  static const List<String> slotNames = [
    'positioner', 'popup', 'root', 'group', 'groupLabel', 'item', 'content', 'icon', 'title', 'aside', 'meta'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('separated', ['true', 'false'], 'false', false),
    RaftRecipeAxis('iconVariant', ['avatar', 'framed', 'auxiliary', 'inline'], 'avatar', false),
    RaftRecipeAxis('metaVariant', ['text', 'code'], 'text', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerSuggestionListRecipeStyle resolve({
    bool? separated, RaftComposerSuggestionListRecipeIconVariant? iconVariant,
    RaftComposerSuggestionListRecipeMetaVariant? metaVariant, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([separated?.toString(), iconVariant?.css, metaVariant?.css], states, tokens);
    return RaftComposerSuggestionListRecipeStyle(
      positioner: s[0], popup: s[1], root: s[2], group: s[3], groupLabel: s[4], item: s[5], content: s[6],
      icon: s[7], title: s[8], aside: s[9], meta: s[10]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2047, 2999, 2932, 2464, 1249, 1248],
    [2464],
    [2977, 2100, 2473, 2702, 2480, 977, 2850, 2684, 2688, 2743],
    [1522, 1527, 192, 2348, 1024, 1017, 2635, 2613],
    [2651, 2638, 2615, 2494, 1579, 2841, 1572, 2852],
    [1522, 2977, 2049, 2865, 2726, 2311, 1062, 1591, 2701, 2638, 2650, 1579, 2840, 1576, 2850, 1938, 1096, 1076, 1080, 1077],
    [1522, 2314, 1523, 2049, 1589, 2865],
    [2748],
    [2314, 2927],
    [2332, 1522, 2157, 2314, 2748, 2049, 2055],
    [2841, 2852, 2314, 1523, 859, 2927],
    [2314, 2927, 1577, 2868, 2852],
    [2748, 1522, 2777, 2049, 2054, 2711, 956, 2855, 513],
    [2748, 184, 2765, 2852],
    [2748, 1522, 2766, 2049, 2054, 504, 2852],
    [1522, 1527],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10], [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 12, 8, 9, 10], [0, 1, 2, 3, 4, 5, 6, 12, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 13, 8, 9, 10], [0, 1, 2, 3, 4, 5, 6, 13, 8, 9, 11],
    [0, 1, 2, 3, 4, 5, 6, 14, 8, 9, 10], [0, 1, 2, 3, 4, 5, 6, 14, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 10], [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 12, 8, 9, 10], [0, 1, 2, 15, 4, 5, 6, 12, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 13, 8, 9, 10], [0, 1, 2, 15, 4, 5, 6, 13, 8, 9, 11],
    [0, 1, 2, 15, 4, 5, 6, 14, 8, 9, 10], [0, 1, 2, 15, 4, 5, 6, 14, 8, 9, 11],
  ];
}
