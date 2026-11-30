// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `taskChip`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftTaskChipRecipeStatus {
  backlog('backlog'),
  todo('todo'),
  inProgress('in-progress'),
  inReview('in-review'),
  done('done'),
  closed('closed');

  const RaftTaskChipRecipeStatus(this.css);
  final String css;
}

enum RaftTaskChipRecipeVariant {
  default_('default'),
  inline('inline');

  const RaftTaskChipRecipeVariant(this.css);
  final String css;
}

enum RaftTaskChipRecipeSize {
  default_('default'),
  sm('sm');

  const RaftTaskChipRecipeSize(this.css);
  final String css;
}

class RaftTaskChipRecipeStyle extends RaftRecipeSlots {
  RaftTaskChipRecipeStyle({required RaftSlotStyle root})
    : super([root], RaftTaskChipRecipe.slotNames);
  const RaftTaskChipRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
}

abstract final class RaftTaskChipRecipe {
  static const String recipeName = 'taskChip';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'status',
      ['backlog', 'todo', 'in-progress', 'in-review', 'done', 'closed'],
      null,
      true,
    ),
    RaftRecipeAxis('variant', ['default', 'inline'], 'default', false),
    RaftRecipeAxis('size', ['default', 'sm'], 'default', false),
  ];
  static RaftTaskChipRecipeStyle resolve({
    RaftTaskChipRecipeStatus? status,
    RaftTaskChipRecipeVariant? variant,
    RaftTaskChipRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftTaskChipRecipeStyle._(
    _r.eval([status?.css, variant?.css, size?.css], states, tokens),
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
    '/wYPAQRyb290O8sCAQEOAQIBsoAHBBMBUKkBkAAgB6kDOwMCAwcRAQcBvwEKJ44BBAMJARIH'
    'Alm4AViUAQEIgDEuCyUKDlkYOA0+FSQhKQwrCzg6BAUqNTkUFRcWExobNwACCAkHGBkfJB0z'
    'LzIDNibZACQBJDOAIA4eHC4xICEpJR0MKy0wCyfTACkAJ9gARQISIiOwbdwAJ7BwAyYhKSuA'
    'JbAkADe4IgwcLDAMIAooGzQGAwEl2ABOABGwdNoAJbBygQjRAHIAEeYAcAAP4gBwAA/dAHAA'
    'D+YAcAAQ4gBwABDdAHAAEOYAcAAO4gBwAA7dAHAADuYAcAAN4gBwAA3dAHAADcoAcBwHAAEC'
    'AgMEBQUGBwgICQoLCwwNDg4PEBEREhMUFA==',
  );
}
