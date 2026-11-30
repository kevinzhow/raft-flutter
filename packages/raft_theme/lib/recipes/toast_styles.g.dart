// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `toastStyles`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftToastRecipePlacement {
  bottomCenter('bottom-center'),
  bottomRight('bottom-right'),
  topCenter('top-center'),
  topRight('top-right'),
  none('none');

  const RaftToastRecipePlacement(this.css);
  final String css;
}

enum RaftToastRecipeStrategy {
  fixed('fixed'),
  absolute('absolute');

  const RaftToastRecipeStrategy(this.css);
  final String css;
}

enum RaftToastRecipeLayout {
  stacked('stacked'),
  inline('inline');

  const RaftToastRecipeLayout(this.css);
  final String css;
}

class RaftToastRecipeStyle extends RaftRecipeSlots {
  RaftToastRecipeStyle({
    required RaftSlotStyle viewport,
    required RaftSlotStyle positioner,
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle icon,
    required RaftSlotStyle body,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
    required RaftSlotStyle actions,
    required RaftSlotStyle progress,
    required RaftSlotStyle close,
    required RaftSlotStyle arrow,
  }) : super([
         viewport,
         positioner,
         root,
         content,
         icon,
         body,
         title,
         description,
         actions,
         progress,
         close,
         arrow,
       ], RaftToastRecipe.slotNames);
  const RaftToastRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get viewport => slotAt(0);
  RaftSlotStyle get positioner => slotAt(1);
  RaftSlotStyle get root => slotAt(2);
  RaftSlotStyle get content => slotAt(3);
  RaftSlotStyle get icon => slotAt(4);
  RaftSlotStyle get body => slotAt(5);
  RaftSlotStyle get title => slotAt(6);
  RaftSlotStyle get description => slotAt(7);
  RaftSlotStyle get actions => slotAt(8);
  RaftSlotStyle get progress => slotAt(9);
  RaftSlotStyle get close => slotAt(10);
  RaftSlotStyle get arrow => slotAt(11);
}

abstract final class RaftToastRecipe {
  static const String recipeName = 'toastStyles';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'placement',
      ['bottom-center', 'bottom-right', 'top-center', 'top-right', 'none'],
      'bottom-center',
      false,
    ),
    RaftRecipeAxis('strategy', ['fixed', 'absolute'], 'fixed', false),
    RaftRecipeAxis('layout', ['stacked', 'inline'], 'stacked', false),
  ];
  static RaftToastRecipeStyle resolve({
    RaftToastRecipePlacement? placement,
    RaftToastRecipeStrategy? strategy,
    RaftToastRecipeLayout? layout,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftToastRecipeStyle._(
    _r.eval([placement?.css, strategy?.css, layout?.css], states, tokens),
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
    'zQUjDAh2aWV3cG9ydApwb3NpdGlvbmVyBHJvb3QHY29udGVudARpgAgSBGJvZHkFdGl0bGUL'
    'ZGVzY3JpcIgqAgdhY4gGG3MIcHJvZ3Jlc3MFY2xvc2UFYXJyb3enAUh3QQGIAABugAMEJwE8'
    'BHOQDYAAGzUBJAETBgYGFgwvEggDCRAjDxMHGQIFFFcBAQKIAgMCAgFhgCYkBgQCARYBHkID'
    'AQkTAwYBAQcYARgBARcGAQ0MBgIFVwglERgMhKhTFQEcAwgBAwIFARsKRgOIARMBAhIlKQWA'
    'TAAEiE4vB1UBOw4OBxEFFwsBAiQ0EgEpCQUKBQUDExIFAwYOFgmLAXGmAaIBhAEvdQFRA3Gl'
    'gAl/PmCKAZIBgwGFAYYBExIQFBidAU9QRkdAfJEBKpgBkwFTVBtvLX1hgQGlAScjJiglJBGb'
    'AUJDSQg+PTw/DA1kZWxqa2loZ2YaGaMBeB2OAVxdcocBCQoEBQYHAgOeAU5QfFpbjAGNAViX'
    'ARUWF0VECwhSY6EBlQFycw4PAXkFdp8lAZcBV5gBA3aXAZkBBFJydFkNiwEbYoIBIl9eentw'
    'LpABKSRtcnOYnwmcAU1MS44Bbn+WgEEGpAEsK4kBlIhZD1aYAUqgAX4fHR4hIBxTVQ+AQgxS'
    'OzIxODc5OjY1MzQh3gDiDI4BfaMBd4gBgAFIQQDKASUBGwi4DQKPAVHKAA0AG7gpAZoBgVDL'
    'AA7IADkBmgHKADqIDgEbB7AOATBRyAALIhsDAA0ODxAREhMUFQABBAIMAAMABAAFAAYABwAI'
    'AAkACgAL',
  );
}
