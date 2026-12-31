// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `dialog`.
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
    [1521, 2029, 2994, 970],
    [],
    _classPrefix1,
    [1615, 2748, 1624, 2049, 2314, 1590, 2631, 2611, 293, 296],
    [2314, 1523, 2474, 2631, 2614, 2491, 1515, 1579, 2875, 2850],
    [2292, 2314, 1523, 538, 1511],
    [2292, 2314, 1523, 2631, 2609, 2491, 1579, 2875, 2850],
    [1522, 2748, 2049, 2055, 1431, 1433, 1429, 1430, 1590, 2631, 2491, 1515, 679, 154],
    [2085, 2200, 2193, 2873, 1579, 2849, 2869, 2855, 2286],
    [2345, 1522, 2748, 2049, 2055, 1590, 1431, 1433, 1429, 1430, 1434, 1435],
    [2085, 2314, 2850, 1579, 2861, 1572],
    [2085, 1579, 2875, 2855],
    [1522, 2748, 2049, 1431, 1433, 1429, 1430, 1590, 2631, 2491, 1515, 679, 154, 1531, 2053],
    [1521, 2029, 2994, 971],
    [2672, 2047, 2995],
    [1521, 2029, 970, 2995],
    [1521, 2029, 2995, 971],
    [1624, 2314, 293, 296, 1522, 1779, 2748, 2049, 1590, 1006, 2631, 2648, 1018, 2612, 109],
    [2314, 1579, 2875, 1522, 2292, 1523, 2469, 2479, 1516, 2850],
    [1522, 2049, 2055, 1431, 1433, 1429, 1430, 1590, 154, 2748, 1024, 2631, 1018, 2655, 1518, 680],
    [1522, 2049, 1431, 1433, 1429, 1430, 1590, 154, 2748, 1024, 2631, 1018, 2655, 1518, 680, 1531, 2053],
    [..._classPrefix1, 1425, 1428, 1424],
    _classPrefix2,
    [..._classPrefix2, 1425, 1428, 1424],
    _classPrefix3,
    [..._classPrefix3, 1425, 1428, 1424],
    _classPrefix4,
    [..._classPrefix4, 1425, 1428, 1424],
    _classPrefix5,
    [..._classPrefix5, 1425, 1428, 1424],
    _classPrefix6,
    [..._classPrefix6, 1425, 1428, 1424],
    _classPrefix7,
    [..._classPrefix7, 1425, 1428, 1424],
    _classPrefix8,
    [..._classPrefix8, 1425, 1428, 1424],
  ];
  static const List<int> _classPrefix0 = [1521, 2895, 2076, 2994, 1522, 2968, 208, 1527, 2099, 2464, 2468, 2704, 977, 2850, 2743, 2684, 2688];
  static const List<int> _classPrefix1 = [..._classPrefix0, 2143];
  static const List<int> _classPrefix2 = [..._classPrefix1, 2284, 2285, 2198];
  static const List<int> _classPrefix3 = [..._classPrefix0, 2176];
  static const List<int> _classPrefix4 = [..._classPrefix3, 2284, 2285, 2198];
  static const List<int> _classPrefix5 = [..._classPrefix0, 2144];
  static const List<int> _classPrefix6 = [..._classPrefix5, 2284, 2285, 2198];
  static const List<int> _classPrefix7 = [..._classPrefix0, 2148, 1818];
  static const List<int> _classPrefix8 = [..._classPrefix7, 2284, 2285, 2198];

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
