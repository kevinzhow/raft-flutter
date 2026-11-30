// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageList`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageListRecipeTone {
  faint('faint'),
  muted('muted');

  const RaftMessageListRecipeTone(this.css);
  final String css;
}

class RaftMessageListRecipeStyle extends RaftRecipeSlots {
  RaftMessageListRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle viewport,
    required RaftSlotStyle content,
    required RaftSlotStyle dateDividerRoot,
    required RaftSlotStyle dateDividerRule,
    required RaftSlotStyle dateDividerChip,
    required RaftSlotStyle endFade,
    required RaftSlotStyle notice,
    required RaftSlotStyle historyLimited,
  }) : super([
         root,
         viewport,
         content,
         dateDividerRoot,
         dateDividerRule,
         dateDividerChip,
         endFade,
         notice,
         historyLimited,
       ], RaftMessageListRecipe.slotNames);
  const RaftMessageListRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get viewport => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get dateDividerRoot => slotAt(3);
  RaftSlotStyle get dateDividerRule => slotAt(4);
  RaftSlotStyle get dateDividerChip => slotAt(5);
  RaftSlotStyle get endFade => slotAt(6);
  RaftSlotStyle get notice => slotAt(7);
  RaftSlotStyle get historyLimited => slotAt(8);
}

abstract final class RaftMessageListRecipe {
  static const String recipeName = 'messageList';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('tone', ['faint', 'muted'], 'faint', false),
  ];
  static RaftMessageListRecipeStyle resolve({
    RaftMessageListRecipeTone? tone,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageListRecipeStyle._(
    _r.eval([tone?.css], states, tokens),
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
    '9wEjCQRyb290CHZpZXdwb3J0B2NvbnRlbnQPZGF0ZURpdmlkZXJSgCDKAA8CdWxlyQAPf0No'
    'aXAHZW5kRmFkZQZub3RpY2UOaGlzdG9yeUxpbWl0ZWQt3APXAeQBIgcFswMBAzIFBQLIAQwD'
    'pgEEAwQG6gEOBAGOARsFNysDCAUcHBY3NAoDDRZXBBIKAyEOFQQkFRcZBQYWKhcIBwYjFAwg'
    'HRoEBxgEAwYQFAkoKyYJHAETGQUsDwIKKQYlHhsJKCYMEBQNCyIfCSgnERIAmBMTJwAAAAEA'
    'AgADAAQABQAGAQcJAAg=',
  );
}
