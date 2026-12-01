import 'client.dart' show RaftApiException;
import 'wire_helpers.dart';

class HiddenHistoryMessage {
  const HiddenHistoryMessage({
    required this.id,
    required this.senderType,
    required this.senderId,
    required this.createdAt,
    this.senderName,
    this.senderAvatarUrl,
    this.preview,
  });
  final String id, senderType, senderId, createdAt;
  final String? senderName, senderAvatarUrl, preview;
  static const _senderTypes = {'user', 'agent', 'external_projection'};

  static HiddenHistoryMessage? read(Object? value) {
    if (value is! Map) return null;
    final id = str(value['id']), senderId = str(value['senderId']);
    final createdAt = str(value['createdAt']);
    final type = oneOf(value['senderType'], _senderTypes);
    if (id == null || senderId == null || createdAt == null || type == null) {
      return null;
    }
    return HiddenHistoryMessage(
      id: id,
      senderType: type,
      senderId: senderId,
      createdAt: createdAt,
      senderName: str(value['senderName']),
      senderAvatarUrl: str(value['senderAvatarUrl']),
      preview: str(value['preview']),
    );
  }

  static List<HiddenHistoryMessage> readList(Object? value) =>
      parseList(value, read);
}

class HiddenHistory {
  const HiddenHistory({
    required this.hiddenCount,
    required this.hiddenCountCapped,
    required this.parentHidden,
    required this.latest,
  });
  final int hiddenCount;
  final bool hiddenCountCapped, parentHidden;
  final List<HiddenHistoryMessage> latest;

  static HiddenHistory? read(Object? value) {
    if (value is! Map) return null;
    final count = value['hiddenCount'];
    if (count is! num || !count.isFinite || count < 0) return null;
    return HiddenHistory(
      hiddenCount: count.toInt(),
      hiddenCountCapped: value['hiddenCountCapped'] == true,
      parentHidden: value['parentHidden'] == true,
      latest: HiddenHistoryMessage.readList(value['latest']),
    );
  }
}

class HiddenTarget {
  const HiddenTarget({
    required this.target,
    required this.before,
    required this.after,
    this.sequence,
    this.threadCounts,
    this.replies,
  });
  final HiddenHistoryMessage target;
  final BigInt? sequence;
  final List<HiddenHistoryMessage> before, after;
  final HiddenThreadCounts? threadCounts;
  final HiddenTargetReplies? replies;

  static HiddenTarget? fromError(Object error) =>
      error is RaftApiException &&
          error.status == 404 &&
          error.code == 'history_limited'
      ? read(error.details['hiddenTarget'])
      : null;

  static HiddenTarget? read(Object? value) {
    if (value is! Map) return null;
    final target = HiddenHistoryMessage.read(value['target']);
    final raw = value['target'], seq = raw is Map ? raw['seq'] : null;
    if (target == null || seq is! num || !seq.isFinite) return null;
    final replies = value['replies'];
    final latest = replies is Map
        ? HiddenHistoryMessage.read(replies['latest'])
        : null;
    final count = replies is Map ? replies['count'] : null;
    return HiddenTarget(
      target: target,
      sequence: BigInt.from(seq),
      before: HiddenHistoryMessage.readList(value['before']),
      after: HiddenHistoryMessage.readList(value['after']),
      threadCounts: HiddenThreadCounts.read(value['thread']),
      replies: count is num && count > 0 && latest != null
          ? HiddenTargetReplies(count.toInt(), latest)
          : null,
    );
  }
}

class HiddenThreadCounts {
  const HiddenThreadCounts(this.count, this.capped, this.parentHidden);
  final int count;
  final bool capped, parentHidden;

  static HiddenThreadCounts? read(Object? value) {
    if (value is! Map) return null;
    final count = value['hiddenReplyCount'];
    if (count is! num || count < 0) return null;
    return HiddenThreadCounts(
      count.toInt(),
      value['hiddenReplyCountCapped'] == true,
      value['parentHidden'] == true,
    );
  }
}

class HiddenTargetReplies {
  const HiddenTargetReplies(this.count, this.latest);
  final int count;
  final HiddenHistoryMessage latest;
}

class HiddenHistoryStore {
  final Map<String, HiddenHistory> _byChannel = {};
  final Map<String, HiddenTarget> _targets = {};
  HiddenHistory? of(String? channelId) => _byChannel[channelId];
  HiddenTarget? targetOf(String? channelId) => _targets[channelId];

  void recordPage(String channelId, Map page) {
    if (page['historyLimited'] != true) {
      _byChannel.remove(channelId);
      return;
    }
    if (HiddenHistory.read(page['hiddenHistory']) case final hidden?) {
      _byChannel[channelId] = hidden;
    }
  }

  void recordTarget(String channelId, HiddenTarget target) =>
      _targets[channelId] = target;
  void clearTarget(String channelId) => _targets.remove(channelId);
  void clear() {
    _byChannel.clear();
    _targets.clear();
  }
}
