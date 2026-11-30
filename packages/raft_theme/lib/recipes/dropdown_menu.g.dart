// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dropdownMenu`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftDropdownMenuRecipeStyle extends RaftRecipeSlots {
  RaftDropdownMenuRecipeStyle({
    required RaftSlotStyle trigger,
    required RaftSlotStyle positioner,
    required RaftSlotStyle content,
    required RaftSlotStyle item,
    required RaftSlotStyle radioItem,
    required RaftSlotStyle submenuTrigger,
    required RaftSlotStyle itemLabel,
    required RaftSlotStyle footer,
    required RaftSlotStyle label,
    required RaftSlotStyle shortcut,
    required RaftSlotStyle itemCount,
    required RaftSlotStyle separator,
    required RaftSlotStyle indicator,
    required RaftSlotStyle radioLabel,
  }) : super([
         trigger,
         positioner,
         content,
         item,
         radioItem,
         submenuTrigger,
         itemLabel,
         footer,
         label,
         shortcut,
         itemCount,
         separator,
         indicator,
         radioLabel,
       ], RaftDropdownMenuRecipe.slotNames);
  const RaftDropdownMenuRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0);
  RaftSlotStyle get positioner => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get item => slotAt(3);
  RaftSlotStyle get radioItem => slotAt(4);
  RaftSlotStyle get submenuTrigger => slotAt(5);
  RaftSlotStyle get itemLabel => slotAt(6);
  RaftSlotStyle get footer => slotAt(7);
  RaftSlotStyle get label => slotAt(8);
  RaftSlotStyle get shortcut => slotAt(9);
  RaftSlotStyle get itemCount => slotAt(10);
  RaftSlotStyle get separator => slotAt(11);
  RaftSlotStyle get indicator => slotAt(12);
  RaftSlotStyle get radioLabel => slotAt(13);
}

abstract final class RaftDropdownMenuRecipe {
  static const String recipeName = 'dropdownMenu';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftDropdownMenuRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDropdownMenuRecipeStyle._(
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
    'nQMnDgd0cmlnZ2VyCnBvc2l0aW9uZXIHY29udGVudARpdGVtCXJhZGlvSYAJCA5zdWJtZW51'
    'VJgwAAmIHQ1MYWJlbAZmb290ZXIFbIgMCAhzaG9ydGN1dJAfDUNvdW50CXNlcGFyYXRvgDMD'
    'bmRpY4gJAAqQVpA+f0+xAZYBIXACBLUDAw8HNR2KAREIAjImIlsBAy0EAQEBBgXOAQdnQAUK'
    'AgUqygEDBwIHGlkFCAENSCMSAwEODQ8EDAEGDw0BAhInHwEKAgMKAxUmBiwVDgE9AyJOLA4l'
    'LSwTKRUbOwYvRT44OR0TTQo9I0gsSyYcOjQ3GkMXRR8QCgwSCw4PAwQBAg0b0QAd2AAbABGg'
    'GzgEJxRMSAU1NkpHQgc0MjAaRBZGDCodJzwILj8hGEkZRgcqICgkGzNCBQArHgkHCTEqE0Aj'
    'JEFFBQOANxsAAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAAN',
  );
}
