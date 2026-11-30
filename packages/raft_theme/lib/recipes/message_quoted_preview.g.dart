// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageQuotedPreview`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageQuotedPreviewRecipeStyle extends RaftRecipeSlots {
  RaftMessageQuotedPreviewRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle channel,
    required RaftSlotStyle thread,
    required RaftSlotStyle author,
    required RaftSlotStyle authorName,
    required RaftSlotStyle authorMeta,
    required RaftSlotStyle authorDelegatedBy,
    required RaftSlotStyle timestamp,
    required RaftSlotStyle text,
    required RaftSlotStyle attachments,
    required RaftSlotStyle attachment,
    required RaftSlotStyle loading,
    required RaftSlotStyle unavailable,
  }) : super([
         root,
         content,
         header,
         channel,
         thread,
         author,
         authorName,
         authorMeta,
         authorDelegatedBy,
         timestamp,
         text,
         attachments,
         attachment,
         loading,
         unavailable,
       ], RaftMessageQuotedPreviewRecipe.slotNames);
  const RaftMessageQuotedPreviewRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get content => slotAt(1);
  RaftSlotStyle get header => slotAt(2);
  RaftSlotStyle get channel => slotAt(3);
  RaftSlotStyle get thread => slotAt(4);
  RaftSlotStyle get author => slotAt(5);
  RaftSlotStyle get authorName => slotAt(6);
  RaftSlotStyle get authorMeta => slotAt(7);
  RaftSlotStyle get authorDelegatedBy => slotAt(8);
  RaftSlotStyle get timestamp => slotAt(9);
  RaftSlotStyle get text => slotAt(10);
  RaftSlotStyle get attachments => slotAt(11);
  RaftSlotStyle get attachment => slotAt(12);
  RaftSlotStyle get loading => slotAt(13);
  RaftSlotStyle get unavailable => slotAt(14);
}

abstract final class RaftMessageQuotedPreviewRecipe {
  static const String recipeName = 'messageQuotedPreview';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [];
  static RaftMessageQuotedPreviewRecipeStyle resolve({
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageQuotedPreviewRecipeStyle._(
    _r.eval(const [], states, tokens),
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
    'wAIgDwRyb290B2NvbnRlbnQGaGVhZGVyB2NoYW5uZWwGdGhygBAHBmF1dGhvcgqYBgNOYW1l'
    'oAoETWV0YRGYCiFEZWxlZ2F0ZWRCeQl0aW1lc3RhbXAEdGV4dAthdHRhY2htgF4Bcwq4C38H'
    'bG9hZGluZwt1bmF2YWlsYWJsZS3XAwafAoMBJgQDCwO+AwgfCgUDBwHJAV1YEQIj1wEQDmUN'
    'DRplPQcfOR8BCQMDCgNBLAQOCCsgBgcIBB0nAhcbBwkXFBIQGxwIExUPJQ4mAQAEExcUEAQq'
    'JQwnAyokJgQhLCUnBhghDSkiJhcDFiMnBAkKEBkLExQRDx8DHg0pJwEIKwKYTBIKBSsoBwgd'
    'IyYaCwAAAAEAAgADgAESBAAFAAYABwAIAAkACgALAAwADQ==',
  );
}
