// A word-level comparison of two short texts (an app's agent text before and
// after an update), ported from Web 1.45 packages/web/src/lib/wordDiff.ts: the
// words kept, added and removed, in reading order. Words are runs of letters
// and digits; Han, Hiragana and Katakana count one character each (they have
// no spaces between words); every other character, spaces and punctuation
// included, is its own token. The longest common subsequence decides what is
// kept; a pair too long to compare in a few hundred thousand steps reads as
// the whole text replaced.
import 'dart:typed_data';

/// What a word-level comparison says about one run of text.
enum WordDiffKind {
  /// In both texts.
  same,

  /// Only in the text after the update.
  added,

  /// Only in the text before it.
  removed,
}

/// One run of text a comparison kept, added or removed. Neighbouring runs of
/// the same kind are one part, so a reader sees whole phrases.
class WordDiffPart {
  const WordDiffPart(this.kind, this.text);

  final WordDiffKind kind;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is WordDiffPart && other.kind == kind && other.text == text;

  @override
  int get hashCode => Object.hash(kind, text);

  @override
  String toString() => '${kind.name}(${text.replaceAll('\n', r'\n')})';
}

/// One token: a CJK character, a run of letters, digits and marks, a run of
/// whitespace, or any other single character (`TOKEN` in wordDiff.ts).
final _token = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]'
  r'|[\p{L}\p{N}\p{M}_]+'
  r'|\s+'
  r'|.',
  unicode: true,
  dotAll: true,
);

/// The most cells the comparison table may have; past it the texts read as
/// replaced (`MAX_CELLS`).
const wordDiffMaxCells = 250000;

List<String> _tokens(String text) => [
  for (final match in _token.allMatches(text)) match[0]!,
];

void _push(List<WordDiffPart> parts, WordDiffKind kind, String text) {
  final last = parts.isEmpty ? null : parts.last;
  if (last != null && last.kind == kind) {
    parts[parts.length - 1] = WordDiffPart(kind, last.text + text);
  } else {
    parts.add(WordDiffPart(kind, text));
  }
}

/// [before] and [after] word by word. Reading the kept and removed parts gives
/// [before] back; reading the kept and added ones gives [after].
List<WordDiffPart> wordDiff(String before, String after) {
  if (before == after) {
    return before.isEmpty
        ? const []
        : [WordDiffPart(WordDiffKind.same, before)];
  }
  final a = _tokens(before), b = _tokens(after);
  final parts = <WordDiffPart>[];
  if ((a.length + 1) * (b.length + 1) > wordDiffMaxCells) {
    if (before.isNotEmpty) {
      parts.add(WordDiffPart(WordDiffKind.removed, before));
    }
    if (after.isNotEmpty) parts.add(WordDiffPart(WordDiffKind.added, after));
    return parts;
  }
  // lcs[i * width + j]: the longest common subsequence of a[i..] and b[j..].
  final width = b.length + 1;
  final lcs = Uint32List((a.length + 1) * width);
  for (var i = a.length - 1; i >= 0; i -= 1) {
    for (var j = b.length - 1; j >= 0; j -= 1) {
      final keep = lcs[(i + 1) * width + j + 1] + 1;
      final drop = lcs[(i + 1) * width + j], skip = lcs[i * width + j + 1];
      lcs[i * width + j] = a[i] == b[j] ? keep : (drop > skip ? drop : skip);
    }
  }
  var i = 0, j = 0;
  while (i < a.length && j < b.length) {
    if (a[i] == b[j]) {
      _push(parts, WordDiffKind.same, a[i]);
      i += 1;
      j += 1;
    } else if (lcs[(i + 1) * width + j] >= lcs[i * width + j + 1]) {
      _push(parts, WordDiffKind.removed, a[i]);
      i += 1;
    } else {
      _push(parts, WordDiffKind.added, b[j]);
      j += 1;
    }
  }
  for (; i < a.length; i += 1) {
    _push(parts, WordDiffKind.removed, a[i]);
  }
  for (; j < b.length; j += 1) {
    _push(parts, WordDiffKind.added, b[j]);
  }
  return parts;
}
