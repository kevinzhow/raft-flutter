// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskStatusSoft`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftTaskStatusSoftRecipeStatus {
  backlog('backlog'),
  todo('todo'),
  inProgress('in-progress'),
  inReview('in-review'),
  done('done'),
  closed('closed');

  const RaftTaskStatusSoftRecipeStatus(this.css);
  final String css;
}

class RaftTaskStatusSoftRecipeStyle extends RaftRecipeSlots {
  RaftTaskStatusSoftRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftTaskStatusSoftRecipe.slotNames);
  const RaftTaskStatusSoftRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftTaskStatusSoftRecipe {
  static const String recipeName = 'taskStatusSoft';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'],
      null,
      true,
    ),
  ];
  static RaftTaskStatusSoftRecipeStyle resolve({
    RaftTaskStatusSoftRecipeStatus? status,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskStatusSoftRecipeStyle._(
    _r.eval([status?.css], states, tokens),
    slotNames,
  );
  static Map<String, RaftSlotStyle> resolveProps(
    Map<String, String?> props, {
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => _r.evalProps(props, states: states, tokens: tokens);
  static final _r = RaftCompiledRecipe(
    raftRecipeEngine,
    recipeName,
    axes,
    'KQkBBGJhc2UIoAcBiAAOlgcDBwADBQYHAQQBAgEDgBEAAIABBAIDBAUG',
  );
}
