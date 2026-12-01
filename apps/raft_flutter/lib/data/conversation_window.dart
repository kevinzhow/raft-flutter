import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

typedef ConversationWindowScope = ({String channelId, String? parentMessageId});

enum MessageContextLoadError { notFound, beyondHistory }

@immutable
class ConversationWindowSnapshot {
  ConversationWindowSnapshot({
    this.channelId,
    List<RaftMessage> rows = const [],
    List<RaftMessage>? timeline,
    this.parent,
    this.loading = false,
    this.loadingOlder = false,
    this.parentLoading = false,
    this.resolving = false,
    this.hasMore = false,
    this.hasNewer = false,
    this.historyLimited = false,
    this.highlightedMessageId,
    this.error,
    this.contextLoadError,
    this.retired = false,
  }) : rows = List.unmodifiable(rows),
       timeline = List.unmodifiable(timeline ?? rows);

  final String? channelId, highlightedMessageId, error;
  final List<RaftMessage> rows, timeline;
  final RaftMessage? parent;
  final bool loading, loadingOlder, parentLoading, resolving;
  final bool hasMore, hasNewer, historyLimited, retired;
  final MessageContextLoadError? contextLoadError;

  Object get _metadata => (
    channelId,
    highlightedMessageId,
    error,
    loading,
    loadingOlder,
    parentLoading,
    resolving,
    hasMore,
    hasNewer,
    historyLimited,
    contextLoadError,
    retired,
  );
  bool samePresentation(ConversationWindowSnapshot other) =>
      _metadata == other._metadata &&
      identical(parent, other.parent) &&
      listEquals(rows, other.rows) &&
      listEquals(timeline, other.timeline);
}

abstract class ConversationWindow {
  ConversationWindowScope get scope;
  ConversationWindowSnapshot get snapshot;
  Listenable get changes;

  bool get visible;
  String? get channelId => snapshot.channelId;
  List<RaftMessage> get rows => snapshot.rows;
  List<RaftMessage> get timeline => snapshot.timeline;
  RaftMessage? get parent => snapshot.parent;
  bool get loading => snapshot.loading;
  bool get loadingOlder => snapshot.loadingOlder;
  bool get parentLoading => snapshot.parentLoading;
  bool get resolving => snapshot.resolving;
  bool get hasMore => snapshot.hasMore;
  bool get hasNewer => snapshot.hasNewer;
  bool get historyLimited => snapshot.historyLimited;
  bool get retired => snapshot.retired;
  String? get highlightedMessageId => snapshot.highlightedMessageId;
  String? get error => snapshot.error;
  MessageContextLoadError? get contextLoadError => snapshot.contextLoadError;
}
