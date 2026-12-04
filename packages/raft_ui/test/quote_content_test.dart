import 'package:flutter_test/flutter_test.dart';
import 'package:raft_ui/quote_content.dart';

const _first = RaftQuoteReference(
  '1234ABCD-0000-4000-8000-000000000001',
  'First excerpt',
);
const _second = RaftQuoteReference('8765dcba', 'Second excerpt');
const _wire =
    'Intro\n\n> First excerpt\n> msg=1234abcd\n\n'
    'Middle\n\n> Second excerpt\n> msg=8765dcba\n\nTail';

void main() {
  group('quote drafts', () {
    test('inserts at two carets and restores the same wire order', () {
      final plain = RaftQuoteDraft.text('Intro Middle Tail');
      final first = plain.insertQuote(_first, partIndex: 0, offset: 6);
      expect(first.status, RaftQuoteInsertion.inserted);
      expect(first.partIndex, 2);
      expect(first.offset, 0);

      final second = first.draft.insertQuote(
        _second,
        partIndex: first.partIndex,
        offset: 7,
      );
      expect(second.status, RaftQuoteInsertion.inserted);
      expect(second.partIndex, 4);
      expect(second.offset, 0);
      expect(second.draft.serialize(), _wire);
      expect(plain.serialize(), 'Intro Middle Tail');

      final restored = RaftQuoteDraft.parse(_wire);
      expect(restored.serialize(), _wire);
      expect(restored.parts.whereType<RaftQuoteText>().map((p) => p.text), [
        'Intro',
        'Middle',
        'Tail',
      ]);
      expect(
        restored.parts.whereType<RaftQuoteReference>().map((p) => p.messageId),
        ['1234abcd', '8765dcba'],
      );
      expect(restored.hasReplyText, isTrue);
    });

    test('a quote has an editable reply slot but is not reply text', () {
      final draft = RaftQuoteDraft.parse('> First excerpt\n> msg=1234abcd');
      expect(draft.quoteCount, 1);
      expect(draft.hasReplyText, isFalse);
      expect((draft.parts.last as RaftQuoteText).text, isEmpty);
      expect(draft.replaceText(1, '\t ').hasReplyText, isFalse);
      expect(
        draft.replaceText(1, '  Reply  ').serialize(),
        '> First excerpt\n> msg=1234abcd\n\nReply',
      );
    });

    test('deduplicates the normalized excerpt for the same short ID', () {
      final draft = RaftQuoteDraft.text('').insertQuote(_first).draft;
      final duplicate = draft.insertQuote(
        const RaftQuoteReference('1234abcd', ' first\n   EXCERPT '),
      );
      expect(duplicate.status, RaftQuoteInsertion.duplicate);
      expect(duplicate.partIndex, 0);
      expect(duplicate.draft, same(draft));
      expect(
        draft
            .insertQuote(
              const RaftQuoteReference('1234abcd', 'Another excerpt'),
            )
            .draft
            .quoteCount,
        2,
      );
      expect(raftQuoteShortId(_first.messageId), '1234abcd');
      expect(raftQuoteShortId('1234abcd-extra'), isNull);
      expect(raftQuoteShortId('optimistic-1234abcd'), isNull);
    });

    test('allows ten quotes and rejects an additional insertion', () {
      var draft = RaftQuoteDraft.text('');
      for (var i = 0; i < RaftQuoteDraft.maxQuotes; i++) {
        final id = i.toRadixString(16).padLeft(8, '0');
        draft = draft.insertQuote(RaftQuoteReference(id, 'Excerpt $i')).draft;
      }
      expect(draft.quoteCount, 10);
      final result = draft.insertQuote(_first);
      expect(result.status, RaftQuoteInsertion.limit);
      expect(result.draft, same(draft));
      expect(result.partIndex, draft.parts.length - 1);
      expect(RaftQuoteDraft.parse(draft.serialize()).quoteCount, 10);
    });

    test('removes a quote and returns the caret to the joined text seam', () {
      final draft = RaftQuoteDraft.parse(_wire);
      final removed = draft.removeQuote(1);
      expect(removed.partIndex, 0);
      expect(removed.offset, 'Intro'.length);
      expect(
        removed.draft.serialize(),
        'Intro\nMiddle\n\n> Second excerpt\n> msg=8765dcba\n\nTail',
      );
      expect(
        removed.draft.removeQuote(1).draft.serialize(),
        'Intro\nMiddle\nTail',
      );

      final stacked = RaftQuoteDraft.parse(
        '> Before\n> msg=1234abcd\n\n> After\n> msg=8765dcba',
      );
      final remaining = stacked.removeQuote(0);
      expect(remaining.partIndex, 1);
      expect(remaining.offset, 0);
      expect(remaining.draft.serialize(), '> After\n> msg=8765dcba');
    });

    test('never splits a UTF-16 surrogate pair at an arbitrary caret', () {
      final inserted = RaftQuoteDraft.text('a🙂b')
          .insertQuote(_first, offset: 2);
      expect(
        inserted.draft.serialize(),
        'a\n\n> First excerpt\n> msg=1234abcd\n\n🙂b',
      );
    });
  });

  group('shared quote parsing', () {
    test('keeps legacy, fenced, and malformed drafts intact', () {
      const plain =
          '\n> plain quote\r\n\r\n'
          '> msg=1234abcd\r\n\r\n'
          '> #channel msg=8765dcba\r\n\r\n'
          '````markdown\r\n```\r\n> code\r\n> msg=1234abcd\r\n````\r\n '
          '> invalid\r\n> msg=nope\r\n\r\n';
      final draft = RaftQuoteDraft.parse(plain);
      expect(draft.quoteCount, 0);
      expect(draft.serialize(), plain);
      expect(inlineQuoteFallbackMarkdown(plain), plain);
    });

    test('preserves the receive fallback around real and fenced quotes', () {
      const wire =
          'Intro\r\n\r\n>  First  \r\n>\r\n> msg=1234abcd-0000-4000-8000-000000000001\r\n\r\n'
          '~~~md\r\n> literal\r\n> msg=8765dcba\r\n~~~';
      expect(
        inlineQuoteFallbackMarkdown(wire),
        'Intro\n\n>  First  \n\n~~~md\n> literal\n> msg=8765dcba\n~~~',
      );
      expect(
        RaftQuoteDraft.parse(wire).serialize(),
        'Intro\n\n> First\n> msg=1234abcd\n\n~~~md\n> literal\n> msg=8765dcba\n~~~',
      );
    });

    test('whole-message excerpts skip ancestral quotes and use Web limits', () {
      expect(
        raftWholeMessageQuoteExcerpt(
          '> Ancestor\n> msg=1234abcd\n\n A\treply\u0085later',
        ),
        (excerpt: 'A reply…', truncated: true),
      );
      expect(raftWholeMessageQuoteExcerpt('${'a' * 119}🙂more'), (
        excerpt: '${'a' * 119}…',
        truncated: true,
      ));
      expect(raftWholeMessageQuoteExcerpt(' Only a line '), (
        excerpt: 'Only a line',
        truncated: false,
      ));
      expect(raftWholeMessageQuoteExcerpt('  \n   '), (
        excerpt: '',
        truncated: false,
      ));
    });
  });

  test('retry preserves adjacent quote IDs and ordinary draft joining', () {
    const failed = '> First excerpt\n> msg=1234abcd';
    const current = '> Second excerpt\n> msg=8765dcba\n\nNew reply';
    final merged = raftMergeFailedQuoteDraft(failed, current);
    expect(merged, '$failed\n\n$current');
    expect(
      RaftQuoteDraft.parse(merged).parts
          .whereType<RaftQuoteReference>()
          .map((part) => part.messageId),
      ['1234abcd', '8765dcba'],
    );
    expect(
      raftMergeFailedQuoteDraft('$failed\r\n', '\r\n$current'),
      '$failed\r\n\r\n$current',
    );
    expect(raftMergeFailedQuoteDraft('old ', ' new'), 'old \n new');
    expect(raftMergeFailedQuoteDraft('old\n', 'new'), 'old\nnew');
  });
}
