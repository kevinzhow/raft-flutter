// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `markdown`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMarkdownRecipeLevel {
  v1('1'),
  v2('2'),
  v3('3'),
  v4('4'),
  v5('5'),
  v6('6');

  const RaftMarkdownRecipeLevel(this.css);
  final String css;
}

class RaftMarkdownRecipeStyle extends RaftRecipeSlots {
  RaftMarkdownRecipeStyle({
    required RaftSlotStyle heading,
    required RaftSlotStyle paragraph,
    required RaftSlotStyle link,
    required RaftSlotStyle mark,
    required RaftSlotStyle list,
    required RaftSlotStyle listItem,
    required RaftSlotStyle blockquote,
    required RaftSlotStyle rule,
    required RaftSlotStyle tableScroll,
    required RaftSlotStyle table,
    required RaftSlotStyle tableRow,
    required RaftSlotStyle headerCell,
    required RaftSlotStyle cell,
    required RaftSlotStyle checkbox,
    required RaftSlotStyle image,
    required RaftSlotStyle inlineCode,
  }) : super([
         heading,
         paragraph,
         link,
         mark,
         list,
         listItem,
         blockquote,
         rule,
         tableScroll,
         table,
         tableRow,
         headerCell,
         cell,
         checkbox,
         image,
         inlineCode,
       ], RaftMarkdownRecipe.slotNames);
  const RaftMarkdownRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get heading => slotAt(0);
  RaftSlotStyle get paragraph => slotAt(1);
  RaftSlotStyle get link => slotAt(2);
  RaftSlotStyle get mark => slotAt(3);
  RaftSlotStyle get list => slotAt(4);
  RaftSlotStyle get listItem => slotAt(5);
  RaftSlotStyle get blockquote => slotAt(6);
  RaftSlotStyle get rule => slotAt(7);
  RaftSlotStyle get tableScroll => slotAt(8);
  RaftSlotStyle get table => slotAt(9);
  RaftSlotStyle get tableRow => slotAt(10);
  RaftSlotStyle get headerCell => slotAt(11);
  RaftSlotStyle get cell => slotAt(12);
  RaftSlotStyle get checkbox => slotAt(13);
  RaftSlotStyle get image => slotAt(14);
  RaftSlotStyle get inlineCode => slotAt(15);
}

abstract final class RaftMarkdownRecipe {
  static const String recipeName = 'markdown';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('level', ['1', '2', '3', '4', '5', '6'], null, true),
    RaftRecipeAxis('ordered', ['false', 'true'], 'false', false),
  ];
  static RaftMarkdownRecipeStyle resolve({
    RaftMarkdownRecipeLevel? level,
    bool? ordered,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMarkdownRecipeStyle._(
    _r.eval([level?.css, ordered?.toString()], states, tokens),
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
    '6QIcEAdoZWFkaW5nCXBhcmFncmFwaARsaW5rBG1hcmuACQJzdAiIBCBJdGVtCmJsb2NrcXVv'
    'dGUEcnVsZQt0YWJsZVNjcm9sbAWQCwAIkAUDUm93CohUB2VyQ2VsbARjgAQRCGNoZWNrYm94'
    'BWltYWdlCmlugGN/ZUNvZGVDqAVRhgEQGQMBAgEIAgEGEOkCA2MKCNACBAQsHgEOAwwBSgcB'
    'mAEFAgEKAQEsASo0BGQFBxAaBQkOVAEBBQsLBAEKCD0BKQUEFQMaETkCHxgLMz4OPzA6FA8T'
    'KRAHADIELS8NPQMfKxwBHgYkCQsqOycEJgYMCgclQB0WMQUKAwMIBjgBFwssLgYHCigCPBJB'
    'OQagCwUgAQYVHSWIIwIWGUKAQAYbBRE5Ix82gAUCIh81kAUANIAFKSEeNwEAERITFBQUAAEA'
    'AgADAgQQAAUABgAHAAgACQAKAAsADAANAA4ADw==',
  );
}
