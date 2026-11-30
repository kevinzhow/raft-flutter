// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `threadPanel`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftThreadPanelRecipeStyle extends RaftRecipeSlots {
  RaftThreadPanelRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle content,
    required RaftSlotStyle title,
    required RaftSlotStyle titleMeta,
    required RaftSlotStyle actions,
    required RaftSlotStyle search,
    required RaftSlotStyle searchTrailing,
    required RaftSlotStyle searchCount,
    required RaftSlotStyle originalMessage,
    required RaftSlotStyle replySummary,
    required RaftSlotStyle replyCount,
    required RaftSlotStyle footer,
  }) : super([
         root,
         header,
         content,
         title,
         titleMeta,
         actions,
         search,
         searchTrailing,
         searchCount,
         originalMessage,
         replySummary,
         replyCount,
         footer,
       ], RaftThreadPanelRecipe.slotNames);
  const RaftThreadPanelRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get title => slotAt(3);
  RaftSlotStyle get titleMeta => slotAt(4);
  RaftSlotStyle get actions => slotAt(5);
  RaftSlotStyle get search => slotAt(6);
  RaftSlotStyle get searchTrailing => slotAt(7);
  RaftSlotStyle get searchCount => slotAt(8);
  RaftSlotStyle get originalMessage => slotAt(9);
  RaftSlotStyle get replySummary => slotAt(10);
  RaftSlotStyle get replyCount => slotAt(11);
  RaftSlotStyle get footer => slotAt(12);
}

abstract final class RaftThreadPanelRecipe {
  static const String recipeName = 'threadPanel';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftThreadPanelRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftThreadPanelRecipeStyle._(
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
    'uAIbDQRyb290BmhlYWRlcgdjb250ZW50BXRpdGxlCZAFE01ldGEHYWN0aW9ucwZzZWFyY2gO'
    'mAYIVHJhaWxpbmcLmA4iQ291bnQPb3JpZ2luYWxNZXNzYWdlDHJlcGx5U3VtbWFyeQqQDJAn'
    'AQZmgHVYZXIzTyOXAQId9wHvAhcJCwG+AwEDLQUBAQcCA6sB3wECKx5lPBIQHnEPWA8BAhUQ'
    'QicSIAIIAgkHQTAJDQkWCygbDSYGESwMCxUnFxQZIwIDCAoGBwsbHAyAFhUIGBwMMA4RLiwC'
    'EC0GCycXEhoFDSYygAgJEyUEAQgJBiQFHYgMOAYnMQ8pLy0HJicICQcgAAIiJAgeCB8rDwkv'
    'LQMhKi0AAAABAAIAAwAEAAUABgAHAAgACQAKAAsADA==',
  );
}
