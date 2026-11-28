// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelNotice`.
// ignore_for_file: type=lint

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

/// raft-ui recipe `panelNotice` (`dist/components/panel/panel-notice.mjs`, index.mjs:21042).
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

  static RaftPanelNoticeRecipeStyle resolve({
    RaftPanelNoticeRecipeStatus? status,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [status?.css],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftPanelNoticeRecipeStyle(root: s[0], content: s[1], actions: s[2]);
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
    [
      1425,
      2549,
      1899,
      2146,
      1492,
      943,
      955,
      2444,
      2469,
      1481,
      2637,
      1482,
      2648,
      335,
      122,
      127,
      123,
      896,
    ],
    [2163, 1426],
    [1425, 2549, 1897, 172, 1493],
    [
      1425,
      2549,
      1899,
      2146,
      1492,
      943,
      955,
      2444,
      2469,
      1481,
      2637,
      1482,
      2648,
      335,
      122,
      127,
      123,
      936,
    ],
    [
      1425,
      2549,
      1899,
      2146,
      1492,
      943,
      955,
      2444,
      2469,
      1481,
      2637,
      1482,
      2648,
      335,
      122,
      127,
      123,
      894,
    ],
    [
      1425,
      2549,
      1899,
      2146,
      1492,
      943,
      955,
      2444,
      2469,
      1481,
      2637,
      1482,
      2648,
      335,
      122,
      127,
      123,
      908,
    ],
    [
      1425,
      2549,
      1899,
      2146,
      1492,
      943,
      955,
      2444,
      2469,
      1481,
      2637,
      1482,
      2648,
      335,
      122,
      127,
      123,
      928,
    ],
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
