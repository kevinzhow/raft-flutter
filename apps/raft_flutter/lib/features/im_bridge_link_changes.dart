// Web v1.71.2 useImBridgeLinkChanges (features/settings/im-bridges/
// useImBridgeLinkChanges.ts): a row's link changes through the channel
// endpoints. Enable and Try again send the same PUT again (idempotent; a
// waiting link retries its first enable). Disconnect, Pause and Resume always
// name the link the person saw, by binding id and epoch. Every answer is
// followed by a fresh read; a 409 im_bridge_link_changed is read again and
// said once, never retried by itself.

import 'package:flutter/foundation.dart';

import '../data/im_bridge_copy.dart';
import '../data/im_bridge_link_display.dart';
import '../data/im_bridges.dart';

enum ImBridgeLinkChange { enable, retry, pause, resume, disconnect }

class ImBridgeLinkChanges extends ChangeNotifier {
  ImBridgeLinkChanges(this.client);

  final ImBridgesApi client;

  final Set<String> busy = <String>{};
  ImBridgeLinkChangeNotice? notice;
  final Map<String, ImBridgeWaitingAnswer> waiting =
      <String, ImBridgeWaitingAnswer>{};
  int _latest = 0;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  /// Keeps what an Enable answered for a link still waiting, for its row.
  void remember(String channelId, ImBridgeChannelLinkResponse answer) {
    final answered = answer.link;
    final reason = answer.waitingReason;
    if (answer.outcome != 'waiting' ||
        reason == null ||
        reason == 'link_changed' ||
        answered == null) {
      return;
    }
    waiting[channelId] = (
      bindingId: answered.bindingId,
      bindingEpoch: answered.bindingEpoch,
      reason: reason,
    );
  }

  /// Runs [change] against [link], then `onSettled` reads fresh state
  /// (answers false when the read failed: the notice turns "unread").
  Future<ImBridgeChannelLinkResponse?> run(
    ImBridgeLinkChange change,
    ImBridgeLink link, {
    required Future<bool> Function() onSettled,
  }) async {
    final channelId = link.raftChannelId;
    final mine = ++_latest;
    busy.add(channelId);
    notice = null;
    _changed();
    ImBridgeLinkChangeNotice? said;
    ImBridgeChannelLinkResponse? answer;
    final seen = (bindingId: link.bindingId, bindingEpoch: link.bindingEpoch);
    try {
      answer = switch (change) {
        ImBridgeLinkChange.enable ||
        ImBridgeLinkChange.retry => await client.link(
          channelId,
          provider: link.provider,
          conversationId: link.remoteId,
        ),
        ImBridgeLinkChange.pause => await client.pause(channelId, seen),
        ImBridgeLinkChange.resume => await client.resume(channelId, seen),
        ImBridgeLinkChange.disconnect => await client.unlink(channelId, seen),
      };
      if ((change == ImBridgeLinkChange.enable ||
              change == ImBridgeLinkChange.retry) &&
          answer.waitingReason == 'link_changed' &&
          answer.link?.status != 'syncing') {
        said = const ImBridgeLinkChangedNotice();
      }
      if (answer.waitingReason != null) remember(channelId, answer);
    } catch (cause) {
      if (isImBridgeLinkChanged(cause)) {
        said = const ImBridgeLinkChangedNotice();
      } else if (isImBridgeConnectionRefusal(cause)) {
        said = ImBridgeLinkConnectionNotice(link.provider);
      } else {
        said = const ImBridgeLinkFailedNotice();
      }
    }
    final read = await onSettled();
    busy.remove(channelId);
    if (!read) {
      said = ImBridgeLinkUnreadNotice(
        changed: said is ImBridgeLinkChangedNotice,
      );
    }
    if (_latest == mine) {
      notice = said;
      _changed();
    }
    return answer;
  }

  void dismiss() {
    notice = null;
    _changed();
  }
}
