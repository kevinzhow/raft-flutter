import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_sync/raft_sync.dart';
import 'package:raft_flutter/data/raft_location.dart';
import 'package:raft_flutter/data/thread_search.dart';
import 'package:raft_flutter/data/user_activity.dart';

abstract interface class WorkspaceTransportPort {
  RaftClient get client;
  Future<dynamic> query(String path, {Map<String, dynamic>? query});
  Future<dynamic> sharedQuery(String path, {Map<String, dynamic>? query});
  Future<dynamic> command(String method, String path, {dynamic data});
}

abstract interface class WorkspaceDevicePort {
  bool get writable;
  Future<dynamic> read(String kind, String id, {String? server});
  Future<void> save(
    String kind,
    String id,
    dynamic value, {
    String? server,
    bool requiredSuccess = false,
  });
}

abstract interface class WorkspaceChannelDirectoryPort {
  List<RaftChannel> get channels;
  List<RaftChannel> get dms;
  RaftChannel? channelById(String id);
  Future<void> refreshChannels({bool quietErrors = false});
  Future<void> refreshChannel(String id);
  void recordRowWrite(String id);
  void putRow(RaftChannel row);
}

abstract interface class WorkspacePresentationReadPort {
  bool get loading;
  RaftChannel? get channel;
  RaftLocation get location;
  int get navigationRevision;
  String get navigationAuthority;
  bool get foreground;
  bool get mobileNavigation;
  bool get presentationActive;
  bool get mainPresented;
  bool get threadPresented;
  bool get chatTabPresented;
  bool get borrowed;
  String? get presentationAuthority;
  String? get sourceNavigationAuthority;
}

abstract interface class WorkspacePresentationWritePort {
  void setSelectedChannel(RaftChannel? channel);
  void patchSelectedChannel(RaftChannel Function(RaftChannel) patch);
  void assignError(String? value);
  void assignSection(String section);
  void assignUnboundSection(String section);
  void assignLoading(bool value);
  void assignMissingConversationChannelId(String? id);
}

abstract interface class WorkspacePresentationCommandsPort {
  void setError(String? value);
  void setSection(String section);
}

abstract interface class WorkspaceMessageRowsPort {
  BigInt get watermark;
  int get generation;
  List<Map<String, dynamic>> rows(String channelId);
  Map<String, dynamic>? message(String channelId, String messageId);
  Set<String>? visibleIds(String channelId);
  bool isContext(String channelId);
  bool isDiskOnly(String? channelId);
  bool contextHasNewer(String? channelId);
  bool hasAcceptedWindow(String channelId);
}

abstract interface class WorkspaceWindowFactsPort {
  int windowGeneration(bool thread);
  bool get hasNewer;
  bool get channelLoading;
  String? get threadChannelId;
  String? get threadParentChannelId;
  String? get threadParentMessageId;
  WorkspaceThreadIdentity? get threadIdentity;
  RaftMessage? get threadParent;
  Object historyTicket(String channelId);
}

abstract interface class WorkspaceReactionWritePort {
  bool setMessageReactions(
    String channelId,
    String messageId,
    List<Map<String, dynamic>> reactions,
  );
}

abstract interface class WorkspaceConversationCommandsPort {
  Future<void> selectChannel(
    RaftChannel next, {
    bool autoRead = true,
    bool navigate = true,
    bool retainContextUntilAccepted = false,
    bool preserveThread = false,
    VoidCallback? onDraftRestored,
  });
  Future<void> jumpToMessage(
    String channelId,
    String? messageId, {
    bool navigate = true,
    bool replaceEntry = false,
  });
  Future<void> openThread(
    RaftMessage parent, {
    String? focusedMessageId,
    bool navigate = true,
  });
  Future<void> openThreadIdentity({
    required String parentChannelId,
    required String parentMessageId,
    String? focusedMessageId,
    String? initialThreadChannelId,
    bool navigate = true,
  });
  void closeThread({bool navigate = true});
  void closeDeniedThread(String parentChannelId);
  void adoptAccessibleSelection(Set<String> accessible);
  Future<void> returnToLatest({bool navigate = true, bool thread = false});
}

abstract interface class WorkspaceThreadCreationPort {
  Future<String?> ensureThread();
}

abstract interface class WorkspaceReadStatePort {
  ReadStateLedger get localReadState;
  ReadStateLedger get effectiveReadState;
  Map<String, int> get unread;
  Set<String> get mentions;
  Map<String, int> get readPosts;
  RaftTimelineBottoms get scrolledAway;
}

abstract interface class WorkspaceReadCommandsPort {
  Future<void> markRead(String id);
  Future<void> refreshUnread();
  bool acceptReadAllAck(
    String scopeId,
    dynamic receipt, {
    required String serverId,
    required String principalId,
  });

  int beginOpenRead(String id, {required bool optimistic});

  void reconcileOpenRead(
    String id,
    int readPostsBefore, {
    required bool optimistic,
  });
}

abstract interface class WorkspaceSessionEffectsPort {
  void ensureSyncIdentity();
  void patchServerRows(RaftRecord Function(RaftRecord) patch);
}

abstract interface class WorkspaceTaskMetadataPort {
  Future<void> warm(String channelId);
}

abstract interface class WorkspaceMessagePrefetchPort {
  Future<void> prefetchAcceptedTail(
    RaftChannel candidate, {
    required bool Function() stillCurrent,
  });
}

abstract interface class WorkspaceReadProjectionPort {
  void assignSidebarOrder(Map<String, dynamic> value);
  void resetDirectoryAndUnreadProjection();
  void resetNotificationPrefsIdentity();
}

abstract interface class WorkspaceConnectionProgressPort {
  (int, BigInt)? get gapSyncedThrough;
  void assignGapSyncedThrough((int, BigInt)? value);
}
