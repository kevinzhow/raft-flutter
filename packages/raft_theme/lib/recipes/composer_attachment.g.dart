// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `composerAttachment`.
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

/// raft-ui recipe `composerAttachment` (`dist/components/composer/composer-attachment.recipe.mjs`, index.mjs:18200).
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
    [1518, 1527, 1586, 1880, 1879, 1854, 1908, 1869, 2607, 2507, 1855, 1870],
    [2665, 2970, 2310],
    [1518, 1525, 1586, 2644, 14, 2507],
    _classPrefix0,
    [1736, 2665, 527],
    [2665, 1518, 1791, 2943, 503, 499, 2045, 1587, 2696, 999, 1013, 952, 2630, 2843, 517],
    [2665, 997, 2755, 2741, 2465, 29, 28, 25, 24, 27, 26, 2696, 999, 1013, 952],
    [2310, 1519, 1518, 1523, 2050, 1583],
    [997, 2920, 1575, 2842, 1576, 2843],
    [997, 2970, 2920, 2858, 1573, 2861, 2845],
    [..._classPrefix1, 2836, 2696, 975, 1573, 2861, 1568, 2843],
    [729, 2993, 1787, 2465, 2670, 1027, 2071, 2967, 2690, 969],
    [997, 1822, 2692, 964],
    [..._classPrefix1, 697, 2836, 2696, 1004, 975, 1575, 2834, 1576, 2839],
    [729, 2985, 1518, 2045, 2050, 1717, 643, 499, 206, 201, 2762, 2704, 1001, 1015, 969, 2843, 2436, 1945, 738, 2460, 1558, 1467, 1464, 1461, 1477, 766, 743, 772, 644, 501],
    [..._classPrefix0, 2071],
    [..._classPrefix0, 2670],
  ];
  static const List<int> _classPrefix0 = [729, 2888, 2985, 210, 2765, 2694, 2737, 486];
  static const List<int> _classPrefix1 = [729, 2025, 2993, 1518, 1523, 2045, 2050, 2628];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14], [0, 1, 2, 15, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
    [0, 1, 2, 16, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14],
  ];
}
