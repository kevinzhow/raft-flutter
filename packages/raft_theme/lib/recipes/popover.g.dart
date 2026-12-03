// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `popover`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `size` axis of `popover`.
enum RaftPopoverRecipeSize {
  default_('default'),
  item('item');

  const RaftPopoverRecipeSize(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftPopoverRecipe].
class RaftPopoverRecipeStyle {
  const RaftPopoverRecipeStyle({
    required this.trigger,
    required this.positioner,
    required this.content,
    required this.header,
    required this.body,
    required this.actions,
    required this.separator,
    required this.title,
    required this.description,
    required this.close,
    required this.arrow,
    required this.backdrop,
    required this.viewport,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `header`.
  final RaftSlotStyle header;

  /// Slot `body`.
  final RaftSlotStyle body;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `title`.
  final RaftSlotStyle title;

  /// Slot `description`.
  final RaftSlotStyle description;

  /// Slot `close`.
  final RaftSlotStyle close;

  /// Slot `arrow`.
  final RaftSlotStyle arrow;

  /// Slot `backdrop`.
  final RaftSlotStyle backdrop;

  /// Slot `viewport`.
  final RaftSlotStyle viewport;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'positioner': positioner,
    'content': content,
    'header': header,
    'body': body,
    'actions': actions,
    'separator': separator,
    'title': title,
    'description': description,
    'close': close,
    'arrow': arrow,
    'backdrop': backdrop,
    'viewport': viewport,
  };
}

/// raft-ui recipe `popover` (`dist/components/popover/popover.mjs`, index.mjs:7777).
///
/// Used by: CoachMarkContent, MobileNavServerPopoverContent, PopoverActions, PopoverArrow, PopoverBackdrop, PopoverBody, PopoverClose, PopoverContent, PopoverDescription, PopoverHeader, PopoverPopup, PopoverSeparator, PopoverTitle, PopoverTrigger, PopoverViewport.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPopoverRecipe {
  static const String recipeName = 'popover';
  static const List<String> slotNames = [
    'trigger',
    'positioner',
    'content',
    'header',
    'body',
    'actions',
    'separator',
    'title',
    'description',
    'close',
    'arrow',
    'backdrop',
    'viewport',
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['default', 'item'], null, true),
  ];

  static RaftPopoverRecipeStyle resolve({
    RaftPopoverRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [size?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftPopoverRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      content: s[2],
      header: s[3],
      body: s[4],
      actions: s[5],
      separator: s[6],
      title: s[7],
      description: s[8],
      close: s[9],
      arrow: s[10],
      backdrop: s[11],
      viewport: s[12],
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
    [1895, 2796, 2297, 1170, 1171],
    _classPrefix0,
    [1425, 1897, 1901, 2454, 2147, 1491, 2466, 2405, 2351],
    [1425, 2163, 1429, 1490, 2456, 2434, 2326, 1910],
    [1425, 1433, 1897, 1903, 1491, 2456, 2326, 1910],
    [961, 954],
    [1939, 1481, 2659, 1474, 2648],
    [1939, 1481, 2647, 2653],
    [
      1879,
      1897,
      1902,
      2297,
      2725,
      1690,
      2173,
      2511,
      2451,
      1481,
      2647,
      1474,
      2648,
      1817,
      697,
      1464,
      475,
    ],
    [
      2563,
      2501,
      955,
      916,
      1077,
      1079,
      1078,
      1112,
      1114,
      1113,
      1100,
      1103,
      1102,
      1106,
      1107,
      1108,
      1092,
      1094,
      1093,
      1095,
      1096,
      1097,
      1082,
      1083,
      1084,
      1085,
      1087,
      1086,
    ],
    [1424, 1881, 934],
    [938],
    [..._classPrefix0, 2766, 1992],
  ];
  static const List<int> _classPrefix0 = [
    1943,
    2175,
    2302,
    2297,
    2512,
    916,
    2648,
    2546,
    2495,
    2499,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
    [0, 1, 13, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12],
  ];
}
