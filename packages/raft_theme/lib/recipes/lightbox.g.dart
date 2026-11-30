// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `lightbox`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftLightboxRecipeStyle extends RaftRecipeSlots {
  RaftLightboxRecipeStyle({
    required RaftSlotStyle portal,
    required RaftSlotStyle backdrop,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle toolbar,
    required RaftSlotStyle headerMeta,
    required RaftSlotStyle headerLabel,
    required RaftSlotStyle title,
    required RaftSlotStyle actions,
    required RaftSlotStyle body,
    required RaftSlotStyle bodyContent,
    required RaftSlotStyle stage,
    required RaftSlotStyle media,
    required RaftSlotStyle navigationButton,
    required RaftSlotStyle infoDock,
    required RaftSlotStyle infoBar,
    required RaftSlotStyle infoTitle,
    required RaftSlotStyle infoActions,
    required RaftSlotStyle thumbnailStrip,
    required RaftSlotStyle thumbnail,
    required RaftSlotStyle thumbnailOverlay,
    required RaftSlotStyle close,
  }) : super([
         portal,
         backdrop,
         content,
         header,
         toolbar,
         headerMeta,
         headerLabel,
         title,
         actions,
         body,
         bodyContent,
         stage,
         media,
         navigationButton,
         infoDock,
         infoBar,
         infoTitle,
         infoActions,
         thumbnailStrip,
         thumbnail,
         thumbnailOverlay,
         close,
       ], RaftLightboxRecipe.slotNames);
  const RaftLightboxRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get portal => slotAt(0);
  RaftSlotStyle get backdrop => slotAt(1);
  RaftSlotStyle get content => slotAt(2);
  RaftSlotStyle get header => slotAt(3);
  RaftSlotStyle get toolbar => slotAt(4);
  RaftSlotStyle get headerMeta => slotAt(5);
  RaftSlotStyle get headerLabel => slotAt(6);
  RaftSlotStyle get title => slotAt(7);
  RaftSlotStyle get actions => slotAt(8);
  RaftSlotStyle get body => slotAt(9);
  RaftSlotStyle get bodyContent => slotAt(10);
  RaftSlotStyle get stage => slotAt(11);
  RaftSlotStyle get media => slotAt(12);
  RaftSlotStyle get navigationButton => slotAt(13);
  RaftSlotStyle get infoDock => slotAt(14);
  RaftSlotStyle get infoBar => slotAt(15);
  RaftSlotStyle get infoTitle => slotAt(16);
  RaftSlotStyle get infoActions => slotAt(17);
  RaftSlotStyle get thumbnailStrip => slotAt(18);
  RaftSlotStyle get thumbnail => slotAt(19);
  RaftSlotStyle get thumbnailOverlay => slotAt(20);
  RaftSlotStyle get close => slotAt(21);
}

abstract final class RaftLightboxRecipe {
  static const String recipeName = 'lightbox';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('nested', ['true', 'false'], null, true),
  ];
  static RaftLightboxRecipeStyle resolve({
    bool? nested,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftLightboxRecipeStyle._(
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
    'hwUoFgZwb3J0YWwIYmFja2Ryb3AHY29udGVudAZoZWFkZXIHdG9vbGJhcgqYDgRNZXRhC5gK'
    'GExhYmVsBXRpdGxlB2FjdGlvbnMEYm9keQuIBABDmEQSBXN0YWdlBW1lZGlhEG5hdmlnYYgo'
    'D0J1dHRvbghpbmZvRG9jaweICANCYXIJiAcAVIhQAAuICQBBmFQPDnRodW1ibmFpbFN0cmlw'
    'CbAOABCwCRVPdmVybGF5BWNsb3NlhgFLAQEBDQIBgAEBAjGACgMBbwKjgAUIKAIH0gEIxAEN'
    'gAtPBBIEAwEBDAEECQEoeyTGASEBAQMMCAEJBQEJBwEHAQECWR4YNwV3BDUCDQIFGgMVNQJ8'
    'EgIvQBADAgIGEgsMBwEDAyABCQgBBBMDCgwCEwSAAAEMAYBFNQILAU0JAQUGLQkCCgYmGgIX'
    'A2xIhAEELkcbLAtiLkcvMSwMCw8ODQ1hdi9JPlpnXmUgdRARE5ANCkNoXWQCAAMBJCUdgBN4'
    'BS9RMEk8DkZ2SWlCcRpqOXk6U358CFEwggFqOX04ewUvdkk7EQlhUDBZHTczMjQDZltfCGJs'
    'L1AwSUpYBmFNTiIgdRphGIUBRklKfy1VVlcqFRZ3cyMmHnt1RRk1NhcIYhhuKEyFAS9KEGEv'
    'SYMBT1I9cmtjXB97dIIAiGUEOXo6ewyIZA0GCggJBAUHYApiGG0pS4AxIklKPBFBYWx4WIAB'
    'LRMUEnMjVHUnRCsJYhhHIYEBLRxAPwFhgO8ILBwAAAEBFgEAgNIjAAQABQAGAAcACAAJAAoA'
    'CwAMAA0ADgAPABAAEQASABMAFAAV',
  );
}
