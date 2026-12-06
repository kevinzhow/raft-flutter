// A desktop notification body as a person reads it (Web
// serverNotificationStream.ts: extractQuoteReplyPreviewText over
// messageCardFallbackText). Cases from shared quoteReply.test.ts.
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/notification_body_text.dart';

void main() {
  test('a quote reply reads as its own text, else its excerpt', () {
    expect(
      notificationBodyText(
        '> Status page banner goes live at 9:00 PT\n> msg=c54e1234\n\n'
        "Can we move it to 8:30 so it's up before the flags flip?",
      ),
      "Can we move it to 8:30 so it's up before the flags flip?",
    );
    expect(
      notificationBodyText(
        '> Point A\n> msg=11111111\n\n> Point B\n> msg=22222222\n\nAgree with both.',
      ),
      'Agree with both.',
    );
    expect(
      notificationBodyText(
        '@Sage three quick answers:\n\n> First question\n> msg=54a733de\n\n'
        'Answer 1\n\n> Second question\n> msg=91c2b8aa\n\nAnswer 2',
      ),
      '@Sage three quick answers:\n\nAnswer 1\n\nAnswer 2',
    );
    expect(
      notificationBodyText(
        '> Status page banner goes live at 9:00 PT\n> msg=c54e1234',
      ),
      'Status page banner goes live at 9:00 PT',
    );
  });

  test('a ref cut short or collapsed onto one line is taken out', () {
    expect(
      notificationBodyText(
        '> Status page banner goes live at 9:00 PT\n> msg=c54e1…',
      ),
      'Status page banner goes live at 9:00 PT…',
    );
    expect(
      notificationBodyText(
        '> Status page banner goes live at 9:00 PT > msg=c54e1234 Can we move it to 8:30?',
      ),
      'Can we move it to 8:30?',
    );
    expect(
      notificationBodyText(
        '> Status page banner goes live at 9:00 PT > msg=c54e1…',
      ),
      'Status page banner goes live at 9:00 PT…',
    );
  });

  test('plain quotes, fenced code and prose stay as written', () {
    for (final text in [
      '> legacy plain quote\n\nMy reply',
      '```markdown\n> code quote\n> msg=54a733de\n```',
      'Check #general msg=54a733de when x > y',
      'Ada: ship it',
    ]) {
      expect(notificationBodyText(text), text);
    }
  });

  test('a card\'s acting buttons read as their labels only', () {
    expect(
      notificationBodyText(
        'Deploy?\n[Approve (disabled: Update Raft to use this button)] '
        '[Reject (disabled: Update Raft to use this button)]',
      ),
      'Deploy?\n[Approve] [Reject]',
    );
    expect(
      notificationBodyText('Deploy? Approve (disabled: Update Raft to…'),
      'Deploy? Approve…',
    );
  });
}
