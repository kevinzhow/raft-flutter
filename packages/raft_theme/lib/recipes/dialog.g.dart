// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialog`.
// ignore_for_file: type=lint

import 'recipe_combination_table.dart';
import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `size` axis of `dialog` (default `md`); `css` is the value as written in the raft-ui source.
enum RaftDialogRecipeSize {
  sm('sm'), md('md'), lg('lg'), wide('wide');
  const RaftDialogRecipeSize(this.css); final String css;
}

/// `placement` axis of `dialog`; `css` is the value as written in the raft-ui source.
enum RaftDialogRecipePlacement {
  center('center'), top('top');
  const RaftDialogRecipePlacement(this.css); final String css;
}

/// `layer` axis of `dialog`; `css` is the value as written in the raft-ui source.
enum RaftDialogRecipeLayer {
  v0('0'), v1('1');
  const RaftDialogRecipeLayer(this.css); final String css;
}

/// Resolved slots of [RaftDialogRecipe].
class RaftDialogRecipeStyle {
  const RaftDialogRecipeStyle({
    required this.overlay, required this.portal, required this.content, required this.header,
    required this.body, required this.bodyFrame, required this.bodyScroll, required this.footer,
    required this.footerNote, required this.footerActions, required this.title, required this.description});
  final RaftSlotStyle
    overlay, portal, content, header, body, bodyFrame, bodyScroll, footer, footerNote, footerActions, title,
    description;
  Map<String, RaftSlotStyle> get slots => {
    'overlay': overlay, 'portal': portal, 'content': content, 'header': header, 'body': body,
    'bodyFrame': bodyFrame, 'bodyScroll': bodyScroll, 'footer': footer, 'footerNote': footerNote,
    'footerActions': footerActions, 'title': title, 'description': description};
}

