// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageCardRecipeStyle extends RaftRecipeSlots {
  RaftMessageCardRecipeStyle({
    required RaftSlotStyle source,
    required RaftSlotStyle sourceIcon,
    required RaftSlotStyle sourceName,
    required RaftSlotStyle sourceHost,
    required RaftSlotStyle sourceHostText,
    required RaftSlotStyle sourceFooter,
    required RaftSlotStyle body,
    required RaftSlotStyle eyebrow,
    required RaftSlotStyle title,
    required RaftSlotStyle heading,
    required RaftSlotStyle meta,
    required RaftSlotStyle actions,
    required RaftSlotStyle actionRow,
    required RaftSlotStyle actionGroup,
    required RaftSlotStyle inset,
    required RaftSlotStyle popover,
  }) : super([
         source,
         sourceIcon,
         sourceName,
         sourceHost,
         sourceHostText,
         sourceFooter,
         body,
         eyebrow,
         title,
         heading,
         meta,
         actions,
         actionRow,
         actionGroup,
         inset,
         popover,
       ], RaftMessageCardRecipe.slotNames);
  const RaftMessageCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get source => slotAt(0);
  RaftSlotStyle get sourceIcon => slotAt(1);
  RaftSlotStyle get sourceName => slotAt(2);
  RaftSlotStyle get sourceHost => slotAt(3);
  RaftSlotStyle get sourceHostText => slotAt(4);
  RaftSlotStyle get sourceFooter => slotAt(5);
  RaftSlotStyle get body => slotAt(6);
  RaftSlotStyle get eyebrow => slotAt(7);
  RaftSlotStyle get title => slotAt(8);
  RaftSlotStyle get heading => slotAt(9);
  RaftSlotStyle get meta => slotAt(10);
  RaftSlotStyle get actions => slotAt(11);
  RaftSlotStyle get actionRow => slotAt(12);
  RaftSlotStyle get actionGroup => slotAt(13);
  RaftSlotStyle get inset => slotAt(14);
  RaftSlotStyle get popover => slotAt(15);
}

abstract final class RaftMessageCardRecipe {
  static const String recipeName = 'messageCard';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageCardRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageCardRecipeStyle._(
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
    '4QIIEAZzb3VyY2UKmAYDSWNvbqAKAk5hbagVBEhvc3QOuAoEVGV4dAyYDi5Gb290ZXIEYm9k'
    'eQdleWVicm93BXRpdGxlB2hlYWRpbmcEbWV0YQdhY3Rpb25zCZgHA1JvdwuYCRtHcm91cAVp'
    'bnNldAdwb3BvdmVyNKMBAZMBAWcBiABXmQMSC1QLB7gDBAQpBQIBCAENB+kCEAEFAR8GLRyI'
    'ARp6DH8OUhJGAQoFDQY7IxALECQdFw0OKCkVLS8JGysqHR4BAAMCBCQyFi4GECQcDAsKAiQy'
    'CSEyD5giGQUQJBEXJgUhMhQwLwwhIBUxEy4IBAkGBwUEiAoTChAkEh0ZGiEVLC8HEBIdHxgo'
    'JwWQBwMIECQjiAclJQEmAjMiAAAAAQACAAMABAAFAAYABwAIAAkACgALAAwADQAOAA8=',
  );
}
