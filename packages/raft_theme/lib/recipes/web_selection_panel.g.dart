// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `webSelectionPanel`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftWebSelectionPanelRecipeWidth {
  content('content'),
  trigger('trigger');

  const RaftWebSelectionPanelRecipeWidth(this.css);
  final String css;
}

class RaftWebSelectionPanelRecipeStyle extends RaftRecipeSlots {
  RaftWebSelectionPanelRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle list,
    required RaftSlotStyle content,
    required RaftSlotStyle empty,
    required RaftSlotStyle title,
    required RaftSlotStyle clear,
    required RaftSlotStyle search,
    required RaftSlotStyle input,
    required RaftSlotStyle searchIcon,
  }) : super([
         root,
         header,
         list,
         content,
         empty,
         title,
         clear,
         search,
         input,
         searchIcon,
       ], RaftWebSelectionPanelRecipe.slotNames);
  const RaftWebSelectionPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get list => slotAt(2);
  RaftSlotStyle get content => slotAt(3);
  RaftSlotStyle get empty => slotAt(4);
  RaftSlotStyle get title => slotAt(5);
  RaftSlotStyle get clear => slotAt(6);
  RaftSlotStyle get search => slotAt(7);
  RaftSlotStyle get input => slotAt(8);
  RaftSlotStyle get searchIcon => slotAt(9);
}

abstract final class RaftWebSelectionPanelRecipe {
  static const String recipeName = 'webSelectionPanel';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('width', ['content', 'trigger'], 'content', false),
  ];
  static RaftWebSelectionPanelRecipeStyle resolve({
    RaftWebSelectionPanelRecipeWidth? width,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftWebSelectionPanelRecipeStyle._(
    _r.eval([width?.css], states, tokens),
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
    '6wEtCgRyb290BmhlYWRlcgRsaXN0B2NvbnRlbnQFZW1wdHkFdGl0bGUFY2xlYXIGc4AECGNo'
    'BWlucHV0CpgMAEmALX80kwcSCQuBAw8KJQEDIwoEDbUBH3hCBAYlBCVaOBIMQTYFCQ0lRxQB'
    'AgwcBAgFIgMaPgEKAgNRAQsNFBodHCkALyomJwcWCQgHKxESDSQhHwIVGAEeBCIlLTADLgsw'
    'DCgEMhscCgUGDDEQLgsHDhcrEQ0CAyMwEwgPGQgBLS8cIAMCKywOygBJFTMBAAoAAQACAAMA'
    'BAAFAAYABwAIAAk=',
  );
}
