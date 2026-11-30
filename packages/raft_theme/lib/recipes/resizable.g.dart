// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `resizable`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftResizableRecipeStyle extends RaftRecipeSlots {
  RaftResizableRecipeStyle({
    required RaftSlotStyle group,
    required RaftSlotStyle panel,
    required RaftSlotStyle handle,
  }) : super([group, panel, handle], RaftResizableRecipe.slotNames);
  const RaftResizableRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get group => slotAt(0);
  RaftSlotStyle get panel => slotAt(1);
  RaftSlotStyle get handle => slotAt(2);
}

abstract final class RaftResizableRecipe {
  static const String recipeName = 'resizable';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftResizableRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftResizableRecipeStyle._(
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
    'kAEmAwVncm91cAVwYW5lbAZoYW5kbGU0rgH5BAMICgkMCAMFAQQ/PTABiAAIAwECAQEXwgIL'
    'iAtXAwzeAlIF5QESygEMAQEMWQQuECdxMiYDBRowJSYYAiUmMC0zDTEuLAAaMi8jJCcrBgIJ'
    'BCEbHhwOFhUXEygqKQwIAQULCgcDIhkgHx0PERASFAAAAAEAAg==',
  );
}
