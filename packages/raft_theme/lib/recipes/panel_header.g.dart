// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `panelHeader`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftPanelHeaderRecipeSize {
  sm('sm'),
  md('md');

  const RaftPanelHeaderRecipeSize(this.css);
  final String css;
}

class RaftPanelHeaderRecipeStyle extends RaftRecipeSlots {
  RaftPanelHeaderRecipeStyle({
    required RaftSlotStyle header,
    required RaftSlotStyle sectionHeader,
    required RaftSlotStyle headerIcon,
    required RaftSlotStyle headerContent,
    required RaftSlotStyle heading,
    required RaftSlotStyle title,
    required RaftSlotStyle meta,
    required RaftSlotStyle status,
    required RaftSlotStyle activity,
    required RaftSlotStyle actions,
  }) : super([
         header,
         sectionHeader,
         headerIcon,
         headerContent,
         heading,
         title,
         meta,
         status,
         activity,
         actions,
       ], RaftPanelHeaderRecipe.slotNames);
  const RaftPanelHeaderRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get header => slotAt(0);
  RaftSlotStyle get sectionHeader => slotAt(1);
  RaftSlotStyle get headerIcon => slotAt(2);
  RaftSlotStyle get headerContent => slotAt(3);
  RaftSlotStyle get heading => slotAt(4);
  RaftSlotStyle get title => slotAt(5);
  RaftSlotStyle get meta => slotAt(6);
  RaftSlotStyle get status => slotAt(7);
  RaftSlotStyle get activity => slotAt(8);
  RaftSlotStyle get actions => slotAt(9);
}

abstract final class RaftPanelHeaderRecipe {
  static const String recipeName = 'panelHeader';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('size', ['sm', 'md'], null, true),
  ];
  static RaftPanelHeaderRecipeStyle resolve({
    RaftPanelHeaderRecipeSize? size,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftPanelHeaderRecipeStyle._(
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
    'xQIQCgZoZWFkZXINc2VjdGlvbkiQDQAKmBQESWNvbg2YCgdDb250ZW50B4gNFmluZwV0aXRs'
    'ZQRtZXRhBnN0YXR1cwhhgD8Edml0eQeICB9vbnNHiQGAAQLPAQNC2QIWFwcBAQwESAEB8AIB'
    'Ay0EA4AOCAECqwHQAREFN4AKCAEBAwUKAgEBMIgKKSMmAwsaMQkBVYYBNAQVHB08CQECCQw8'
    'CxARHD4eGyc6AQILDAdCKCorGM0AEEgmKSUkIyIhIBMRPz4eHzMyPQoNBkU7PDc4EA8OCRE1'
    'EhMfLS8wLgQRNR4aBUYWRBRCBzVGFkBDLDQOHT4eGAkIORZAFTZDBAMKgA4AGYAYCQQDAAYR'
    'Ph4XMQWIKIAnFkEAAAABAAIAAwAEAAUBBgYKAAcACAAJ',
  );
}
