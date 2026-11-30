// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `inboxItem`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftInboxItemRecipeDensity {
  compact('compact');

  const RaftInboxItemRecipeDensity(this.css);
  final String css;
}

enum RaftInboxItemRecipeReveal {
  hover('hover');

  const RaftInboxItemRecipeReveal(this.css);
  final String css;
}

class RaftInboxItemRecipeStyle extends RaftRecipeSlots {
  RaftInboxItemRecipeStyle({
    required RaftSlotStyle item,
    required RaftSlotStyle itemTrigger,
    required RaftSlotStyle itemLeading,
    required RaftSlotStyle itemLeadingBadge,
    required RaftSlotStyle itemSelection,
    required RaftSlotStyle itemContent,
    required RaftSlotStyle itemContext,
    required RaftSlotStyle itemSubtitle,
    required RaftSlotStyle itemHeading,
    required RaftSlotStyle itemTitle,
    required RaftSlotStyle itemTrailing,
    required RaftSlotStyle itemStatusWord,
    required RaftSlotStyle itemStatusPixel,
    required RaftSlotStyle itemListGroup,
    required RaftSlotStyle itemListHeading,
    required RaftSlotStyle itemMarks,
    required RaftSlotStyle itemHoverTarget,
    required RaftSlotStyle itemTimestamp,
    required RaftSlotStyle itemLine,
    required RaftSlotStyle itemBody,
    required RaftSlotStyle itemMessage,
    required RaftSlotStyle itemSender,
    required RaftSlotStyle itemMetadata,
    required RaftSlotStyle itemActions,
  }) : super([
         item,
         itemTrigger,
         itemLeading,
         itemLeadingBadge,
         itemSelection,
         itemContent,
         itemContext,
         itemSubtitle,
         itemHeading,
         itemTitle,
         itemTrailing,
         itemStatusWord,
         itemStatusPixel,
         itemListGroup,
         itemListHeading,
         itemMarks,
         itemHoverTarget,
         itemTimestamp,
         itemLine,
         itemBody,
         itemMessage,
         itemSender,
         itemMetadata,
         itemActions,
       ], RaftInboxItemRecipe.slotNames);
  const RaftInboxItemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get item => slotAt(0);
  RaftSlotStyle get itemTrigger => slotAt(1);
  RaftSlotStyle get itemLeading => slotAt(2);
  RaftSlotStyle get itemLeadingBadge => slotAt(3);
  RaftSlotStyle get itemSelection => slotAt(4);
  RaftSlotStyle get itemContent => slotAt(5);
  RaftSlotStyle get itemContext => slotAt(6);
  RaftSlotStyle get itemSubtitle => slotAt(7);
  RaftSlotStyle get itemHeading => slotAt(8);
  RaftSlotStyle get itemTitle => slotAt(9);
  RaftSlotStyle get itemTrailing => slotAt(10);
  RaftSlotStyle get itemStatusWord => slotAt(11);
  RaftSlotStyle get itemStatusPixel => slotAt(12);
  RaftSlotStyle get itemListGroup => slotAt(13);
  RaftSlotStyle get itemListHeading => slotAt(14);
  RaftSlotStyle get itemMarks => slotAt(15);
  RaftSlotStyle get itemHoverTarget => slotAt(16);
  RaftSlotStyle get itemTimestamp => slotAt(17);
  RaftSlotStyle get itemLine => slotAt(18);
  RaftSlotStyle get itemBody => slotAt(19);
  RaftSlotStyle get itemMessage => slotAt(20);
  RaftSlotStyle get itemSender => slotAt(21);
  RaftSlotStyle get itemMetadata => slotAt(22);
  RaftSlotStyle get itemActions => slotAt(23);
}

