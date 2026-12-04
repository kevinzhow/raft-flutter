// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.107.0 dist/index.mjs (sha256 d580639e91f26bdd),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelNotice`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// `status` axis of `panelNotice` (default `warning`).
enum RaftPanelNoticeRecipeStatus {
  default_('default'),
  warning('warning'),
  destructive('destructive'),
  info('info'),
  success('success');

  const RaftPanelNoticeRecipeStatus(this.css);

  /// Variant value as written in the raft-ui source.
  final String css;
}

/// Resolved slots of [RaftPanelNoticeRecipe].
class RaftPanelNoticeRecipeStyle {
  const RaftPanelNoticeRecipeStyle({
    required this.root,
    required this.content,
    required this.actions,
  });

  /// Slot `root`.
  final RaftSlotStyle root;

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  Map<String, RaftSlotStyle> get slots => {
    'root': root,
    'content': content,
    'actions': actions,
  };
}

/// raft-ui recipe `panelNotice` (`dist/components/panel/panel-notice.mjs`, index.mjs:21781).
///
/// Used by: PanelNotice, PanelNoticeActions, PanelNoticeContent.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftPanelNoticeRecipe {
  static const String recipeName = 'panelNotice';
  static const List<String> slotNames = ['root', 'content', 'actions'];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['default', 'warning', 'destructive', 'info', 'success'],
      'warning',
      false,
    ),
  ];

  static const _recipe = RaftGeneratedRecipe(
    raftRecipeEngine,
    recipeName,
    slotNames,
    axes,
    _lists,
    _combos,
  );

  static RaftPanelNoticeRecipeStyle resolve({
    RaftPanelNoticeRecipeStatus? status,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = _recipe.resolveSlots([status?.css], states, tokens);
    return RaftPanelNoticeRecipeStyle(root: s[0], content: s[1], actions: s[2]);
  }

  /// Resolve by raw tailwind-variants props (`{'size': 'md'}`); for tooling and tests.
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]).
  static const List<List<int>> _lists = [
    [..._classPrefix0, 907],
    [2188, 1443],
    [1442, 2579, 1926, 179, 1510],
    [..._classPrefix0, 947],
    [..._classPrefix0, 905],
    [..._classPrefix0, 919],
    [..._classPrefix0, 939],
  ];
  static const List<int> _classPrefix0 = [
    1442,
    2579,
    1928,
    2167,
    1509,
    954,
    966,
    2469,
    2494,
    1498,
    2669,
    1499,
    2679,
    340,
    125,
    130,
    126,
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2],
    [3, 1, 2],
    [4, 1, 2],
    [5, 1, 2],
    [6, 1, 2],
  ];
}
