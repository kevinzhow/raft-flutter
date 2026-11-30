// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composer`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftComposerRecipeStyle extends RaftRecipeSlots {
  RaftComposerRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle inputFrame,
    required RaftSlotStyle input,
    required RaftSlotStyle toolbar,
    required RaftSlotStyle actions,
    required RaftSlotStyle meta,
    required RaftSlotStyle iconButton,
    required RaftSlotStyle submit,
  }) : super([
         root,
         inputFrame,
         input,
         toolbar,
         actions,
         meta,
         iconButton,
         submit,
       ], RaftComposerRecipe.slotNames);
  const RaftComposerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get inputFrame => slotAt(1);
  RaftSlotStyle get input => slotAt(2);
  RaftSlotStyle get toolbar => slotAt(3);
  RaftSlotStyle get actions => slotAt(4);
  RaftSlotStyle get meta => slotAt(5);
  RaftSlotStyle get iconButton => slotAt(6);
  RaftSlotStyle get submit => slotAt(7);
}

abstract final class RaftComposerRecipe {
  static const String recipeName = 'composer';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('icon', ['true', 'false'], null, true),
  ];
  static RaftComposerRecipeStyle resolve({
    bool? icon,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftComposerRecipeStyle._(
    _r.eval([icon?.toString()], states, tokens),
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
    'xgERCARyb290CmlucHV0RnJhbWUFkAp/B3Rvb2xiYXIHYWN0aW9ucwRtZXRhCmljb25CdXR0'
    'b24Gc3VibWl0Lc0DcscBAocBFggLjQMCJQwEMwEKCawCWQQsbAUdFgMZDCdcEBYaSA8FHxsB'
    'Ixk/DQV6CA8LLAwPHiYGIyEfBwQqJxEDLBsBDRQsJAUdChoiDikNKiAGCxIYExwQFwMLEhAM'
    'KCUrGRgWFQkIAwIAASUFJYgMCQAAAAEAAgADAASAAQQFAQYHBg==',
  );
}