abstract final class RaftInboxItemRecipe {
  static const String recipeName = 'inboxItem';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('density', ['compact'], null, true),
    RaftRecipeAxis('reveal', ['hover'], null, true),
  ];
  static RaftInboxItemRecipeStyle resolve({
    RaftInboxItemRecipeDensity? density,
    RaftInboxItemRecipeReveal? reveal,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftInboxItemRecipeStyle._(
    _r.eval([density?.css, reveal?.css], states, tokens),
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
    'hgsGGARpdGVtC4gEBlRyaWdnZXKQCwdMZWFkaW5nEMgACwVCYWRnZQ2IEAhTZWxlY3Rpb26Q'
    'KgZDb250ZW50uAsCeHQMkCUGdWJ0aXRsZZAYAEiYQwAJkGeIFZAiBFRyYWlsgBYADpAvCXRh'
    'dHVzV29yZA+4DgRQaXhlbJB0CExpc3RHcm91cJAdiA3JAFMETWFya3OQGQpIb3ZlclRhcmdl'
    'dJA3CVRpbWVzdGFtcAiYNwFuZZAIA0JvZHmQmQdNZXNzYWdlCpjYA25kZXKQmgdNZXRhZGF0'
    'YZAjAEGQ7Qpz4AFvCwEBARcBB4AFBwEGAg4LDgFZiAoJAQEfBgsIA3ABG4AKKasBAQ4DHAIB'
    'AgcKAgQDAQM1CgEHAgEJAQgBAwwHChwXBgESFgICEbgBz4gSBgQpBQIBBQGALggNAwUGBQQB'
    'AS+AQwIQAQGACYACBzgOHAECCQ0GgHSoABkWAgRHAg0CAQEDAQ0RAQMeAgEDLgEeOB4NG4BF'
    'ARUBiKECHRAJgHIEAi4JBAaQTAACgC2ILxMEEAwNBRACBQ4EFQoIFQIRAwQhH4CZYAIDCgMC'
    'BBICIjEEBwskNlvcAVyJAVjVAX93gAFZWscBRMMBlwG0AbkBjwHEAYYBQskBqQEhIiOWASC9'
    'Aa0BOzM/NDY5PDo9NT43OKMBogEnoAGhAUlKdXaeAZ8BBCaFAd6ALwEIu4A7E98BTM0BygGH'
    'AYoBEyYODN8BhAHLkA0QxgFDRacBqAGqAUFA0gEfHgeQKwDMoCsAC5g7EJkBTdUBDUfIASRd'
    'CkikAUyZgBwJlQFWwQHQAdMBCIARBZkBmwGUAZgPAAeYIQiJAVeUARDEAY6IPQ+sARkdGhtS'
    '2AFT1AFjZBwlmFYxRsgBTMoBmgFOiAFXvwGQAZMBkgEsMSgwLyorKWEILgctCTK8AbMBa2he'
    'ZXICygEQA4OAdxIRBUxOVZwBSweVAcABwgFS0QFQgHMBTG+IsBKLAVbTAQG6AQfKAd0B1wHO'
    'AVHWiKABTG6IsARXCwoABoCbAI6AqwLPAdSQp4i3AI6QDQICU9KQyQpMmAFPhwFWnQEWuoic'
    'GocBpgFVAQISAwQTFhUYFxSyAa8BrgGxAbABCMoAYwElKdoALAMm2QHFgPAYuwGlAdsBbWxq'
    'aWBfZ2aCAYEBuAG3AbUBPYn4/wUB9gmHAXh5fn18ensMzgG7AXMLyAGaBXBxBgURxIgeygGa'
    'AI2DRQB0zwGfiZypmswBmQVUvgGRAWLLAQ4BjAGJaYlXAI2AP5lpqA0ACcwAKQElK9sBOtkB'
    'OEHaAQ+2AQEAGgABAAIAAwAEAQUbAAYABwEIHAEJHQEKHgALAAwADQAOAA8AEAMRGB8iABIB'
    'EyABFCEAFQAWAxcZFyM=',
  );
}
