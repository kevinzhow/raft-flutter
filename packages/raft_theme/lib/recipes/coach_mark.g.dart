// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.102.11 dist/index.mjs (sha256 d8d30993aab6ac72),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `coachMark`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

/// Resolved slots of [RaftCoachMarkRecipe].
class RaftCoachMarkRecipeStyle {
  const RaftCoachMarkRecipeStyle({
    required this.content,
    required this.action,
    required this.actions,
    required this.count,
  });

  /// Slot `content`.
  final RaftSlotStyle content;

  /// Slot `action`.
  final RaftSlotStyle action;

  /// Slot `actions`.
  final RaftSlotStyle actions;

  /// Slot `count`.
  final RaftSlotStyle count;

  Map<String, RaftSlotStyle> get slots => {
    'content': content,
    'action': action,
    'actions': actions,
    'count': count,
  };
}

/// raft-ui recipe `coachMark` (`dist/components/coach-mark/coach-mark.mjs`, index.mjs:27454).
///
/// Used by: CoachMarkAction, CoachMarkActions, CoachMarkContent, CoachMarkCount.
///
/// Class lists are the exact tailwind-variants + tailwind-merge output for
/// every variant combination; [resolve] applies the CSS cascade for [states].
abstract final class RaftCoachMarkRecipe {
  static const String recipeName = 'coachMark';
  static const List<String> slotNames = [
    'content',
    'action',
    'actions',
    'count',
  ];
  static const List<RaftRecipeAxis> axes = [];

  static RaftCoachMarkRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) {
    final s = raftResolveRecipe(
      raftRecipeEngine,
      axes,
      _lists,
      _combos,
      [],
      states,
      tokens,
      recipeName: recipeName,
      slotNames: slotNames,
    );
    return RaftCoachMarkRecipeStyle(
      content: s[0],
      action: s[1],
      actions: s[2],
      count: s[3],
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
    [2484, 2763, 2163, 1992, 2303],
    [1425, 2456, 2326],
    [1425, 1897, 1491, 2456, 2327],
    [2141, 1479, 2666, 1480, 2606, 2650],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3],
  ];
}
