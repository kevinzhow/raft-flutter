// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `markdown`.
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

/// raft-ui recipe `markdown` (`dist/components/markdown/markdown.recipe.mjs`, index.mjs:13542).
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
    [2072, 1572, 2850],
    [2182, 2062],
    [2728, 2928, 1455, 2929, 2697, 2854, 1952, 1458, 1948, 2464, 1562],
    [722, 2711, 1000, 2644, 2669, 1039, 2729, 2874],
    [2182, 2524, 2084],
    [2181],
    [2362, 1015, 1018, 2520, 2855, 2415],
    [2364, 1004, 1024, 1017],
    [2363, 2976, 2174, 2702, 1003, 1017, 973],
    [1007, 1004, 2840],
    [2060],
    [2639, 2651, 1004, 1006, 1017, 2416, 956, 2865, 1580, 2981, 2850],
    [2639, 2651, 1004, 1006, 1017, 2416],
    [2340, 809],
    [1956, 2174, 2363, 2702, 1003, 1017],
    [2025, 2069, 2986],
    [2182, 2524, 2083],
    [1572, 2850, 2351, 2182, 2824],
    [1572, 2850, 2350, 2182, 2823],
    [1572, 2850, 2350, 2182, 2822],
    [1572, 2850, 2348, 2181, 2830],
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
