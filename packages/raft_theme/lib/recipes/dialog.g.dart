// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `dialog`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftDialogRecipeSize {
  sm('sm'),
  md('md'),
  lg('lg'),
  wide('wide');

  const RaftDialogRecipeSize(this.css);
  final String css;
}

enum RaftDialogRecipePlacement {
  center('center'),
  top('top');

  const RaftDialogRecipePlacement(this.css);
  final String css;
}

enum RaftDialogRecipeLayer {
  v0('0'),
  v1('1');

  const RaftDialogRecipeLayer(this.css);
  final String css;
}

class RaftDialogRecipeStyle extends RaftRecipeSlots {
  RaftDialogRecipeStyle({
    required RaftSlotStyle overlay,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle body,
    required RaftSlotStyle footer,
    required RaftSlotStyle footerNote,
    required RaftSlotStyle footerActions,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
  }) : super([
         overlay,
         content,
         header,
         body,
         footer,
         footerNote,
         footerActions,
         title,
         description,
       ], RaftDialogRecipe.slotNames);
  const RaftDialogRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get header => slotAt(2);
  RaftSlotStyle get body => slotAt(3);
  RaftSlotStyle get footer => slotAt(4);
  RaftSlotStyle get footerNote => slotAt(5);
  RaftSlotStyle get footerActions => slotAt(6);
  RaftSlotStyle get title => slotAt(7);
  RaftSlotStyle get description => slotAt(8);
}

abstract final class RaftDialogRecipe {
  static const String recipeName = 'dialog';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md', 'lg', 'wide'], 'md', false),
    RaftRecipeAxis('placement', ['center', 'top'], null, true),
    RaftRecipeAxis('keyboard', ['false', 'true'], null, true),
    RaftRecipeAxis('bar', ['false', 'true'], 'false', false),
    RaftRecipeAxis('layer', ['0', '1'], null, true),
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
    RaftRecipeAxis('start', ['false', 'true'], null, true),
  ];
  static RaftDialogRecipeStyle resolve({
    RaftDialogRecipeSize? size,
    RaftDialogRecipePlacement? placement,
    bool? keyboard,
    bool? bar,
    RaftDialogRecipeLayer? layer,
    bool? nested,
    bool? start,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftDialogRecipeStyle._(
    _r.eval(
      [
        size?.css,
        placement?.css,
        keyboard?.toString(),
        bar?.toString(),
        layer?.css,
        nested?.toString(),
        start?.toString(),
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
    'rwkkCQdvdmVybGF5B2NvbnRlbnQGaGVhZGVyBGJvZHkGZm9vdGVyCpgGAE6ABAANmAoUQWN0'
    'aW9ucwV0aXRsZQtkZXNjcmlwiBIbVm4jLUsC8wIBjQIBBhsMBt4CAgMBAQECAQFHAYgJfwME'
    'KQcKFwiKASWxAQ8EAhsKDiEBBBcRBQJVAQEFEhouOwQBBAQLagECEBAHGgQPIANiAQUGCAMC'
    'FEsYATAEGSVUBxIZUilUGlMCHCs6O0gJTElGRywKIUoiJjcgQ0ADBAo3Gz1DQj8WH1FNDxpK'
    'JigSExAROSBDPxYFAQkqMjBQBh9LT001DTiIGgAgkBsKFBUGKjdMH04eBCqAMwAQgBjIADIB'
    'HSeIcgAIgAQBB1WId8sAdgBVgBceVQgPIjcDBBojSiYgCkNEC0EACjcfURo2Gzw+F0wRGqiA'
    'CQFKDEMLRRgGEhqgXqgQAh0nFc8AzwIODw2IFc4AFABV0AArAjM0Mc8AK4AUAVUY0gArgEWI'
    'GNEAF5DhywAxAC/OAPQAL9AAgwAv0QCviBTRACvRAK+IFNAAr4gW0QCvoBfQAK8ALc4ArwAt'
    '0ACDAC3RAK+IFNEAK9EAr4gU0ACviBbRAK+gFwFVE84AMQEuJIgTzAASAVUW0AAngD+IFs8A'
    'FdIALYBw0AAtiLUAGdMALYBIiBnSABgEVTAAAAqAAgYLCw0XAQEMgAICEhITsAgCFBQVgAIF'
    'FhYXGBgZgAICGhobsAgCHBwdgAIFHh4fICAhgAICIiIjsAgCJCQlgAIFJiYnKCgpgAICKior'
    'sAgCLCwtgAIXLi4vCAIOCAMPSAQECRAQEQAFAAYABwAI',
  );
}
