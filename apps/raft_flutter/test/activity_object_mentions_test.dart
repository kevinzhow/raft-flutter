import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/activity_object_rows.dart';
import 'package:raft_ui/raft_ui.dart' show RaftInboxItem;

import 'list_detail_artifact_slot_test.dart' show artifactListFixture;
import 'support/artifact_fake_client.dart' show artifactId;

void main() {
  test('All only subtracts a known unread mention', () {
    const counts = ActivityObjectCounts(
      objectCount: 2,
      objectUnreadCount: 2,
      objectMentionUnreadCount: 1,
    );
    for (final mentioned in [false, true]) {
      final next = counts.afterRead({
        'unreadCount': 1,
        'hasMention': mentioned,
      }, 'all');
      expect(next.objectUnreadCount, 1);
      expect(next.objectMentionUnreadCount, mentioned ? 0 : 1);
    }
  });

  testWidgets(
    'Mentions after paging counts only unread Artifacts through Done',
    (t) async {
      final f = artifactListFixture();
      var read = false, paged = false;
      final done = <Object?>[];
      f.overrides['GET /announcements/active'] = (_) => {'announcements': []};
      f.overrides['POST /objects/activity/read'] = (r) {
        read = r.data['objectId'] == artifactId;
        return {'ok': true};
      };
      f.overrides['POST /objects/activity/done'] = (r) {
        done.add(r.data['objectId']);
        return {'ok': true};
      };
      f.overrides['GET /channels/inbox'] = (r) {
        final offset = r.queryParameters['offset'] as int? ?? 0;
        final limit = r.queryParameters['limit'] as int? ?? 50;
        final mentions = r.queryParameters['filter'] == 'mentions';
        if (mentions && offset > 0 && read) paged = true;
        final items = List.generate(51, (i) {
          final unread = i == 1 || i == 0 && !read;
          return {
            'kind': 'object',
            'objectKind': 'artifact',
            'objectId': i == 0 ? artifactId : 'art$i',
            'summary': {'title': 'Proposal $i', 'kind': 'markdown'},
            'lastActivityAt': DateTime.utc(
              2026,
              10,
              10,
              1,
              0,
              59 - i,
            ).toIso8601String(),
            'unreadCount': unread ? 1 : 0,
            // B got a new comment after its mention was read. Mentions
            // still lists it and counts its unread comment.
            'hasMention': i == 0 && unread,
            'isFollowing': i == 1,
            'doneFrontierSeq': '9',
          };
        });
        return {
          'items': items.skip(offset).take(limit).toList(),
          'hasMore': offset + limit < items.length,
          'totalCount': 0,
          'totalUnreadCount': 0,
          'objectCount': items.length,
          'objectUnreadCount': read ? 1 : 2,
          'objectMentionUnreadCount': read ? 1 : 2,
        };
      };
      await f.mount(t, 'light', 1440, uri: Uri.parse('/s/alpha/activity'));
      try {
        await t.tap(find.text('Filter').hitTestable().first);
        await f.flush(t);
        await t.tap(find.text('Mentions').hitTestable().last);
        await f.flush(t);
        final row = find.byKey(const ValueKey('activity-object-$artifactId'));

        String counts() {
          final line = t.widget<Text>(find.textContaining('in progress'));
          return line.data ?? line.textSpan!.toPlainText();
        }

        expect(counts(), '51 in progress · 2 unread');
        await t.tap(row);
        await f.flush(t);
        expect(read, isTrue);
        await t.tap(
          find.byKey(const ValueKey('artifact-viewer-close')).hitTestable(),
        );
        await f.flush(t);
        expect(t.widget<RaftInboxItem>(row).unread, isFalse);
        expect(counts(), '51 in progress · 1 unread');
        // The next page already counts the read while the object echo is late.
        final scroll = Scrollable.of(t.element(row)).position;
        scroll.jumpTo(scroll.maxScrollExtent);
        await f.flush(t);
        expect(paged, isTrue);
        scroll.jumpTo(0);
        await f.flush(t);
        expect(counts(), '51 in progress · 1 unread');
        Future<void> markDone(Finder item) async {
          await t.tapAt(
            t.getCenter(item),
            kind: PointerDeviceKind.mouse,
            buttons: kSecondaryMouseButton,
          );
          await f.flush(t);
          await t.tap(
            find.byKey(const ValueKey('activity-menu-done')).hitTestable(),
          );
          await f.flush(t);
          await t.pump(const Duration(seconds: 8));
          await f.flush(t);
        }

        await markDone(row);
        expect(done, [artifactId]);
        expect(row, findsNothing);
        final other = find.byKey(const ValueKey('activity-object-art1'));
        expect(t.widget<RaftInboxItem>(other).unread, isTrue);
        expect(counts(), '50 in progress · 1 unread');
        await markDone(other);
        expect(done, [artifactId, 'art1']);
        expect(other, findsNothing);
        expect(counts(), '49 in progress · 0 unread');
      } finally {
        await f.close(t);
      }
    },
  );
}
