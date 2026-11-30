// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageReaction`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageReactionRecipeStyle extends RaftRecipeSlots {
  RaftMessageReactionRecipeStyle({
    required RaftSlotStyle chip,
    required RaftSlotStyle errorIndicator,
    required RaftSlotStyle glyph,
    required RaftSlotStyle count,
    required RaftSlotStyle addButton,
    required RaftSlotStyle quickRow,
    required RaftSlotStyle quickButton,
    required RaftSlotStyle pickerContent,
    required RaftSlotStyle pickerStatic,
    required RaftSlotStyle tooltip,
    required RaftSlotStyle tooltipNames,
    required RaftSlotStyle tooltipName,
    required RaftSlotStyle tooltipNameText,
    required RaftSlotStyle tooltipSeparator,
    required RaftSlotStyle tooltipMeta,
  }) : super([
         chip,
         errorIndicator,
         glyph,
         count,
         addButton,
         quickRow,
         quickButton,
         pickerContent,
         pickerStatic,
         tooltip,
         tooltipNames,
         tooltipName,
         tooltipNameText,
         tooltipSeparator,
         tooltipMeta,
       ], RaftMessageReactionRecipe.slotNames);
  const RaftMessageReactionRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get chip => slotAt(0);
  RaftSlotStyle get errorIndicator => slotAt(1);
  RaftSlotStyle get glyph => slotAt(2);
  RaftSlotStyle get count => slotAt(3);
  RaftSlotStyle get addButton => slotAt(4);
  RaftSlotStyle get quickRow => slotAt(5);
  RaftSlotStyle get quickButton => slotAt(6);
  RaftSlotStyle get pickerContent => slotAt(7);
  RaftSlotStyle get pickerStatic => slotAt(8);
  RaftSlotStyle get tooltip => slotAt(9);
  RaftSlotStyle get tooltipNames => slotAt(10);
  RaftSlotStyle get tooltipName => slotAt(11);
  RaftSlotStyle get tooltipNameText => slotAt(12);
  RaftSlotStyle get tooltipSeparator => slotAt(13);
  RaftSlotStyle get tooltipMeta => slotAt(14);
}

abstract final class RaftMessageReactionRecipe {
  static const String recipeName = 'messageReaction';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageReactionRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageReactionRecipeStyle._(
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
    'oAM0DwRjaGlwDmVycm9ySW5kaWNhdG9yBWdseXBoBWNvdW50CWFkZEJ1dHRvbghxdWlja1Jv'
    'dwuQCJgUAQ1wgAoJZXJDb250ZW50DJgNDlN0YXRpYwd0b29sdGlwDKAHBU5hbWVzC8gADAAP'
    'yAALBFRleHQQoA8EU2VwYXKIh6gsf01ldGFJVNwBASsHMUYE2QEExAEUErACMnEHAR8KBAEJ'
    'ARWtAWYXCzQBEAEFBAoJQAQEECI/BSJ9BgUIAYsBAggEHwQMASIDGBARHwoBBQMKFCcGMA8V'
    'HiwoIC9IRhkXODQ/QQocCQ4aLhIFAT0GHiAhJAQDBh0tFT5EExAeLCAhMUYGGTgyBwpCHAku'
    'EgsPOyAiFgswAikBABIPICEMRjw4MEUkQisqGw0ILhIJHiAsEBYxgB0ADJAJPzkxCzY3Oi4G'
    'HSczNUAUBQ8mESAYBB4sHyMCJUcCO0MCI0MAAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAAN'
    'AA4=',
  );
}
