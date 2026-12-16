// GENERATED from raft-ui 0.118.0 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filePreview`.
// ignore_for_file: type=lint

import 'recipe_resolution.dart';
import 'recipe_runtime.dart';
import 'recipe_utilities.g.dart';

// dart format off
/// `placement` axis of `filePreview` (default `corner`); `css` is the value as written in the raft-ui source.
enum RaftFilePreviewRecipePlacement {
  corner('corner'), inline('inline');
  const RaftFilePreviewRecipePlacement(this.css); final String css;
}

/// Resolved slots of [RaftFilePreviewRecipe].
class RaftFilePreviewRecipeStyle {
  const RaftFilePreviewRecipeStyle({
    required this.root, required this.document, required this.file, required this.code, required this.fileZip,
    required this.fileZipStack, required this.fileZipTeeth, required this.fileZipRow,
    required this.fileZipDark, required this.fileZipLight, required this.fileZipPull, required this.codeStack,
    required this.codeRow, required this.codeRowIndent, required this.codeTextRow, required this.codeGlyph,
    required this.codeTagLine, required this.codeAttributeLine, required this.codeTextLine,
    required this.codeSelfClosingLine, required this.badge, required this.media});
  final RaftSlotStyle
    root, document, file, code, fileZip, fileZipStack, fileZipTeeth, fileZipRow, fileZipDark, fileZipLight,
    fileZipPull, codeStack, codeRow, codeRowIndent, codeTextRow, codeGlyph, codeTagLine, codeAttributeLine,
    codeTextLine, codeSelfClosingLine, badge, media;
  Map<String, RaftSlotStyle> get slots => {
    'root': root, 'document': document, 'file': file, 'code': code, 'fileZip': fileZip,
    'fileZipStack': fileZipStack, 'fileZipTeeth': fileZipTeeth, 'fileZipRow': fileZipRow,
    'fileZipDark': fileZipDark, 'fileZipLight': fileZipLight, 'fileZipPull': fileZipPull,
    'codeStack': codeStack, 'codeRow': codeRow, 'codeRowIndent': codeRowIndent, 'codeTextRow': codeTextRow,
    'codeGlyph': codeGlyph, 'codeTagLine': codeTagLine, 'codeAttributeLine': codeAttributeLine,
    'codeTextLine': codeTextLine, 'codeSelfClosingLine': codeSelfClosingLine, 'badge': badge, 'media': media};
}

/// raft-ui recipe `filePreview` (`dist/components/file-preview/file-preview.recipe.mjs`, index.mjs:17834).
///
/// Used by: FilePreview, FilePreviewBadge, FilePreviewCode, FilePreviewDocument, FilePreviewFile, FilePreviewMedia.
abstract final class RaftFilePreviewRecipe {
  static const String recipeName = 'filePreview';
  static const List<String> slotNames = [
    'root', 'document', 'file', 'code', 'fileZip', 'fileZipStack', 'fileZipTeeth', 'fileZipRow',
    'fileZipDark', 'fileZipLight', 'fileZipPull', 'codeStack', 'codeRow', 'codeRowIndent', 'codeTextRow',
    'codeGlyph', 'codeTagLine', 'codeAttributeLine', 'codeTextLine', 'codeSelfClosingLine', 'badge', 'media'
  ];
  static const List<RaftRecipeAxis> axes = [
    RaftRecipeAxis('placement', ['corner', 'inline'], 'corner', false)
  ];
  static const _recipe = RaftGeneratedRecipe(raftRecipeEngine, recipeName, slotNames, axes, _lists, _combos);

  static RaftFilePreviewRecipeStyle resolve({
    RaftFilePreviewRecipePlacement? placement, RaftRecipeStates states = RaftRecipeStates.none,
    RaftTokenResolver? tokens
  }) {
    final s = _recipe.resolveSlots([placement?.css], states, tokens);
    return RaftFilePreviewRecipeStyle(
      root: s[0], document: s[1], file: s[2], code: s[3], fileZip: s[4], fileZipStack: s[5],
      fileZipTeeth: s[6], fileZipRow: s[7], fileZipDark: s[8], fileZipLight: s[9], fileZipPull: s[10],
      codeStack: s[11], codeRow: s[12], codeRowIndent: s[13], codeTextRow: s[14], codeGlyph: s[15],
      codeTagLine: s[16], codeAttributeLine: s[17], codeTextLine: s[18], codeSelfClosingLine: s[19],
      badge: s[20], media: s[21]);
  }

  static Map<String, RaftSlotStyle> resolveProps(Map<String, String?> props, {RaftRecipeStates states = RaftRecipeStates.none, RaftTokenResolver? tokens}) => _recipe.resolveNamedSlots(props, states, tokens);

  /// Distinct class lists (indices into [raftRecipeUtilities]), one per line.
  static const List<List<int>> _lists = [
    [2665, 1518, 1789, 2935, 2741, 2045, 2050],
    [2665, 1789, 2951, 2787, 2700, 2706, 2477, 2677, 969, 2737, 2680],
    [2665, 1518, 1789, 2951, 2045, 2050, 2700, 2706, 2677, 969, 2737, 2680],
    [1518, 1802, 2045, 2050],
    [2665, 209, 1518, 1523, 2045],
    [2789],
    [1518, 2465, 2699],
    [2749, 961],
    [2749, 959],
    [2343, 1787, 2939, 2703, 999, 1009, 958],
    [209, 2789],
    [1518, 2045, 1583, 2067],
    [1518, 2045, 1583, 2514, 2067],
    [997, 2517],
    [1573, 2826, 2067, 2852],
    [1786, 2942, 2699, 961],
    [1786, 2939, 2699, 960],
    [1786, 2947, 2699, 958],
    [1786, 2938, 2699, 961],
    [2969, 2974, 2704, 952, 2628, 2642, 2677, 2680, 1573, 2818, 2067, 1568, 2848, 729, 201, 1026, 2993],
    [2665, 1789, 2951, 2465, 2700, 2677, 952, 2737, 2680],
    [2974, 2704, 952, 2677, 2680, 1573, 2818, 2067, 1568, 2848, 2023, 1796, 2950, 2741, 2045, 2050, 2626, 2641],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 21, 20],
  ];
}
