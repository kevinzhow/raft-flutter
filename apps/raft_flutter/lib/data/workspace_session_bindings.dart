import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';

import 'channel_revocation.dart';
import 'source_activity_unread_store.dart';
import 'workspace_domain_ports.dart';
import 'workspace_entity_directory.dart';
import 'workspace_message_windows.dart';

abstract interface class WorkspaceSessionEntries {
  WorkspaceSessionEntries? get sessionSource;
  Future<void> bootstrap();
  Future<void> selectServer(
    RaftRecord next, {
    VoidCallback? onHydrated,
    VoidCallback? onCacheMiss,
  });
  Future<void> recoverMembership({
    bool coalesce = false,
    bool quietErrors = false,
  });
  Future<void> revalidateServerDirectory();
  Future<void> refreshMessageSyncFlag();
  void applyMembershipRole(dynamic payload);
  void revokeServer(String id);
  Future<void> flushCache();
}

abstract interface class WorkspaceSessionChannels
    implements WorkspaceChannelDirectoryPort {
  ReadStateLedger get readState;
  NotificationPrefsSync get notificationPrefsSync;
  void assignChannels(List<RaftChannel> value);
  void assignDms(List<RaftChannel> value);
  void assignUnread(Map<String, int> value);
  void assignSidebarOrder(Map<String, dynamic> value);
  void resetDirectoryAndUnreadProjection();
  void resetRowAuthority();
  void removeChannelRows(String id);
  Future<void> refreshUnread();
  Future<void> loadSidebar();
  void channelRealtime(String name, dynamic payload);
  void consumeNotificationPrefs(dynamic payload);
  void consumeMessageDisplayPrefs(dynamic payload);
  void projectReadState(String id);
  void persistReadState();
}

abstract interface class WorkspaceSessionPresentation
    implements WorkspacePresentationReadPort, WorkspacePresentationWritePort {
  String get section;
  bool canVisitSection(String value);
  void setError(String? value);
}

abstract interface class WorkspaceSessionMessages {
  MessageLedger get ledger;
  MessageSync get messageSync;
  ThreadRepliesSync get threadRepliesSync;
  String? get replyIdentity;
  void assignReplyIdentity(String value);
  void clearReplySummaries();
  void resetHistoryLimits();
  void resetThreadProjection();
  void closeServerLoading();
  void resetNewer();
  void invalidateAllReplyAuthority();
  void invalidateAllChannelReplies();
  void invalidateChannelReplies(String id);
  int get channelGeneration;
  int get threadGeneration;
  String replyToken(String? id);
  String windowAuthority();
  MessageWindowRequest hydrationRequest({required bool Function() allowed});
  bool restoreCachedTail(
    String id,
    dynamic page,
    MessageWindowRequest request, {
    required String replyAuthority,
    required bool replace,
  });
  Future<void> selectChannel(
    RaftChannel next, {
    bool autoRead = true,
    bool navigate = true,
    bool retainContextUntilAccepted = false,
    bool preserveThread = false,
    VoidCallback? onDraftRestored,
  });
  void closeThread({bool navigate = true});
  Future<void> resumeHistory();
  Future<void> syncVisibleScopes({BigInt? through});
  void consumeThreadUpdate(Map<String, dynamic> payload);
  bool consumeMessageEvent(RaftEvent event);
  Future<void> resumeResponse(
    Map payload, {
    required VoidCallback refreshUnread,
  });
  void applyReadStateHint(Map fact);
  void acceptReactionViewer(dynamic payload, {required String serverId});
  ChannelRevocationPlan discoverRevocation(String id);
}

abstract interface class WorkspaceSessionDrafts {
  Future<void> restoreDraft(String id);
}

abstract interface class WorkspaceSessionEntities
    implements ActivityUnreadAuthority {
  WorkspaceEntityDirectory get entityDirectory;
  bool get ownsEntityDirectory;
}

abstract interface class WorkspaceSessionRevocations {
  Set<String> get revokedChannels;
  Set<String> get revokedServers;
}

abstract interface class WorkspacePrefetchPagesPort {
  String replyToken(String? id);
  Future<Map<String, dynamic>> readPrefetchPage(
    MessageWindowRequest request,
    String id,
  );
  Future<bool> recordPrefetchPage(
    MessageWindowRequest request,
    Map<String, dynamic> page,
  );
  void mergeThreadSummaries(String id, dynamic rows);
}
