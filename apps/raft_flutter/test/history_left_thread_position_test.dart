// #396: the disk save for the conversation a view is leaving.
//
// `saveLeftTimelineReadingAnchor` exists because the workspace has already
// moved to the next conversation by the time the view hears about the change,
// so it names the conversation being left. `MessageHistoryPositions.save` then
// throws that name away for a thread: it decides whether `id` is a thread by
// `id == w.state.threadChannelId`, which is exactly the fact that has already
// moved. The scope it builds for the thread being left is therefore a channel
// scope whose parent is the thread's own id, no channel resolves under that
// id, and the write is dropped without a word.
//
// Both halves are tested, because they disagree about the same missing write:
// a reader who read a thread to its latest end must have their saved position
// cleared, and a reader who was reading in the middle of it must have their
// row saved. A fix that resolves the wrong scope can pass neither.
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:raft_flutter/data/message_history.dart';
import 'package:raft_flutter/data/message_history_pages.dart';
import 'package:raft_flutter/data/message_history_positions.dart';
import 'package:raft_flutter/data/reading_positions.dart';
import 'package:raft_flutter/platform/workspace_cache.dart';

import 'history_capacity_test.dart' as fixture;
import 'history_memory_test.dart' show HistoryClient, receiver;

/// A receiver on a real file, with `chat` selected and its `thread` open and
/// paged back far enough to hold history.
Future<
  ({
    DriftWorkspaceCache cache,
    HistoryClient client,
    dynamic w,
    MessageHistoryScope scope,
  })
>
_openThread() async {
  final dir = await Directory.systemTemp.createTemp('raft-left-thread-');
  addTearDown(() => dir.delete(recursive: true));
  final cache = DriftWorkspaceCache(
    NativeDatabase(File('${dir.path}/workspace.sqlite')),
  );
  final client = HistoryClient();
  final w = receiver(client, cache);
  addTearDown(() async {
    await w.flushCache();
    w.dispose();
    await client.arrivals.close();
    await cache.close();
  });
  await w.selectChannel(w.channels.single, autoRead: false);
  await w.openThreadIdentity(
    parentChannelId: 'chat',
    parentMessageId: 'chat-1000',
    initialThreadChannelId: 'thread',
    navigate: false,
  );
  for (var n = 0; n < 19; n++) {
    await w.messageDomain.older(thread: true);
  }
  // The thread's own scope, as the restore path builds it.
  final scope = MessageHistoryPages.scope(
    w,
    'thread',
    parent: 'chat',
    parentMessage: 'chat-1000',
  )!;
  return (cache: cache, client: client, w: w, scope: scope);
}

void main() {
  test(
    'leaving a thread at its latest end clears its saved position',
    () async {
      final rig = await _openThread();
      final (cache, w, scope) = (rig.cache, rig.w, rig.scope);

      // The reader was in the middle of the thread earlier, so a position is on
      // disk to be cleared.
      w.messageDomain.saveReadingAnchor(
        'thread',
        ReadingAnchor('thread-200', -8),
      );
      await w.flushCache();
      expect(
        (await cache.messageHistory.readPosition(scope))!.messageId,
        'thread-200',
        reason: 'the reader had a saved position in the thread',
      );

      // They read the thread to its latest end and leave it. The workspace has
      // already moved on, which is why the leave path names the thread itself.
      w.closeThread(navigate: false);
      expect(w.messageDomain.state.threadChannelId, isNull);
      MessageHistoryPositions.save(w, 'thread', null);
      await w.flushCache();

      expect(
        await cache.messageHistory.readPosition(scope),
        isNull,
        reason:
            'a reader who left a thread at its latest end must not be '
            'returned to the row they were reading before',
      );
    },
  );

  test('leaving a thread in the middle saves the row being read', () async {
    final rig = await _openThread();
    final (cache, w, scope) = (rig.cache, rig.w, rig.scope);

    // They are reading in the middle of the thread and leave it there.
    w.closeThread(navigate: false);
    expect(w.messageDomain.state.threadChannelId, isNull);
    MessageHistoryPositions.save(
      w,
      'thread',
      ReadingAnchor(
        w.messageDomain.messageKey(
          w.messageWindows
              .rows('thread')
              .firstWhere((row) => row.id == 'thread-200'),
        ),
        -8,
      ),
    );
    await w.flushCache();

    expect(
      (await cache.messageHistory.readPosition(scope))?.messageId,
      'thread-200',
      reason: 'the reader comes back to the row they were reading',
    );
  });
}
