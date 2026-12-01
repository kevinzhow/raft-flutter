import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import '../data/message_task_cache.dart';
import '../data/workspace_controller.dart';
import 'message_task_actions.dart' show TaskV2ConversationsFlag;
import 'private_route_guard.dart' show channelAuthorityReduced;
import 'task_v2_mode.dart';

enum MessageTaskPresence { accepted, provisional, reserved }

Map<String, dynamic>? provisionalMessageTask(RaftMessage message) {
  final json = message.json;
  final number = json['taskNumber'], status = json['taskStatus'];
  if (number is! int || !messageTaskStatuses.contains(status)) return null;
  final claimant = json['taskAssigneeName'];
  final projection = json['taskCurrentProjection'];
  final title = projection is Map ? projection['title'] : null;
  return {
    'id': message.id,
    'messageId': message.id,
    'channelId': json['channelId'],
    'taskNumber': number,
    'title': title is String ? title : message.content,
    'status': status,
    if (claimant is String) 'claimedByName': claimant,
  };
}

class MessageTaskProjection extends ChangeNotifier {
  MessageTaskProjection(this.w)
    : cache = MessageTaskCache.of(w.client),
      taskV2 = TaskV2ConversationsFlag.of(w) {
    w.addListener(changed);
    cache.addListener(cacheChanged);
    taskV2.addListener(cacheChanged);
    changed();
  }
  final WorkspaceController w;
  final MessageTaskCache cache;

  final TaskV2ConversationsFlag taskV2;
  String? scope;
  RaftChannel? channelRecord;
  bool ended = false;
  bool get permitted =>
      !ended &&
      w.client.user != null &&
      w.channel != null &&
      w.channel!.type != 'thread' &&
      w.channel!.json['readOnlyReason'] == null &&
      w.can('viewChannel', resource: w.channel);

  Map<String, Map<String, dynamic>> get byMessage =>
      permitted ? cache.tasks(w, w.channel!.id) ?? const {} : const {};

  bool get loaded => permitted && cache.tasks(w, w.channel!.id) != null;

  void changed() {
    if (ended) return;
    final channel = w.channel;
    final authority = channel == null
        ? null
        : messageTaskChannelAuthority(w, channel.id);
    final next = jsonEncode([
      messageTaskIdentity(w),
      channel?.id,
      authority,
      permitted,
    ]);
    if (scope == next) return;
    final prior = channelRecord;
    scope = next;
    channelRecord = channel;
    final sameChannel = prior != null && prior.id == channel?.id;
    if (channel != null &&
        channel.type != 'thread' &&
        (!permitted ||
            sameChannel && channelAuthorityReduced(prior.json, channel.json))) {
      cache.evict(channel.id);
    } else if (permitted &&
        sameChannel &&
        jsonEncode(prior.json) != jsonEncode(channel!.json)) {
      cache.markStale(channel.id);
    }
    revalidateIfStale();
    if (permitted) unawaited(taskV2.ensure());
    notifyListeners();
  }

  void cacheChanged() {
    if (ended) return;
    revalidateIfStale();
    notifyListeners();
  }

  void revalidateIfStale() {
    if (!permitted) return;
    final id = w.channel!.id;
    if (cache.needsRevalidation(w, id)) unawaited(cache.revalidate(w, id));
  }

  void refresh() {
    if (!permitted) return;
    unawaited(cache.revalidate(w, w.channel!.id));
  }

  Map<String, dynamic>? taskByNumber(int number) {
    for (final task in byMessage.values) {
      if (task['taskNumber'] == number) return task;
    }
    return null;
  }

  Map<String, Map<String, dynamic>>? _listedFrom;
  bool? _listedFlag;
  Map<String, List<Map<String, dynamic>>> _lists = const {};

  Map<String, List<Map<String, dynamic>>> get taskLists {
    final rows = byMessage, flag = taskV2.enabled;
    if (identical(rows, _listedFrom) && flag == _listedFlag) return _lists;
    final lists = <String, List<Map<String, dynamic>>>{};
    for (final task in rows.values) {
      final anchor = taskAnchorMessageId(task, flag);
      if (anchor != null) (lists[anchor] ??= []).add(task);
    }
    lists.removeWhere((_, list) => !flag && !list.any(isTaskV2Task));
    for (final list in lists.values) {
      list.sort(
        (a, b) => (a['taskNumber'] as int).compareTo(b['taskNumber'] as int),
      );
    }
    _listedFrom = rows;
    _listedFlag = flag;
    return _lists = lists;
  }

  List<Map<String, dynamic>>? taskListFor(RaftMessage message) =>
      owns(message) ? taskLists[message.id] : null;

  bool owns(RaftMessage message) =>
      permitted &&
      (message.channelId == w.channel!.id ||
          message.id == w.messageDomain.state.threadParent?.id);

  Map<String, dynamic>? taskFor(RaftMessage message) =>
      owns(message) ? byMessage[message.id] : null;

  ({MessageTaskPresence presence, Map<String, dynamic>? task})? presentFor(
    RaftMessage message,
  ) {
    if (!owns(message)) return null;
    final channelId = w.channel!.id;
    final tasks = cache.tasks(w, channelId);
    final loaded = tasks != null;
    final accepted = tasks?[message.id];
    if (accepted != null) {
      if (taskLists.containsKey(message.id)) return null;
      return (presence: MessageTaskPresence.accepted, task: accepted);
    }
    if (loaded && !cache.needsRevalidation(w, channelId)) return null;
    final json = message.json;
    final number = json['taskNumber'], status = json['taskStatus'];
    final provisional = provisionalMessageTask(message);
    if (provisional != null) {
      return (presence: MessageTaskPresence.provisional, task: provisional);
    }
    if (!loaded &&
        ((number is int && number > 0) ||
            messageTaskStatuses.contains(status))) {
      return (
        presence: MessageTaskPresence.reserved,
        task: number is int ? {'taskNumber': number} : null,
      );
    }
    return null;
  }

  @override
  void dispose() {
    ended = true;
    w.removeListener(changed);
    cache.removeListener(cacheChanged);
    taskV2.removeListener(cacheChanged);
    super.dispose();
  }
}
