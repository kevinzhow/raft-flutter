// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerSuggestionList`.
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

/// raft-ui recipe `composerSuggestionList` (`dist/components/composer/composer-suggestion-list.mjs`, index.mjs:18595).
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
    [2043, 2992, 2925, 2460, 1245, 1244],
    [2460],
    [2970, 2096, 2469, 2695, 2476, 973, 2843, 2677, 2681, 2736],
    [1518, 1523, 191, 2344, 1020, 1013, 2628, 2606],
    [2644, 2631, 2608, 2490, 1575, 2834, 1568, 2845],
    [1518, 2970, 2045, 2858, 2719, 2307, 1058, 1587, 2694, 2631, 2643, 1575, 2833, 1572, 2843, 1934, 1092, 1072, 1076, 1073],
    [1518, 2310, 1519, 2045, 1585, 2858],
    [2741],
    [2310, 2920],
    [2328, 1518, 2153, 2310, 2741, 2045, 2051],
    [2834, 2845, 2310, 1519, 855, 2920],
    [2310, 2920, 1573, 2861, 2845],
    [2741, 1518, 2770, 2045, 2050, 2704, 952, 2848, 511],
    [2741, 183, 2758, 2845],
    [2741, 1518, 2759, 2045, 2050, 502, 2845],
    [1518, 1523],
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
