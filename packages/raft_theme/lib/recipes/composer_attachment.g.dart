// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerAttachment`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `side` axis of `composerAttachment`; `css` is the value as written in the raft-ui source.
enum RaftComposerAttachmentRecipeSide {
  prev('prev'), next('next');
  const RaftComposerAttachmentRecipeSide(this.css); final String css;
}

/// Resolved slots of [RaftComposerAttachmentRecipe].
class RaftComposerAttachmentRecipeStyle {
  const RaftComposerAttachmentRecipeStyle({
    required this.attachments, required this.attachmentsScrollArea, required this.attachmentsRow,
    required this.attachmentsNav, required this.attachment, required this.attachmentFile,
    required this.attachmentImage, required this.attachmentBody, required this.attachmentTitle,
    required this.attachmentMeta, required this.attachmentUploadingOverlay,
    required this.attachmentUploadProgressBar, required this.attachmentUploadProgressBarIndicator,
    required this.attachmentFailedOverlay, required this.attachmentRemove});
  final RaftSlotStyle
    attachments, attachmentsScrollArea, attachmentsRow, attachmentsNav, attachment, attachmentFile,
    attachmentImage, attachmentBody, attachmentTitle, attachmentMeta, attachmentUploadingOverlay,
    attachmentUploadProgressBar, attachmentUploadProgressBarIndicator, attachmentFailedOverlay,
    attachmentRemove;
  Map<String, RaftSlotStyle> get slots => {
    'attachments': attachments, 'attachmentsScrollArea': attachmentsScrollArea,
    'attachmentsRow': attachmentsRow, 'attachmentsNav': attachmentsNav, 'attachment': attachment,
    'attachmentFile': attachmentFile, 'attachmentImage': attachmentImage, 'attachmentBody': attachmentBody,
    'attachmentTitle': attachmentTitle, 'attachmentMeta': attachmentMeta,
    'attachmentUploadingOverlay': attachmentUploadingOverlay,
    'attachmentUploadProgressBar': attachmentUploadProgressBar,
    'attachmentUploadProgressBarIndicator': attachmentUploadProgressBarIndicator,
    'attachmentFailedOverlay': attachmentFailedOverlay, 'attachmentRemove': attachmentRemove};
}

/// raft-ui recipe `composerAttachment` (`dist/components/composer/composer-attachment.recipe.mjs`, index.mjs:18205).
///
/// Used by: ComposerAttachment, ComposerAttachmentBody, ComposerAttachmentFailedOverlay, ComposerAttachmentFile, ComposerAttachmentImage, ComposerAttachmentMeta, ComposerAttachmentRemove, ComposerAttachmentTitle, ComposerAttachmentUploadProgressBar, ComposerAttachmentUploadingOverlay, ComposerAttachments, ComposerAttachmentsScrollArea.
abstract final class RaftComposerAttachmentRecipe {
  static const String recipeName = 'composerAttachment';
  static const List<String> slotNames = [
    'attachments', 'attachmentsScrollArea', 'attachmentsRow', 'attachmentsNav', 'attachment',
    'attachmentFile', 'attachmentImage', 'attachmentBody', 'attachmentTitle', 'attachmentMeta',
    'attachmentUploadingOverlay', 'attachmentUploadProgressBar', 'attachmentUploadProgressBarIndicator',
    'attachmentFailedOverlay', 'attachmentRemove'
  ];
  static const List<RaftRecipeAxis> axes = [RaftRecipeAxis('side', ['prev', 'next'], null, true)];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftComposerAttachmentRecipeStyle resolve({
    RaftComposerAttachmentRecipeSide? side, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([side?.css], states, tokens);
    return RaftComposerAttachmentRecipeStyle(
      attachments: s[0], attachmentsScrollArea: s[1], attachmentsRow: s[2], attachmentsNav: s[3],
      attachment: s[4], attachmentFile: s[5], attachmentImage: s[6], attachmentBody: s[7],
      attachmentTitle: s[8], attachmentMeta: s[9], attachmentUploadingOverlay: s[10],
      attachmentUploadProgressBar: s[11], attachmentUploadProgressBarIndicator: s[12],
      attachmentFailedOverlay: s[13], attachmentRemove: s[14]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [1522, 1531, 1590, 1884, 1883, 1858, 1912, 1873, 2614, 2511, 1859, 1874],
    [2672, 2977, 2314],
    [1522, 1529, 1590, 2651, 14, 2511],
    _classPrefix0,
    [1740, 2672, 529],
    [2672, 1522, 1795, 2950, 505, 501, 2049, 1591, 2703, 1003, 1017, 956, 2637, 2850, 519],
    [2672, 1001, 2762, 2748, 2469, 29, 28, 25, 24, 27, 26, 2703, 1003, 1017, 956],
    [2314, 1523, 1522, 1527, 2054, 1587],
    [1001, 2927, 1579, 2849, 1580, 2850],
    [1001, 2977, 2927, 2865, 1577, 2868, 2852],
    [..._classPrefix1, 2843, 2703, 979, 1577, 2868, 1572, 2850],
    [733, 3000, 1791, 2469, 2677, 1031, 2075, 2974, 2697, 973],
    [1001, 1826, 2699, 968],
    [..._classPrefix1, 701, 2843, 2703, 1008, 979, 1579, 2841, 1580, 2846],
    [733, 2992, 1522, 2049, 2054, 1721, 645, 501, 207, 202, 2769, 2711, 1005, 1019, 973, 2850, 2440, 1949, 742, 2464, 1562, 1471, 1468, 1465, 1481, 770, 747, 776, 646, 503],
    [..._classPrefix0, 2075],
    [..._classPrefix0, 2677],
  ];
  static const List<int> _classPrefix0 = [733, 2895, 2992, 211, 2772, 2701, 2744, 488];
  static const List<int> _classPrefix1 = [733, 2029, 3000, 1522, 1527, 2049, 2054, 2635];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
    [0, 1, 2, 16, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
  ];
}