/// raft-ui recipe `dialog` (`dist/components/dialog/dialog.mjs`, index.mjs:2553).
///
/// Used by: DialogBody, DialogContent, DialogDescription, DialogFooter, DialogFooterNote, DialogHeader, DialogOverlay, DialogTitle.
abstract final class RaftDialogRecipe {
  static const String recipeName = 'dialog';
  static const List<String> slotNames = [
    'overlay', 'portal', 'content', 'header', 'body', 'bodyFrame', 'bodyScroll', 'footer', 'footerNote',
    'footerActions', 'title', 'description'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md', 'lg', 'wide'], 'md', false),
    RaftRecipeAxis('placement', ['center', 'top'], null, true),
    RaftRecipeAxis('keyboard', ['false', 'true'], null, true),
    RaftRecipeAxis('bar', ['false', 'true'], 'false', false), RaftRecipeAxis('layer', ['0', '1'], null, true),
    RaftRecipeAxis('lifted', ['false', 'true'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
    RaftRecipeAxis('start', ['false', 'true'], null, true)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftDialogRecipeStyle resolve({
    RaftDialogRecipeSize? size, RaftDialogRecipePlacement? placement, bool? keyboard, bool? bar,
    RaftDialogRecipeLayer? layer, bool? lifted, bool? nested, bool? start,
    RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([size?.css, placement?.css, keyboard?.toString(), bar?.toString(), layer?.css, lifted?.toString(), nested?.toString(), start?.toString()], states, tokens);
    return RaftDialogRecipeStyle(
      overlay: s[0], portal: s[1], content: s[2], header: s[3], body: s[4], bodyFrame: s[5], bodyScroll: s[6],
      footer: s[7], footerNote: s[8], footerActions: s[9], title: s[10], description: s[11]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1517, 2025, 2987, 966],
    [],
    _classPrefix1,
    [1611, 2741, 1620, 2045, 2310, 1586, 2624, 2604, 292, 295],
    [2310, 1519, 2470, 2624, 2607, 2487, 1511, 1575, 2868, 2843],
    [2288, 2310, 1519, 536, 1507],
    [2288, 2310, 1519, 2624, 2602, 2487, 1575, 2868, 2843],
    [1518, 2741, 2045, 2051, 1427, 1429, 1425, 1426, 1586, 2624, 2487, 1511, 675, 153],
    [2081, 2196, 2189, 2866, 1575, 2842, 2862, 2848, 2282],
    [2341, 1518, 2741, 2045, 2051, 1586, 1427, 1429, 1425, 1426, 1430, 1431],
    [2081, 2310, 2843, 1575, 2854, 1568],
    [2081, 1575, 2868, 2848],
    [1518, 2741, 2045, 1427, 1429, 1425, 1426, 1586, 2624, 2487, 1511, 675, 153, 1527, 2049],
    [1517, 2025, 2987, 967],
    [2665, 2043, 2988],
    [1517, 2025, 966, 2988],
    [1517, 2025, 2988, 967],
    [1620, 2310, 292, 295, 1518, 1775, 2741, 2045, 1586, 1002, 2624, 2641, 1014, 2605, 108],
    [2310, 1575, 2868, 1518, 2288, 1519, 2465, 2475, 1512, 2843],
    [1518, 2045, 2051, 1427, 1429, 1425, 1426, 1586, 153, 2741, 1020, 2624, 1014, 2648, 1514, 676],
    [1518, 2045, 1427, 1429, 1425, 1426, 1586, 153, 2741, 1020, 2624, 1014, 2648, 1514, 676, 1527, 2049],
    [..._classPrefix1, 1421, 1424, 1420],
    _classPrefix2,
    [..._classPrefix2, 1421, 1424, 1420],
    _classPrefix3,
    [..._classPrefix3, 1421, 1424, 1420],
    _classPrefix4,
    [..._classPrefix4, 1421, 1424, 1420],
    _classPrefix5,
    [..._classPrefix5, 1421, 1424, 1420],
    _classPrefix6,
    [..._classPrefix6, 1421, 1424, 1420],
    _classPrefix7,
    [..._classPrefix7, 1421, 1424, 1420],
    _classPrefix8,
    [..._classPrefix8, 1421, 1424, 1420],
  ];
  static const List<int> _classPrefix0 = [1517, 2888, 2072, 2987, 1518, 2961, 207, 1523, 2095, 2460, 2464, 2697, 973, 2843, 2736, 2677, 2681];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2139];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2280, 2281, 2194];
  static const List<int> _classPrefix3 = [..._classPrefix0, 2172];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2280, 2281, 2194];
  static const List<int> _classPrefix5 = [..._classPrefix0, 2140];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2280, 2281, 2194];
  static const List<int> _classPrefix7 = [..._classPrefix0, 2144, 1814];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2280, 2281, 2194];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const _combos = RaftRecipeCombinationTable(5832, [
    RaftRecipeCombinationColumn([(stride: 27, options: 3), (stride: 3, options: 3)], [0, 0, 13, 0, 0, 13, 15, 15, 16]),
    RaftRecipeCombinationColumn([(stride: 9, options: 3)], [1, 1, 14]),
    RaftRecipeCombinationColumn([(stride: 1458, options: 4), (stride: 486, options: 3), (stride: 162, options: 3)], [2, 2, 21, 2, 2, 21, 22, 22, 23, 24, 24, 25, 24, 24, 25, 26, 26, 27, 28, 28, 29, 28, 28, 29, 30, 30, 31, 32, 32, 33, 32, 32, 33, 34, 34, 35]),
    RaftRecipeCombinationColumn([(stride: 81, options: 2)], [3, 17]),
    RaftRecipeCombinationColumn([(stride: 81, options: 2)], [4, 18]),
    RaftRecipeCombinationColumn([], [5]),
    RaftRecipeCombinationColumn([], [6]),
    RaftRecipeCombinationColumn([(stride: 81, options: 2), (stride: 1, options: 3)], [7, 7, 12, 19, 19, 20]),
    RaftRecipeCombinationColumn([], [8]),
    RaftRecipeCombinationColumn([], [9]),
    RaftRecipeCombinationColumn([], [10]),
    RaftRecipeCombinationColumn([], [11]),
  ]);
}
