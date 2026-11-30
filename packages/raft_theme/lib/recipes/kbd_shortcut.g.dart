// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `kbdShortcut`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftKbdShortcutRecipeSize {
  sm('sm'),
  md('md');

  const RaftKbdShortcutRecipeSize(this.css);
  final String css;
}

class RaftKbdShortcutRecipeStyle extends RaftRecipeSlots {
  RaftKbdShortcutRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle cap,
    required RaftSlotStyle text,
    required RaftSlotStyle icon,
    required RaftSlotStyle label,
  }) : super([root, cap, text, icon, label], RaftKbdShortcutRecipe.slotNames);
  const RaftKbdShortcutRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get cap => slotAt(1);
  RaftSlotStyle get text => slotAt(2);
  RaftSlotStyle get icon => slotAt(3);
  RaftSlotStyle get label => slotAt(4);
}

abstract final class RaftKbdShortcutRecipe {
  static const String recipeName = 'kbdShortcut';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md'], 'sm', false),
  ];
  static RaftKbdShortcutRecipeStyle resolve({
    RaftKbdShortcutRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftKbdShortcutRecipeStyle._(
    _r.eval([size?.css], states, tokens),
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
    'R0YFBHJvb3QDY2FwBHRleHQEaWNvbgVsYWJlbAmyBfcBW/IEwQERHN8EKAYDBAcFAgIDAwEG'
    'AAIBBwEIAQIAAAEBBQACAAMABA==',
  );
}
