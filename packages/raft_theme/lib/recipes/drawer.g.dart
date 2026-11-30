// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `drawer`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftDrawerRecipeSide {
  down('down'),
  up('up'),
  left('left'),
  right('right');

  const RaftDrawerRecipeSide(this.css);
  final String css;
}

enum RaftDrawerRecipeAxis {
  x('x'),
  y('y');

  const RaftDrawerRecipeAxis(this.css);
  final String css;
}

class RaftDrawerRecipeStyle extends RaftRecipeSlots {
  RaftDrawerRecipeStyle({
    required RaftSlotStyle overlay,
    required RaftSlotStyle popup,
    required RaftSlotStyle content,
    required RaftSlotStyle swipeHandle,
    required RaftSlotStyle viewport,
    required RaftSlotStyle close,
    required RaftSlotStyle closeButton,
    required RaftSlotStyle closeIcon,
    required RaftSlotStyle header,
    required RaftSlotStyle body,
    required RaftSlotStyle footer,
    required RaftSlotStyle actions,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
  }) : super([
         overlay,
         popup,
         content,
         swipeHandle,
         viewport,
         close,
         closeButton,
         closeIcon,
         header,
         body,
         footer,
         actions,
         title,
         description,
       ], RaftDrawerRecipe.slotNames);
  const RaftDrawerRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0);
  RaftSlotStyle get popup => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get swipeHandle => slotAt(3);
  RaftSlotStyle get viewport => slotAt(4);
  RaftSlotStyle get close => slotAt(5);
  RaftSlotStyle get closeButton => slotAt(6);
  RaftSlotStyle get closeIcon => slotAt(7);
  RaftSlotStyle get header => slotAt(8);
  RaftSlotStyle get body => slotAt(9);
  RaftSlotStyle get footer => slotAt(10);
  RaftSlotStyle get actions => slotAt(11);
  RaftSlotStyle get title => slotAt(12);
  RaftSlotStyle get description => slotAt(13);
}

abstract final class RaftDrawerRecipe {
  static const String recipeName = 'drawer';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['down', 'up', 'left', 'right'], null, true),
    RaftRecipeAxis('axis', ['x', 'y'], null, true),
    RaftRecipeAxis('snapPoints', ['true', 'false'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
  ];
  static RaftDrawerRecipeStyle resolve({
    RaftDrawerRecipeSide? side,
    RaftDrawerRecipeAxis? axis,
    bool? snapPoints,
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDrawerRecipeStyle._(
    _r.eval(
      [side?.css, axis?.css, snapPoints?.toString(), nested?.toString()],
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
    'rBIyDgdvdmVybGF5BXBvcHVwB2NvbnRlbnQLc3dpcGVIYW5kbGUIdmlld3BvcnQFY2xvc2UL'
    'kAUGQnV0dG9uCZALAEmANCgGaGVhZGVyBGJvZHkGZm9vdGVyB2FjdGlvbnMFdGl0bGULZGVz'
    'Y3JpcIgSCrEBEgH2AQLvAQQB2gAAMgObAQcSVQEBBQwBBQEJAQgEBQEBBAInAQYXBAwGBB/C'
    'AQUCAwECOwEBPAICBSIBAgUDFoA0EQMBKQcIAmQBChkfEAXDAQkCBIAkfxgZATEOFlsCBwYF'
    'Fg4EBUQEBAEJCQ0GAgo6AR4FAgEGBAIJBwcDCwMJBAQGAQwLAgsDAiQKKAsFBgQEFhAPBhMB'
    'HQcHAjcQfKoBUFNMRkVDd1RlsAF1mgGgATktBQgEERkSEBMUFhV+qAF7PKkBUVKuAURNTEtH'
    'RUJOSndhhQFUI7ABVWJXfw4HSTuiAZwBlAGVAQ2qAU9Td15fVXNWV5cBmwFgD4AQgA8QkgGv'
    'AZ0BQZoBJSotMysFhgGIaQGaAYATFgWeAZYBJyYkAZ8BCFVXaVyOAYoBggGlgAwHVldpjgGI'
    'AYOADAYFeJEBjgGJgAsVBlWtAVdpAV0HpgGiAXClAVukAVoGppAJA6EBowHRAMsBOhHRAOAA'
    'D9EAFQI6DzLlAPcAf8gA9QgXHlhnrQFvDRbRAOwRemOrATUpNy8OVXKdAVhoal2PgNAGPT6M'
    'AQIDCojjCaUBc4ABjQGHAYGA5gQ/Po0BkID7CK0BaV1YWWsACYjmiOMEdnBWpQGA6JDlgO0A'
    'M/MBnwYYH0h5cWYX0QCnCHmsATAoZDQuOOkAWs0AWQEGNecAPMgAlgsMHCNAdG6ZAQ2EARDR'
    'AJsANqIaihgCiAE58QGjgGKIYQCEsawAD88BjwKIATv9AL6ZBugARtgARQEGNPIAjQsLHSKn'
    'AW2YAQ2LARHRAUwCfSw48QFAgFaAVACLsT8AGNMAW6ruADr9ALuZAwAZ0wBlsqzoAGbYAGUB'
    'BjHzA04DCRsgbNMBYwEyNvEBY4hP2wFfADKpX+YAX84AsdkBWAAysVjpAF/QAF71AVEDChoh'
    'k9MEAwAx8gFRkE+pUtIE9wAx/AFRgGGY8vMBMbA+BwYMAAAODw8QgAVOBwEBARERERkbGRwc'
    'HB8fHyEiISMjIyUlJScpJyoqKiwsLC4wLjExMTMzMzU2NQACAwMSGh0SGiQmKCstLzI0GgAE'
    'AAUABgAHAwgTCB4gHoAFmAITAgkUCQIKFQoCCxYLAgwXDAINGA0=',
  );
}
