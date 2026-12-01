import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart' show RaftChannel;

import '../data/thread_unread_by_parent.dart';
import '../data/workspace_controller.dart';
import 'marked_unread_sync.dart';

class SidebarThreadUnread extends ChangeNotifier {
  SidebarThreadUnread._(this.w) {
    w.followedThreads.addListener(_threadsChanged);
    w.services.disposeWithSession(dispose);
    MarkedUnreadSync.of(w);
    _ensureThreads();
    _byParent = groupThreadUnreadByParent(w.followedThreads.threads);
  }
  static final _owners = Expando<SidebarThreadUnread>();
  static SidebarThreadUnread of(WorkspaceController w) =>
      _owners[w] ??= SidebarThreadUnread._(w);

  final WorkspaceController w;
  Map<String, ParentThreadUnread> _byParent = const {};
  bool _disposed = false;

  ParentThreadUnread forChannel(String channelId, {required bool joined}) =>
      joined
      ? _byParent[channelId] ?? ParentThreadUnread.none
      : ParentThreadUnread.none;

  bool get readsConversation => true;

  void _threadsChanged() {
    final next = groupThreadUnreadByParent(w.followedThreads.threads);
    if (mapEquals(next, _byParent)) return;
    _byParent = next;
    _changed();
  }

  void _changed() {
    if (_disposed) return;
    _ensureThreads();
    if (!w.services.isDisposed()) w.notifyListeners();
    notifyListeners();
  }

  void _ensureThreads() => w.followedThreads.ensure();

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    w.followedThreads.removeListener(_threadsChanged);
    super.dispose();
  }
}

typedef SidebarRowReadState = ({
  int unread,
  bool mention,
  bool quietNew,
  bool marked,
  ParentThreadUnread threads,
});

abstract final class SidebarRowReads {
  static SidebarRowReadState of(WorkspaceController w, RaftChannel c) {
    final reads = w.conversationReads;
    final threads = SidebarThreadUnread.of(w)
        .forChannel(c.id, joined: c.joined);
    final unread = reads.unread[c.id] ?? 0;
    return (
      unread: unread,
      mention:
          c.type != 'dm' &&
          (reads.mentions.contains(c.id) && unread > 0 || threads.hasMention),
      quietNew: reads.newFlags.contains(c.id),
      marked: reads.marks.contains(c.id),
      threads: threads,
    );
  }
}
