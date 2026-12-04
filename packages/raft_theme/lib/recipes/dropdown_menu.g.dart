// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dropdownMenu`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftDropdownMenuRecipe].
class RaftDropdownMenuRecipeStyle {
  const RaftDropdownMenuRecipeStyle({
    required this.trigger,
    required this.positioner,
    required this.content,
    required this.item,
    required this.radioItem,
    required this.submenuTrigger,
    required this.itemLabel,
    required this.footer,
    required this.pinnedFooter,
    required this.pinnedFooterSeparator,
    required this.label,
    required this.shortcut,
    required this.itemCount,
    required this.separator,
    required this.indicator,
    required this.radioLabel,
  });

  /// Slot `trigger`.
  final RaftSlotStyle trigger;

  /// Slot `positioner`.
  final RaftSlotStyle positioner;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `item`.
  final RaftSlotStyle item;

  /// Slot `radioItem`.
  final RaftSlotStyle radioItem;

  /// Slot `submenuTrigger`.
  final RaftSlotStyle submenuTrigger;

  /// Slot `itemLabel`.
  final RaftSlotStyle itemLabel;

  /// Slot `footer`.
  final RaftSlotStyle footer;

  /// Slot `pinnedFooter`.
  final RaftSlotStyle pinnedFooter;

  /// Slot `pinnedFooterSeparator`.
  final RaftSlotStyle pinnedFooterSeparator;

  /// Slot `label`.
  final RaftSlotStyle label;

  /// Slot `shortcut`.
  final RaftSlotStyle shortcut;

  /// Slot `itemCount`.
  final RaftSlotStyle itemCount;

  /// Slot `separator`.
  final RaftSlotStyle separator;

  /// Slot `indicator`.
  final RaftSlotStyle indicator;

  /// Slot `radioLabel`.
  final RaftSlotStyle radioLabel;

  Map<String, RaftSlotStyle> get slots => {
    'trigger': trigger,
    'positioner': positioner,
    'content': content,
    'item': item,
    'radioItem': radioItem,
    'submenuTrigger': submenuTrigger,
    'itemLabel': itemLabel,
    'footer': footer,
    'pinnedFooter': pinnedFooter,
    'pinnedFooterSeparator': pinnedFooterSeparator,
    'label': label,
    'shortcut': shortcut,
    'itemCount': itemCount,
    'separator': separator,
    'indicator': indicator,
    'radioLabel': radioLabel,
  };
}

/// raft-ui recipe `dropdownMenu` (`dist/components/dropdown-menu/dropdown-menu.mjs`, index.mjs:6979).
///
/// Used by: DropdownMenuCheckboxItem, DropdownMenuContent, DropdownMenuFooter, DropdownMenuItem, DropdownMenuItemCount, DropdownMenuItemLabel, DropdownMenuLabel, DropdownMenuLinkItem, DropdownMenuPinnedFooter, DropdownMenuPopup, DropdownMenuRadioItem, DropdownMenuSeparator, DropdownMenuShortcut, DropdownMenuSubmenuTrigger, DropdownMenuTrigger, MessageReactionPickerContent.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftDropdownMenuRecipe {
  static const String recipeName = 'dropdownMenu';
  static const List<String> slotNames = [
    'trigger',
    'positioner',
    'content',
    'item',
    'radioItem',
    'submenuTrigger',
    'itemLabel',
    'footer',
    'pinnedFooter',
    'pinnedFooterSeparator',
    'label',
    'shortcut',
    'itemCount',
    'separator',
    'indicator',
    'radioLabel',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftDropdownMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([], states, tokens);
    return RaftDropdownMenuRecipeStyle(
      trigger: s[0],
      positioner: s[1],
      content: s[2],
      item: s[3],
      radioItem: s[4],
      submenuTrigger: s[5],
      itemLabel: s[6],
      footer: s[7],
      pinnedFooter: s[8],
      pinnedFooterSeparator: s[9],
      label: s[10],
      shortcut: s[11],
      itemCount: s[12],
      separator: s[13],
      indicator: s[14],
      radioLabel: s[15],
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
    [2563],
    [1924, 2818, 2322, 1182, 1183],
    [
      1980,
      2016,
      2327,
      2322,
      1442,
      2197,
      1446,
      1504,
      2539,
      927,
      2336,
      2679,
      2576,
      2522,
      2526,
    ],
    [..._classPrefix1, 1349, 1035, 1223, 1225, 471, 473, 328, 361, 1215],
    [..._classPrefix1, 1223, 1225, 471, 473, 328, 361, 1215],
    [..._classPrefix0, 1315, 1223, 1225, 471, 473, 328, 361, 1215],
    [2188, 1443, 2754, 2694],
    [2479, 2493, 2718, 2684, 2639],
    [1442, 2579, 1446, 2475, 2350],
    [2215],
    [2478, 2456, 2350, 1498, 2670, 1491, 2681],
    [2205, 1724, 2188, 2545, 945, 2335, 2577, 1913, 1496, 2697, 1497, 2681],
    [2205, 1908, 2195, 1931, 1504, 2475, 2639],
    [176, 2230, 1732, 952, 930],
    [2418, 2205, 1442, 2579, 1926, 1931, 2598, 2679, 477],
    [2188, 1443, 2754],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    2797,
    1004,
    2563,
    1926,
    2694,
    2322,
    2185,
    1509,
    2538,
    2478,
    2508,
    1498,
    2669,
    1495,
    2679,
    1839,
    1276,
  ];
  static const List<int> _classPrefix1 = [..._classPrefix0, 1198];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15],
  ];
}
