// GENERATED from raft-ui 0.119.1 — do not edit. Regenerate with `tool/recipes/run`. Recipe `filePreview`.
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

/// raft-ui recipe `filePreview` (`dist/components/file-preview/file-preview.recipe.mjs`, index.mjs:17839).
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
    [2672, 1522, 1793, 2942, 2748, 2049, 2054],
    [2672, 1793, 2958, 2794, 2707, 2713, 2481, 2684, 973, 2744, 2687],
    [2672, 1522, 1793, 2958, 2049, 2054, 2707, 2713, 2684, 973, 2744, 2687],
    [1522, 1806, 2049, 2054],
    [2672, 210, 1522, 1527, 2049],
    [2796],
    [1522, 2469, 2706],
    [2756, 965],
    [2756, 963],
    [2347, 1791, 2946, 2710, 1003, 1013, 962],
    [210, 2796],
    [1522, 2049, 1587, 2071],
    [1522, 2049, 1587, 2518, 2071],
    [1001, 2521],
    [1577, 2833, 2071, 2859],
    [1790, 2949, 2706, 965],
    [1790, 2946, 2706, 964],
    [1790, 2954, 2706, 962],
    [1790, 2945, 2706, 965],
    [2976, 2981, 2711, 956, 2635, 2649, 2684, 2687, 1577, 2825, 2071, 1572, 2855, 733, 202, 1030, 3000],
    [2672, 1793, 2958, 2469, 2707, 2684, 956, 2744, 2687],
    [2981, 2711, 956, 2684, 2687, 1577, 2825, 2071, 1572, 2855, 2027, 1800, 2957, 2748, 2049, 2054, 2633, 2648],
  ];

  /// Per combination (mixed radix over [axes]): class list per slot.
  static const List<List<int>> _combos = [
    [0, 1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20],
    [0, 1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 21, 20],
  ];
}
