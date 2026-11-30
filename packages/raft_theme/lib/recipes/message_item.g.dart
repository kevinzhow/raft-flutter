// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageItem`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

class RaftMessageItemRecipeStyle extends RaftRecipeSlots {
  RaftMessageItemRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle gutter,
    required RaftSlotStyle avatarSlot,
    required RaftSlotStyle continuationTime,
    required RaftSlotStyle content,
    required RaftSlotStyle header,
    required RaftSlotStyle senderGroup,
    required RaftSlotStyle sender,
    required RaftSlotStyle senderButton,
    required RaftSlotStyle senderBadges,
    required RaftSlotStyle meta,
    required RaftSlotStyle time,
    required RaftSlotStyle inlineStatus,
    required RaftSlotStyle delegatedBy,
    required RaftSlotStyle delegatedByName,
    required RaftSlotStyle delegatedByButton,
    required RaftSlotStyle delegatedAvatar,
    required RaftSlotStyle edited,
    required RaftSlotStyle trailing,
    required RaftSlotStyle body,
    required RaftSlotStyle searchMatch,
    required RaftSlotStyle embedded,
    required RaftSlotStyle attachments,
    required RaftSlotStyle footer,
    required RaftSlotStyle toolbar,
    required RaftSlotStyle toolbarButton,
  }) : super([
         root,
         gutter,
         avatarSlot,
         continuationTime,
         content,
         header,
         senderGroup,
         sender,
         senderButton,
         senderBadges,
         meta,
         time,
         inlineStatus,
         delegatedBy,
         delegatedByName,
         delegatedByButton,
         delegatedAvatar,
         edited,
         trailing,
         body,
         searchMatch,
         embedded,
         attachments,
         footer,
         toolbar,
         toolbarButton,
       ], RaftMessageItemRecipe.slotNames);
  const RaftMessageItemRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get gutter => slotAt(1);
  RaftSlotStyle get avatarSlot => slotAt(2);
  RaftSlotStyle get continuationTime => slotAt(3);
  RaftSlotStyle get content => slotAt(4);
  RaftSlotStyle get header => slotAt(5);
  RaftSlotStyle get senderGroup => slotAt(6);
  RaftSlotStyle get sender => slotAt(7);
  RaftSlotStyle get senderButton => slotAt(8);
  RaftSlotStyle get senderBadges => slotAt(9);
  RaftSlotStyle get meta => slotAt(10);
  RaftSlotStyle get time => slotAt(11);
  RaftSlotStyle get inlineStatus => slotAt(12);
  RaftSlotStyle get delegatedBy => slotAt(13);
  RaftSlotStyle get delegatedByName => slotAt(14);
  RaftSlotStyle get delegatedByButton => slotAt(15);
  RaftSlotStyle get delegatedAvatar => slotAt(16);
  RaftSlotStyle get edited => slotAt(17);
  RaftSlotStyle get trailing => slotAt(18);
  RaftSlotStyle get body => slotAt(19);
  RaftSlotStyle get searchMatch => slotAt(20);
  RaftSlotStyle get embedded => slotAt(21);
  RaftSlotStyle get attachments => slotAt(22);
  RaftSlotStyle get footer => slotAt(23);
  RaftSlotStyle get toolbar => slotAt(24);
  RaftSlotStyle get toolbarButton => slotAt(25);
}

abstract final class RaftMessageItemRecipe {
  static const String recipeName = 'messageItem';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('compact', ['true', 'false'], null, true),
  ];
  static RaftMessageItemRecipeStyle resolve({
    bool? compact,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageItemRecipeStyle._(
    _r.eval([compact?.toString()], states, tokens),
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
    'qgYpGgRyb290Bmd1dHRlcgphdmF0YXJTbG90EGNvbnRpbnVhdGlvblRpbWUHiBANZW50Bmhl'
    'YWRlcgtzZW6ABgVHcm91cAaYCwAMmAYAQoBKAW9uqAwLYWRnZXMEbWV0YQR0gEUZDGlubGlu'
    'ZVN0YXR1cwtkZWxlZ2F0ZWRCeQ/IAAsETmFtZRHIAA+YUbghAEGQpQMGZWRpgAwECHRyYWmA'
    'UwVnBGJvZHmAlhlhcmNoTWF0Y2gIZW1iZWRkZWQLYXR0YWNobYC9AnMGZoDuCmVyB3Rvb2xi'
    'YXINoAeYYgWXAVIBIAGIADiTAk8EV3MHBAayAQgHFAUSAwQVAQECCxUDkQEZAWYEOwIxDQEB'
    'Bg0BEQQBAQQFCgEDISFPQAIsARuQPQIBAQeIBAAJgAMWBA8vAQ8BBSdJDVMFAQ8SDgsFASgo'
    'FAWAIAOMAQcXgB8IAgYCAggEAQkMgCwYAwECBAIBFgYQDQkUAwoCAw0FARYCIwMeD4BjVAgb'
    'IjhsJzk1TE0vMEhJSy5GW2hrGBoSSkUQC2EiR0NEOzxjKywEbH97kQEHbH96J5EBVAgJDm12'
    'kgGDAY4BMooBhAEEXCiFAYcBCVcnXFI0ZFVBQg2QCAopVgMHAgUGBAhcj4CUBjGHAXJjLQzI'
    'AAsKHSWQAU8EUH9TMwSAFQaGAYgBBn+SiFEAg4AKAQN/iBAQDFE2Ul1+kwE/QD0+hgGJAQKA'
    'KAAJgAMBHSSAOoBCDgqBATd1YxMRICF8HgRekpBEDwkOJhuWASc6U3cABpQBeAGImgh5Bwx1'
    'FmlqHIuAQSBgAoIBYAVfJypTNBIOlQEnU2INjQFabjNldGcUb3FwfRSAkQ9UCYABc1lYFxVm'
    'iQFODyMfgGnPASXNASQ2GQEAGgAAAQACAAMABAAFAAYABwAIAAkACgALAAwADQAOAA8AEAAR'
    'ABIAEwAUABUAFgAXABgAGQ==',
  );
}
