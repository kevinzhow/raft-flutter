// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `messageActionCard`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftMessageActionCardRecipeTone {
  neutral('neutral'),
  primary('primary'),
  information('information'),
  accent('accent'),
  success('success'),
  warning('warning'),
  danger('danger');

  const RaftMessageActionCardRecipeTone(this.css);
  final String css;
}

class RaftMessageActionCardRecipeStyle extends RaftRecipeSlots {
  RaftMessageActionCardRecipeStyle({
    required RaftSlotStyle root,
    required RaftSlotStyle header,
    required RaftSlotStyle headerIcon,
    required RaftSlotStyle headerTitle,
    required RaftSlotStyle headerDescription,
    required RaftSlotStyle headerMeta,
    required RaftSlotStyle headerStatus,
    required RaftSlotStyle status,
    required RaftSlotStyle collapseTrigger,
  }) : super([
         root,
         header,
         headerIcon,
         headerTitle,
         headerDescription,
         headerMeta,
         headerStatus,
         status,
         collapseTrigger,
       ], RaftMessageActionCardRecipe.slotNames);
  const RaftMessageActionCardRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get root => slotAt(0);
  RaftSlotStyle get header => slotAt(1);
  RaftSlotStyle get headerIcon => slotAt(2);
  RaftSlotStyle get headerTitle => slotAt(3);
  RaftSlotStyle get headerDescription => slotAt(4);
  RaftSlotStyle get headerMeta => slotAt(5);
  RaftSlotStyle get headerStatus => slotAt(6);
  RaftSlotStyle get status => slotAt(7);
  RaftSlotStyle get collapseTrigger => slotAt(8);
}

abstract final class RaftMessageActionCardRecipe {
  static const String recipeName = 'messageActionCard';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis(
      'tone',
      [
        'neutral',
        'primary',
        'information',
        'accent',
        'success',
        'warning',
        'danger',
      ],
      null,
      true,
    ),
  ];
  static RaftMessageActionCardRecipeStyle resolve({
    RaftMessageActionCardRecipeTone? tone,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftMessageActionCardRecipeStyle._(
    _r.eval([tone?.css], states, tokens),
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
    'sAMNCQRyb290BmhlYWRlcgqYBgRJY29uC5gKBVRpdGxlEZgLCkRlc2NyaXB0aW9uoCgETWV0'
    'YQyYCgdTdGF0dXMGc5AGfw9jb2xsYXBzZVRyaWdnZXJFrQGkAQsDAQvOAnIBAQECAQIDAgQa'
    'BAEkJgQDOY8ChAEBFwQEBw8BAggBXSJQcA0FASsRAgP3ARACCgMEBmcPbkwHHQIdHCAJAwMN'
    'EAImNAUaLiQ4JQoaPS0vAj46FEMDAzAbOQUWM0EhQwkWKjMrFSBEIT9CBjE9NUAiQxIsJy0j'
    'OxcVNzyADB0TEhEODxAWGj0YLS8FATIZHB02AD46QygpBh4fBBPPACkACdAAEwAL0AATAArQ'
    'ABMAB9AAEwAM0AATAA3QABMZCAAAAAEAAgADAAQABQAGAQcJCgsMDQ4PAAg=',
  );
}
