// The word-level comparison of an app's agent text (Web 1.45
// packages/web/src/lib/wordDiff.ts), with the cases of its own test file
// packages/web/tests/wordDiff.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/word_diff.dart';

/// What a reader sees of the parts of [kinds]: the kept and removed ones are
/// the text before, the kept and added ones the text after.
String _join(List<WordDiffPart> parts, Set<WordDiffKind> kinds) => [
  for (final part in parts)
    if (kinds.contains(part.kind)) part.text,
].join();

List<WordDiffPart> _only(List<WordDiffPart> parts, WordDiffKind kind) => [
  for (final part in parts)
    if (part.kind == kind) part,
];

const _same = WordDiffKind.same,
    _added = WordDiffKind.added,
    _removed = WordDiffKind.removed;

/// `a0 a1 … a<count-1>`: [count] words, so `2 * count - 1` tokens.
String _words(String prefix, int count) =>
    [for (var index = 0; index < count; index++) '$prefix$index'].join(' ');

void main() {
  test('the same text is one kept part; empty is nothing', () {
    expect(wordDiff('Hands', 'Hands'), const [WordDiffPart(_same, 'Hands')]);
    expect(wordDiff('', ''), isEmpty);
  });

  test('whole words change, never letters inside a word', () {
    const before = 'Use it when someone asks for a review.';
    const after =
        'Use it when someone asks for a PR, or the CI result of a '
        'PR.';
    final parts = wordDiff(before, after);
    expect(_only(parts, _removed), const [WordDiffPart(_removed, 'review')]);
    expect(_only(parts, _added), const [
      WordDiffPart(_added, 'PR, or the CI result of a PR'),
    ]);
    expect(_join(parts, {_same, _removed}), before);
    expect(_join(parts, {_same, _added}), after);
  });

  test('Chinese and Japanese compare character by character', () {
    final parts = wordDiff('在 GitHub 上开 PR', '在 GitHub 上替 Agent 开 PR');
    expect(_join(parts, {_added}), '替 Agent ');
    expect(_join(parts, {_removed}), '');
  });

  test('from nothing, or to nothing, is all added or all removed', () {
    expect(wordDiff('', 'New text'), const [WordDiffPart(_added, 'New text')]);
    expect(wordDiff('Old text', ''), const [
      WordDiffPart(_removed, 'Old text'),
    ]);
  });

  test('texts too long to compare read as replaced', () {
    final before = _words('a', 600), after = _words('b', 600);
    expect(wordDiff(before, after), [
      WordDiffPart(_removed, before),
      WordDiffPart(_added, after),
    ]);
  });

  test('the cell cap is the only thing that stops the comparison', () {
    // 250 words are 499 tokens a side: 500 * 500 cells, the most allowed.
    final inside = wordDiff(_words('a', 250), _words('b', 250));
    expect((499 + 1) * (499 + 1), wordDiffMaxCells);
    expect(_only(inside, _same), isNotEmpty, reason: 'the spaces are kept');
    expect(_join(inside, {_same, _removed}), _words('a', 250));
    expect(_join(inside, {_same, _added}), _words('b', 250));
    // One word more each side is 501 tokens: 252004 cells, past the cap.
    final outside = wordDiff(_words('a', 251), _words('b', 251));
    expect(_only(outside, _same), isEmpty);
    expect(outside, [
      WordDiffPart(_removed, _words('a', 251)),
      WordDiffPart(_added, _words('b', 251)),
    ]);
  });
}
