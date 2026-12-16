// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `markdown`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `level` axis of `markdown`; `css` is the value as written in the raft-ui source.
enum RaftMarkdownRecipeLevel {
  v1('1'), v2('2'), v3('3'), v4('4'), v5('5'), v6('6');
  const RaftMarkdownRecipeLevel(this.css); final String css;
}

/// Resolved slots of [RaftMarkdownRecipe].
class RaftMarkdownRecipeStyle {
  const RaftMarkdownRecipeStyle({
    required this.heading, required this.paragraph, required this.link, required this.mark,
    required this.list, required this.listItem, required this.blockquote, required this.rule,
    required this.tableScroll, required this.table, required this.tableRow, required this.headerCell,
    required this.cell, required this.checkbox, required this.image, required this.inlineCode});
  final RaftSlotStyle
    heading, paragraph, link, mark, list, listItem, blockquote, rule, tableScroll, table, tableRow,
    headerCell, cell, checkbox, image, inlineCode;
  Map<String, RaftSlotStyle> get slots => {
    'heading': heading, 'paragraph': paragraph, 'link': link, 'mark': mark, 'list': list,
    'listItem': listItem, 'blockquote': blockquote, 'rule': rule, 'tableScroll': tableScroll, 'table': table,
    'tableRow': tableRow, 'headerCell': headerCell, 'cell': cell, 'checkbox': checkbox, 'image': image,
    'inlineCode': inlineCode};
}

/// raft-ui recipe `markdown` (`dist/components/markdown/markdown.recipe.mjs`, index.mjs:13537).
///
/// Used by: MarkdownBlockquote, MarkdownCell, MarkdownCheckbox, MarkdownHeaderCell, MarkdownHeading, MarkdownImage, MarkdownInlineCode, MarkdownLink, MarkdownList, MarkdownListItem, MarkdownMark, MarkdownOrderedList, MarkdownParagraph, MarkdownRule, MarkdownTable, MarkdownTableRow, MarkdownTableScroll.
abstract final class RaftMarkdownRecipe {
  static const String recipeName = 'markdown';
  static const List<String> slotNames = [
    'heading', 'paragraph', 'link', 'mark', 'list', 'listItem', 'blockquote', 'rule', 'tableScroll', 'table',
    'tableRow', 'headerCell', 'cell', 'checkbox', 'image', 'inlineCode'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('level', ['1', '2', '3', '4', '5', '6'], null, true),
    RaftRecipeAxis('ordered', ['false', 'true'], 'false', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftMarkdownRecipeStyle resolve({
    RaftMarkdownRecipeLevel? level, bool? ordered, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([level?.css, ordered?.toString()], states, tokens);
    return RaftMarkdownRecipeStyle(
      heading: s[0], paragraph: s[1], link: s[2], mark: s[3], list: s[4], listItem: s[5], blockquote: s[6],
      rule: s[7], tableScroll: s[8], table: s[9], tableRow: s[10], headerCell: s[11], cell: s[12],
      checkbox: s[13], image: s[14], inlineCode: s[15]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2068, 1568, 2843],
    [2178, 2058],
    [2721, 2921, 1451, 2922, 2690, 2847, 1948, 1454, 1944, 2460, 1558],
    [718, 2704, 996, 2637, 2662, 1035, 2722, 2867],
    [2178, 2520, 2080],
    [2177],
    [2358, 1011, 1014, 2516, 2848, 2411],
    [2360, 1000, 1020, 1013],
    [2359, 2969, 2170, 2695, 999, 1013, 969],
    [1003, 1000, 2833],
    [2056],
    [2632, 2644, 1000, 1002, 1013, 2412, 952, 2858, 1576, 2974, 2843],
    [2632, 2644, 1000, 1002, 1013, 2412],
    [2336, 805],
    [1952, 2170, 2359, 2695, 999, 1013],
    [2021, 2065, 2979],
    [2178, 2520, 2079],
    [1568, 2843, 2347, 2178, 2817],
    [1568, 2843, 2346, 2178, 2816],
    [1568, 2843, 2346, 2178, 2815],
    [1568, 2843, 2344, 2177, 2823],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [0, 1, 2, 3, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [17, 1, 2, 3, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [18, 1, 2, 3, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [19, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [19, 1, 2, 3, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    ..._combinationBlock0,
    ..._combinationBlock0,
    ..._combinationBlock0,
  ];

  static const List<List<int>> _combinationBlock0 = [
    [20, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
    [20, 1, 2, 3, 16, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
