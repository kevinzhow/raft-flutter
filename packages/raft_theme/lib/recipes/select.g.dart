// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `select`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftSelectRecipeChrome {
  default_('default'),
  field('field');

  const RaftSelectRecipeChrome(this.css);
  final String css;
}

class RaftSelectRecipeStyle extends RaftRecipeSlots {
  RaftSelectRecipeStyle({
    required RaftSlotStyle trigger,
    required RaftSlotStyle icon,
    required RaftSlotStyle value,
    required RaftSlotStyle fitFrame,
    required RaftSlotStyle sizer,
    required RaftSlotStyle sizerLabel,
    required RaftSlotStyle sizerPlaceholder,
    required RaftSlotStyle positioner,
    required RaftSlotStyle content,
    required RaftSlotStyle listFrame,
    required RaftSlotStyle list,
    required RaftSlotStyle item,
    required RaftSlotStyle actionItem,
    required RaftSlotStyle itemLeading,
    required RaftSlotStyle itemIndicator,
    required RaftSlotStyle itemText,
    required RaftSlotStyle itemDescription,
    required RaftSlotStyle label,
    required RaftSlotStyle group,
    required RaftSlotStyle groupLabel,
    required RaftSlotStyle separator,
    required RaftSlotStyle scrollArrow,
    required RaftSlotStyle empty,
  }) : super([
         trigger,
         icon,
         value,
         fitFrame,
         sizer,
         sizerLabel,
         sizerPlaceholder,
         positioner,
         content,
         listFrame,
         list,
         item,
         actionItem,
         itemLeading,
         itemIndicator,
         itemText,
         itemDescription,
         label,
         group,
         groupLabel,
         separator,
         scrollArrow,
         empty,
       ], RaftSelectRecipe.slotNames);
  const RaftSelectRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get trigger => slotAt(0);
  RaftSlotStyle get icon => slotAt(1);
  RaftSlotStyle get value => slotAt(2);
  RaftSlotStyle get fitFrame => slotAt(3);
  RaftSlotStyle get sizer => slotAt(4);
  RaftSlotStyle get sizerLabel => slotAt(5);
  RaftSlotStyle get sizerPlaceholder => slotAt(6);
  RaftSlotStyle get positioner => slotAt(7);
  RaftSlotStyle get content => slotAt(8);
  RaftSlotStyle get listFrame => slotAt(9);
  RaftSlotStyle get list => slotAt(10);
  RaftSlotStyle get item => slotAt(11);
  RaftSlotStyle get actionItem => slotAt(12);
  RaftSlotStyle get itemLeading => slotAt(13);
  RaftSlotStyle get itemIndicator => slotAt(14);
  RaftSlotStyle get itemText => slotAt(15);
  RaftSlotStyle get itemDescription => slotAt(16);
  RaftSlotStyle get label => slotAt(17);
  RaftSlotStyle get group => slotAt(18);
  RaftSlotStyle get groupLabel => slotAt(19);
  RaftSlotStyle get separator => slotAt(20);
  RaftSlotStyle get scrollArrow => slotAt(21);
  RaftSlotStyle get empty => slotAt(22);
}

abstract final class RaftSelectRecipe {
  static const String recipeName = 'select';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('chrome', ['default', 'field'], 'default', false),
    RaftRecipeAxis('fit', ['true', 'false'], null, true),
  ];
  static RaftSelectRecipeStyle resolve({
    RaftSelectRecipeChrome? chrome,
    bool? fit,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftSelectRecipeStyle._(
    _r.eval([chrome?.css, fit?.toString()], states, tokens),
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
    '/AYjFwd0cmlnZ2VyBGljb24FdmFsdWUIZml0RnJhbWUFc2l6ZXIKkAUFTGFiZWwQkAoIUGxh'
    'Y2Vob2xkgBsKcG9zaXRpb25lcgeAPwd0ZW50CWxpc5g+AASICQcEaXRlbQphY4gkAEmACgAL'
    'iA8HTGVhZGluZw2ICwlJbmRpY2F0b3IIiA0EVGV4dA+ICAZEZXNjcmlwiDYBBWyIewYFZ3Jv'
    'dXAKkAWQjAUJc2VwYXKIOQALgCo8b2xsQXJyb3cFZW1wdHmLAQIBAQMBqQGOAQEHAw4EBAUD'
    'BhcBAVECrgErcm4DDwcBCyQFDQGlAQoDAjIPAYAADQ4BASIDIA0uAQMEKQICgD1/CQENBQQF'
    'lgEOEAZnBTsLAwECBAEgBgQELhJ3DwMGBwMaRwgKBQkNGy0OFRIDAQkFDQMMBAUHAQ4FAg0D'
    'EkYBCAEBAgMKCTUDAyoCBAQNAR0kSXVNTl+CASoCAQcGEkWGAT1wZWMcHUiBATx9LS4jMiIx'
    'JysoKRARDFszd01PgwEgC35dDA0PBTNYNIQBgAEEQVg0QgkeczNDNWBkS3UChwE8gAMjOQNM'
    'iQFfDW1SWmBVX3IYYX12bm8CBVYGU1Z0MzVnITOGAXcfgHUCYIABgHgWVzY/QHFobHk5fRpH'
    'JjAvJCUKCw4ICRugJAA+oCSQIQB/gCGIHwIICQyIjAMTFHh/iAwBC2SQmzl9DAsNDwRYNFCI'
    'AQleWBeIARU7ejp+BVE7fDx/AjM1B2toZmJ6N34GRncbBVwZERZKigEzRIYBH01PgGANISAT'
    'FBh+BWhrgAF5fibLARPUAREDhQFZVMsAKYE8gCcAfcgAIwhpezgABEVwaiyBFQE4ItIA+MoA'
    '9gJ7OAPQAPm49wJ7OCjKAHHWAG+InDYDABcAGBwYAAEAAgADAAQBBRkBBhkABwAIAAkACgEL'
    'GgEMGwANAA4ADwAQABEAEgATABQAFQAW',
  );
}
