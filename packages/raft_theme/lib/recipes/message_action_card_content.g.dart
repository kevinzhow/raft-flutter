// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageActionCardContent`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageActionCardContentRecipeStyle extends RaftRecipeSlots {
  RaftMessageActionCardContentRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle panel,
    required RaftSlotStyle properties,
    required RaftSlotStyle property,
    required RaftSlotStyle propertyLabel,
    required RaftSlotStyle propertyValue,
    required RaftSlotStyle scopeList,
    required RaftSlotStyle scopeListViewport,
    required RaftSlotStyle scopeListViewportContent,
    required RaftSlotStyle scopeListLabel,
    required RaftSlotStyle scope,
    required RaftSlotStyle scopeName,
    required RaftSlotStyle scopeDescription,
    required RaftSlotStyle hintLabel,
    required RaftSlotStyle hint,
    required RaftSlotStyle notice,
    required RaftSlotStyle completion,
    required RaftSlotStyle actions,
    required RaftSlotStyle actionsNote,
  }) : super([
         root,
         panel,
         properties,
         property,
         propertyLabel,
         propertyValue,
         scopeList,
         scopeListViewport,
         scopeListViewportContent,
         scopeListLabel,
         scope,
         scopeName,
         scopeDescription,
         hintLabel,
         hint,
         notice,
         completion,
         actions,
         actionsNote,
       ], RaftMessageActionCardContentRecipe.slotNames);
  const RaftMessageActionCardContentRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get panel => slotAt(1);
  RaftSlotStyle get properties => slotAt(2);
  RaftSlotStyle get property => slotAt(3);
  RaftSlotStyle get propertyLabel => slotAt(4);
  RaftSlotStyle get propertyValue => slotAt(5);
  RaftSlotStyle get scopeList => slotAt(6);
  RaftSlotStyle get scopeListViewport => slotAt(7);
  RaftSlotStyle get scopeListViewportContent => slotAt(8);
  RaftSlotStyle get scopeListLabel => slotAt(9);
  RaftSlotStyle get scope => slotAt(10);
  RaftSlotStyle get scopeName => slotAt(11);
  RaftSlotStyle get scopeDescription => slotAt(12);
  RaftSlotStyle get hintLabel => slotAt(13);
  RaftSlotStyle get hint => slotAt(14);
  RaftSlotStyle get notice => slotAt(15);
  RaftSlotStyle get completion => slotAt(16);
  RaftSlotStyle get actions => slotAt(17);
  RaftSlotStyle get actionsNote => slotAt(18);
}

abstract final class RaftMessageActionCardContentRecipe {
  static const String recipeName = 'messageActionCardContent';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageActionCardContentRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageActionCardContentRecipeStyle._(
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
    'uQMXEwRyb290BXBhbmVsCnByb3BlcnRpZXMIoAoBeQ2oCARMYWJlbLANB1ZhbHVlCXNjgA0E'
    'TGlzdBGwCQhWaWV3cG9ydBjOABEHQ29udGVudA6wGJBRAAWQDphJBE5hbWUQkAkORGVzY3Jp'
    'cHRpb24JaGlumCoABIgJDQZub3RpY2UKY29tcGxliCACB2FjiAYBcwugB39Ob3RlRdUCBwMB'
    'BgKfAgQBAZgBWhAcDAIBFw/NAXoFKwkYBDEBAQoBEAMECYYB1wEQAQIpCigdeQkWBQEBawol'
    'OBcYDQIuTy0KAQIDDQEzQhIEGBkeNggjMkMWFy4VEwcoIRQiJR8gARIHKi1EPRo/BwkoLUQs'
    'ODw+CAkCLzsBKQMCOzUDgBYYCC0NMzoPDDc5BREbQRw+BDA9QkAGDhA0PYAFGxgnHgIBKzoL'
    'Nzk9QAAFCCQmHT1AAwEEATEELQqAERgAAAEAAgADAAQABQAGAAcACAAJAAoACwAMgAcIDQAO'
    'AA8AEAAR',
  );
}
