// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `filePreview`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftFilePreviewRecipePlacement {
  corner('corner'),
  inline('inline');

  const RaftFilePreviewRecipePlacement(this.css);
  final String css;
}

class RaftFilePreviewRecipeStyle extends RaftRecipeSlots {
  RaftFilePreviewRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle document,
    required RaftSlotStyle file,
    required RaftSlotStyle code,
    required RaftSlotStyle fileZip,
    required RaftSlotStyle fileZipStack,
    required RaftSlotStyle fileZipTeeth,
    required RaftSlotStyle fileZipRow,
    required RaftSlotStyle fileZipDark,
    required RaftSlotStyle fileZipLight,
    required RaftSlotStyle fileZipPull,
    required RaftSlotStyle codeStack,
    required RaftSlotStyle codeRow,
    required RaftSlotStyle codeRowIndent,
    required RaftSlotStyle codeTextRow,
    required RaftSlotStyle codeGlyph,
    required RaftSlotStyle codeTagLine,
    required RaftSlotStyle codeAttributeLine,
    required RaftSlotStyle codeTextLine,
    required RaftSlotStyle codeSelfClosingLine,
    required RaftSlotStyle badge,
    required RaftSlotStyle media,
  }) : super([
         root,
         document,
         file,
         code,
         fileZip,
         fileZipStack,
         fileZipTeeth,
         fileZipRow,
         fileZipDark,
         fileZipLight,
         fileZipPull,
         codeStack,
         codeRow,
         codeRowIndent,
         codeTextRow,
         codeGlyph,
         codeTagLine,
         codeAttributeLine,
         codeTextLine,
         codeSelfClosingLine,
         badge,
         media,
       ], RaftFilePreviewRecipe.slotNames);
  const RaftFilePreviewRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get document => slotAt(1);
  RaftSlotStyle get file => slotAt(2);
  RaftSlotStyle get code => slotAt(3);
  RaftSlotStyle get fileZip => slotAt(4);
  RaftSlotStyle get fileZipStack => slotAt(5);
  RaftSlotStyle get fileZipTeeth => slotAt(6);
  RaftSlotStyle get fileZipRow => slotAt(7);
  RaftSlotStyle get fileZipDark => slotAt(8);
  RaftSlotStyle get fileZipLight => slotAt(9);
  RaftSlotStyle get fileZipPull => slotAt(10);
  RaftSlotStyle get codeStack => slotAt(11);
  RaftSlotStyle get codeRow => slotAt(12);
  RaftSlotStyle get codeRowIndent => slotAt(13);
  RaftSlotStyle get codeTextRow => slotAt(14);
  RaftSlotStyle get codeGlyph => slotAt(15);
  RaftSlotStyle get codeTagLine => slotAt(16);
  RaftSlotStyle get codeAttributeLine => slotAt(17);
  RaftSlotStyle get codeTextLine => slotAt(18);
  RaftSlotStyle get codeSelfClosingLine => slotAt(19);
  RaftSlotStyle get badge => slotAt(20);
  RaftSlotStyle get media => slotAt(21);
}

abstract final class RaftFilePreviewRecipe {
  static const String recipeName = 'filePreview';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('placement', ['corner', 'inline'], 'corner', false),
  ];
  static RaftFilePreviewRecipeStyle resolve({
    RaftFilePreviewRecipePlacement? placement,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftFilePreviewRecipeStyle._(
    _r.eval([placement?.css], states, tokens),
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
    '+gMZFgRyb290CGRvY3VtZW50BGZpbGUEY29kZQeICQNaaXAMoAcEU3RhY2uoDAVUZWV0aAqg'
    'DANSb3cLoAoCRGFysCMETGlnaHSoGARQdWxsCYhWkEYAB4gJgDYADaAHAkluZIB7AAuIDQNU'
    'ZXh0gBGQKwRHbHlwaJgVBmFnTGluZRGICwhBdHRyaWJ1dGWIEQAMqDOIDAATkGAIZWxmQ2xv'
    'c2lukDIjBWJhZGdlBW1lZGlhP7gBCPMDzAEFAQEBCBoCChGyAwQtBQm2gA4lBga8AREFF/wB'
    'bAojA2ECDQEUDAMSAQMBAhgCByQCHAcYBFcDAQOAOBgQBRIWByQNFDUtGBkLJBQ7LygrHSUI'
    'LCYMgBMEOxgZKCuIDCcEDRYYGQUkAQ0OGAEwAw0cJwIuBwIuBQcbEzcpCgsEAgEwBA0YERoF'
    'gAQwHhoCCR8EEDIaNAQSOCcHBBI3JwYEEjknBAQSNicHETw9KgMhIyUmEDEaDzMCAAw+CYBz'
    'BhwoJQMsJhKAGqAYAhcVOoCOByAiAAAAAQACgAEjAwAEAAUABgAHAAgACQAKAAsADAANAA4A'
    'DwAQABEAEgETFQAU',
  );
}
