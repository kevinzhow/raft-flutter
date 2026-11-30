// GENERATED — do not edit. Regenerate with `tool/recipes/run`.
// Source: raft-ui 0.95.3 dist/index.mjs (sha256 63bb2df77b8bd7a2),
// tailwindcss 4.3.3 with raft-ui styles.css + Web @theme overrides. Recipe `composerAttachment`.
// ignore_for_file: type=lint

import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

enum RaftComposerAttachmentRecipeSide {
  prev('prev'),
  next('next');

  const RaftComposerAttachmentRecipeSide(this.css);
  final String css;
}

class RaftComposerAttachmentRecipeStyle extends RaftRecipeSlots {
  RaftComposerAttachmentRecipeStyle({
    required RaftSlotStyle attachments,
    required RaftSlotStyle attachmentsScrollArea,
    required RaftSlotStyle attachmentsRow,
    required RaftSlotStyle attachmentsNav,
    required RaftSlotStyle attachment,
    required RaftSlotStyle attachmentFile,
    required RaftSlotStyle attachmentImage,
    required RaftSlotStyle attachmentBody,
    required RaftSlotStyle attachmentTitle,
    required RaftSlotStyle attachmentMeta,
    required RaftSlotStyle attachmentUploadingOverlay,
    required RaftSlotStyle attachmentUploadProgressBar,
    required RaftSlotStyle attachmentUploadProgressBarIndicator,
    required RaftSlotStyle attachmentFailedOverlay,
    required RaftSlotStyle attachmentRemove,
  }) : super([
         attachments,
         attachmentsScrollArea,
         attachmentsRow,
         attachmentsNav,
         attachment,
         attachmentFile,
         attachmentImage,
         attachmentBody,
         attachmentTitle,
         attachmentMeta,
         attachmentUploadingOverlay,
         attachmentUploadProgressBar,
         attachmentUploadProgressBarIndicator,
         attachmentFailedOverlay,
         attachmentRemove,
       ], RaftComposerAttachmentRecipe.slotNames);
  const RaftComposerAttachmentRecipeStyle._(super.slots, super.names);
  RaftSlotStyle get attachments => slotAt(0);
  RaftSlotStyle get attachmentsScrollArea => slotAt(1);
  RaftSlotStyle get attachmentsRow => slotAt(2);
  RaftSlotStyle get attachmentsNav => slotAt(3);
  RaftSlotStyle get attachment => slotAt(4);
  RaftSlotStyle get attachmentFile => slotAt(5);
  RaftSlotStyle get attachmentImage => slotAt(6);
  RaftSlotStyle get attachmentBody => slotAt(7);
  RaftSlotStyle get attachmentTitle => slotAt(8);
  RaftSlotStyle get attachmentMeta => slotAt(9);
  RaftSlotStyle get attachmentUploadingOverlay => slotAt(10);
  RaftSlotStyle get attachmentUploadProgressBar => slotAt(11);
  RaftSlotStyle get attachmentUploadProgressBarIndicator => slotAt(12);
  RaftSlotStyle get attachmentFailedOverlay => slotAt(13);
  RaftSlotStyle get attachmentRemove => slotAt(14);
}

abstract final class RaftComposerAttachmentRecipe {
  static const String recipeName = 'composerAttachment';
  static List<String> get slotNames => _r.slotNames;
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('side', ['prev', 'next'], null, true),
  ];
  static RaftComposerAttachmentRecipeStyle resolve({
    RaftComposerAttachmentRecipeSide? side,
    RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens,
  }) => RaftComposerAttachmentRecipeStyle._(
    _r.eval([side?.css], states, tokens),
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
    '8AQNDwthdHRhY2htZW50cxXIAAsKU2Nyb2xsQXJlYQ7IABUCUm93yQAOA05hdgq4DsgAGQRG'
    'aWxlD7gOBEltYWdlyAAeA0JvZHnIAB4DVGl0bMkAHgRNZXRhGrgOEFVwbG9hZGluZ092ZXJs'
    'YXkbzQAaC1Byb2dyZXNzQmFyJNgAGwlJbmRpY2F0b3IXyACoAGGAqQBkoFgAELgXCVJlbW92'
    'ZWoUCgGIAH+VAQUEjAINAgIOCWgBNh8IBBQGpgELBQYUAgIDCQIM/AIDAwolAQMCAh8KBQIB'
    'BgMBcxIuAx0gAQ4BCAEbIDcPBRvcAXESBShYEwIOEgUTAgICCBoCDQcDQgIEAwECDQMaIgUV'
    'FQIOCBEMJysyPj05PztKSTo8A05nRQYnKjJNACRJCBNiaAlZUlUKAzVODw9OJzdlDQtCM1Md'
    'IBhMXg4PThxXVkgGgHkBBAOIEjYGRSgnKUMxBhxkL10wXgccZ2RgLmFfDxNBaScpQkNLW1Mb'
    'LmEtXgoTaTZITyJEZlAaBBw4URkRqB8pEltTHxsvWjBcHxNoJ0JDYzQQCwgHWFQeIRpeRkAU'
    'RywlJCMmFhUXEQwJqJQARLAJIE8AAAABAAIBAw8QAAQABQAGAAcACAAJAAoACwAMAA0ADg==',
  );
}
