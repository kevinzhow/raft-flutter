// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `activityInboxShell`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftActivityInboxShellRecipeStyle extends RaftRecipeSlots {
  RaftActivityInboxShellRecipeStyle({
    required RaftSlotStyle panel,
    required RaftSlotStyle frame,
    required RaftSlotStyle viewport,
    required RaftSlotStyle loadingMore,
  }) : super([
         panel,
         frame,
         viewport,
         loadingMore,
       ], RaftActivityInboxShellRecipe.slotNames);
  const RaftActivityInboxShellRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get panel => slotAt(0);
  RaftSlotStyle get frame => slotAt(1);
  RaftSlotStyle get viewport => slotAt(2);
  RaftSlotStyle get loadingMore => slotAt(3);
}

abstract final class RaftActivityInboxShellRecipe {
  static const String recipeName = 'activityInboxShell';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftActivityInboxShellRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftActivityInboxShellRecipeStyle._(
    _r.eval(const [], states, tokens),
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
    'bVQEBXBhbmVsBWZyYW1lCHZpZXdwb3J0C2xvYWRpbmdNb3JlF6MB2QKSA+oDAQMjEQfXAdQC'
    'UJUBBR9iEBYOmwECCAIECwMJCwQFDQIHFQEKAgsEDRIDgA4UCAAMBgIQDw4EERQTFgAAAAEA'
    'AgAD',
  );
}
