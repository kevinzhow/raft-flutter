// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `choiceList`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftChoiceListRecipeStyle extends RaftRecipeSlots {
  RaftChoiceListRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle searchInput,
    required RaftSlotStyle frame,
    required RaftSlotStyle scroller,
    required RaftSlotStyle rows,
    required RaftSlotStyle group,
    required RaftSlotStyle section,
    required RaftSlotStyle heading,
    required RaftSlotStyle item,
    required RaftSlotStyle media,
    required RaftSlotStyle body,
    required RaftSlotStyle label,
    required RaftSlotStyle description,
    required RaftSlotStyle meta,
    required RaftSlotStyle action,
    required RaftSlotStyle note,
    required RaftSlotStyle footer,
  }) : super([
         root,
         searchInput,
         frame,
         scroller,
         rows,
         group,
         section,
         heading,
         item,
         media,
         body,
         label,
         description,
         meta,
         action,
         note,
         footer,
       ], RaftChoiceListRecipe.slotNames);
  const RaftChoiceListRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get searchInput => slotAt(1);
  RaftSlotStyle get frame => slotAt(2);
  RaftSlotStyle get scroller => slotAt(3);
  RaftSlotStyle get rows => slotAt(4);
  RaftSlotStyle get group => slotAt(5);
  RaftSlotStyle get section => slotAt(6);
  RaftSlotStyle get heading => slotAt(7);
  RaftSlotStyle get item => slotAt(8);
  RaftSlotStyle get media => slotAt(9);
  RaftSlotStyle get body => slotAt(10);
  RaftSlotStyle get label => slotAt(11);
  RaftSlotStyle get description => slotAt(12);
  RaftSlotStyle get meta => slotAt(13);
  RaftSlotStyle get action => slotAt(14);
  RaftSlotStyle get note => slotAt(15);
  RaftSlotStyle get footer => slotAt(16);
}

abstract final class RaftChoiceListRecipe {
  static const String recipeName = 'choiceList';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('scroll', ['true', 'false'], null, true),
    RaftRecipeAxis('fill', ['true', 'false'], null, true),
    RaftRecipeAxis('hasAction', ['true', 'false'], null, true),
  ];
  static RaftChoiceListRecipeStyle resolve({
    bool? scroll,
    bool? fill,
    bool? hasAction,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftChoiceListRecipeStyle._(
    _r.eval(
      [scroll?.toString(), fill?.toString(), hasAction?.toString()],
      states,
      tokens,
    ),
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
    '1wMgEQRyb290C3NlYXJjaElucHV0BWZyYW1lCHNjcm9sbGVygB8wd3MFZ3JvdXAHc2VjdGlv'
    'bgdoZWFkaW5nBGl0ZW0FbWVkaWEEYm9keQVsYWJlbAtkZYA7AWlwiCkGBG1ldGEGYZA1BgRu'
    'b3RlBmaAbW5lckP+AZEFGgIOAQYXBQHAAdsBAQMtBgEBBgMBCQkEBgUCsQGNASwCMrYBDwMl'
    'HwJCCQ09AgYMAgECFRUPDQMcARsKWAEJAQIDCgk7QhgDFyITAQAICyINJjYDBAEDICInBBcY'
    'FRYHBwgXGRoVFgWQB0oIBzEwKBA6Dj0RBwsiHhQ1MSEzKSs/EEAlJAoECxs4HQQXIgwSBEER'
    'PBwHAkEQOw8+HAw0QgkLGx03LCMqEEAFMTIQOT0EOAYFJxLOAEAILQYiEwsgDA0KqIMCIAwE'
    'gIUADKhBiEAAL88ANgAuiCQBHwWIBBEMAgARAAABAgISAgMDEwMWFxaABQYABAAFAAYAgMcE'
    'EAgIFQigBZgCqBEPAAkACgALAAwADAMNFA0UFIADBA0ADgAP',
  );
}
