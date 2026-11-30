// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `alertDialog`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftAlertDialogRecipeStyle extends RaftRecipeSlots {
  RaftAlertDialogRecipeStyle({
    required RaftSlotStyle overlay,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle body,
    required RaftSlotStyle footer,
    required RaftSlotStyle title,
    required RaftSlotStyle description,
  }) : super([
         overlay,
         content,
         header,
         body,
         footer,
         title,
         description,
       ], RaftAlertDialogRecipe.slotNames);
  const RaftAlertDialogRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get overlay => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get header => slotAt(2);
  RaftSlotStyle get body => slotAt(3);
  RaftSlotStyle get footer => slotAt(4);
  RaftSlotStyle get title => slotAt(5);
  RaftSlotStyle get description => slotAt(6);
}

abstract final class RaftAlertDialogRecipe {
  static const String recipeName = 'alertDialog';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('nested', ['false', 'true'], null, true),
  ];
  static RaftAlertDialogRecipeStyle resolve({
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftAlertDialogRecipeStyle._(
    _r.eval([nested?.toString()], states, tokens),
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
    'wwF/BwdvdmVybGF5B2NvbnRlbnQGaGVhZGVyBGJvZHkGZm9vdGVyBXRpdGxlC2Rlc2NyaXB0'
    'aW9uLL4BSwLrApYCAQaRAwEBAkkGATEHChcI4AIPBhsKL6IBSDsEFGoDEDEEDyBmBQYNFEsY'
    'CAQMEysEEAwpFisRKgAbGBwjBiUkISIqCRESFBkQIB4BAggZIB8dCw8oJg4NGRQVCQoHCBoQ'
    'IB0LAwYXGSUPJw4EF4AaiEMQBQEAAAcAAQACAAMABAAFAAY=',
  );
}
