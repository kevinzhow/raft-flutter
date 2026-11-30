// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageFooter`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageFooterRecipeBadgeStatus {
  read('read'),
  unread('unread');

  const RaftMessageFooterRecipeBadgeStatus(this.css);
  final String css;
}

class RaftMessageFooterRecipeStyle extends RaftRecipeSlots {
  RaftMessageFooterRecipeStyle({
    required RaftSlotStyle savedIndicator,
    required RaftSlotStyle readReceipt,
    required RaftSlotStyle badge,
    required RaftSlotStyle badgeSeparator,
  }) : super([
         savedIndicator,
         readReceipt,
         badge,
         badgeSeparator,
       ], RaftMessageFooterRecipe.slotNames);
  const RaftMessageFooterRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get savedIndicator => slotAt(0);
  RaftSlotStyle get readReceipt => slotAt(1);
  RaftSlotStyle get badge => slotAt(2);
  RaftSlotStyle get badgeSeparator => slotAt(3);
}

abstract final class RaftMessageFooterRecipe {
  static const String recipeName = 'messageFooter';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('badgeStatus', ['read', 'unread'], null, true),
    RaftRecipeAxis('iconOnly', ['true', 'false'], 'false', false),
  ];
  static RaftMessageFooterRecipeStyle resolve({
    RaftMessageFooterRecipeBadgeStatus? badgeStatus,
    bool? iconOnly,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageFooterRecipeStyle._(
    _r.eval([badgeStatus?.css, iconOnly?.toString()], states, tokens),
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
    '3QEiBA5zYXZlZEluZGljYXRvcgtyZWFkUmVjZWlwdAViYWRnZQ6QBQRTZXBhcoggWSvaAwIB'
    'CwMBzwHEASYH8wMKBQrCAQiAATURBW+IARBzBQgtOSc8AhQOAhdLAQIDBQg7NgYXERUUEg0Y'
    'Kh8AIwsmEAYXChMZIh4IAwUMFhEhEg0qAA8MKCUBFogkgCMHKQAODR0JHCCAKgUHEAYCASe4'
    'PQMOHRsamBYDFwoCBM8AMIgvCyQCAAQAAQECAgUAAw==',
  );
}
