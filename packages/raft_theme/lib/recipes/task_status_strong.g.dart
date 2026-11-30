// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskStatusStrong`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftTaskStatusStrongRecipeStatus {
  backlog('backlog'),
  todo('todo'),
  inProgress('in-progress'),
  inReview('in-review'),
  done('done'),
  closed('closed');

  const RaftTaskStatusStrongRecipeStatus(this.css);
  final String css;
}

class RaftTaskStatusStrongRecipeStyle extends RaftRecipeSlots {
  RaftTaskStatusStrongRecipeStyle({required RaftSlotStyle base})
    : super([base], RaftTaskStatusStrongRecipe.slotNames);
  const RaftTaskStatusStrongRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get base => slotAt(0);
}

abstract final class RaftTaskStatusStrongRecipe {
  static const String recipeName = 'taskStatusStrong';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'],
      null,
      true,
    ),
  ];
  static RaftTaskStatusStrongRecipeStyle resolve({
    RaftTaskStatusStrongRecipeStatus? status,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskStatusStrongRecipeStyle._(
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
    'JAoBBGJhc2UGphQbAYAACwcAAQABBQEDAQQBAoAOBgABAgMEBQY=',
  );
}
