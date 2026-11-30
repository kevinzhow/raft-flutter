// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `listRow`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftListRowRecipeVariant {
  default_('default'),
  plain('plain'),
  entry('entry');

  const RaftListRowRecipeVariant(this.css);
  final String css;
}

class RaftListRowRecipeStyle extends RaftRecipeSlots {
  RaftListRowRecipeStyle({
    required RaftSlotStyle group,
    required RaftSlotStyle root,
    required RaftSlotStyle icon,
    required RaftSlotStyle body,
    required RaftSlotStyle line,
    required RaftSlotStyle title,
    required RaftSlotStyle subtitle,
    required RaftSlotStyle description,
    required RaftSlotStyle meta,
    required RaftSlotStyle value,
    required RaftSlotStyle chevron,
  }) : super([
         group,
         root,
         icon,
         body,
         line,
         title,
         subtitle,
         description,
         meta,
         value,
         chevron,
       ], RaftListRowRecipe.slotNames);
  const RaftListRowRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get group => slotAt(0);
  RaftSlotStyle get root => slotAt(1);
  RaftSlotStyle get icon => slotAt(2);
  RaftSlotStyle get body => slotAt(3);
  RaftSlotStyle get line => slotAt(4);
  RaftSlotStyle get title => slotAt(5);
  RaftSlotStyle get subtitle => slotAt(6);
  RaftSlotStyle get description => slotAt(7);
  RaftSlotStyle get meta => slotAt(8);
  RaftSlotStyle get value => slotAt(9);
  RaftSlotStyle get chevron => slotAt(10);
}

abstract final class RaftListRowRecipe {
  static const String recipeName = 'listRow';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('variant', ['default', 'plain', 'entry'], 'default', false),
    RaftRecipeAxis('interactive', ['true', 'false'], 'true', false),
    RaftRecipeAxis('attached', ['true', 'false'], 'false', false),
    RaftRecipeAxis('cell', ['false', 'true'], 'false', false),
    RaftRecipeAxis('wrap', ['true', 'false'], 'false', false),
  ];
  static RaftListRowRecipeStyle resolve({
    RaftListRowRecipeVariant? variant,
    bool? interactive,
    bool? attached,
    bool? cell,
    bool? wrap,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftListRowRecipeStyle._(
    _r.eval(
      [
        variant?.css,
        interactive?.toString(),
        attached?.toString(),
        cell?.toString(),
        wrap?.toString(),
      ],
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
    'jgokCwVncm91cARyb290BGljb24EYm9keQRsaW5lBXRpdGxlCHN1YpAICQtkZXNjcmlwdGmA'
    'JBdtZXRhBXZhbHVlB2NoZXZyb2563AIFlQGAAAAviAQkAVcBASYKSQEBCCEKAQICAwIBBwIB'
    'AQcBAQIHBQcnFgYO4gIBJIAQCAwjAQMOAQIBIIAyEAYDAlM9+gECBSNCL1UIBjAQgBMACYA1'
    'gAARAgEtBTgcBhgMGwYIDh0jAjkDiBVfFgIKAQ8DAQU1BiwDHQkzSzVbZSorKHEsQjN4S0RA'
    'Y3I8TAgGB2kJVlVTUjEwLi8UExESSV1eC2RhdjJaODktWVhRV1QHM2dERW0BAAUzSzQ1PgQz'
    'S0Q/B0s0d249QWwGgAcCcDtpiA4Rb2p5dAdLdzpzO2hrBUdnd3VrkDcAa4A3kB0AQ9wAciRG'
    'ZEMpZloDBAVIAl9cIRUnFhoeIh8kFyYbHDY3LFBPEE1OV1Q25AC2CSEVJSMdIBkYDA+QwAAw'
    '7AA2AQ08+QCrADHuAKQAK5gx0QAwAWIKqC4BYEqQywBC2QAr2gCXAWBKoUUAM+EAbswBQgBA'
    '9gB2oHQAL+IA47GBAQ479wDnAQ4u6wDgADn2AGoAKNgB6soDQgA/2AAo4QE9ACPgAGgAOPUA'
    'Yy0AAA8BDA0MDg8QDxESExQVFhcYGRoZGhscGxwAAgADAAQABQAGEAcLAAgACQAK',
    const [
      RaftRecipePackBinding(
        'group',
        'border-top-left-radius',
        RaftRecipeTokenKind.number,
        'radius.container',
      ),
      RaftRecipePackBinding(
        'group',
        'border-top-right-radius',
        RaftRecipeTokenKind.number,
        'radius.container',
      ),
      RaftRecipePackBinding(
        'group',
        'border-bottom-left-radius',
        RaftRecipeTokenKind.number,
        'radius.container',
      ),
      RaftRecipePackBinding(
        'group',
        'border-bottom-right-radius',
        RaftRecipeTokenKind.number,
        'radius.container',
      ),
    ],
  );
}
