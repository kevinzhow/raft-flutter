import 'package:flutter/foundation.dart';
import 'package:raft_client/raft_client.dart';

import 'workspace_navigation.dart';
import 'workspace_composer.dart';
import 'workspace_domain_ports.dart';

abstract interface class WorkspaceMessagePresentationPort
    implements
        WorkspacePresentationReadPort,
        WorkspacePresentationWritePort,
        WorkspacePresentationCommandsPort {
  String? get error;
  WorkspaceNavigation get navigation;
  void bindNavigation();
  bool rejectRevokedConversation(String id);
}

abstract interface class WorkspaceMessageEntryPort {
  Future<void> syncVisibleScopes({BigInt? through});
  Future<String?> ensureThread();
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
  Future<void> openThreadIdentity({
    required String parentChannelId,
    required String parentMessageId,
    String? focusedMessageId,
    String? initialThreadChannelId,
    bool navigate = true,
  });
  void closeThread({bool navigate = true});
  void clearHighlightedMessage(
    String? expectedId, {
    int? expectedNavigationRevision,
  });
  Future<void> markRead(String id);
  Future<void> refreshChannel(String id);
  Future<void> refreshChannels({bool quietErrors = false});
  Future<void> flushCache();
}

abstract interface class WorkspaceMessageDraftPort {
  WorkspaceComposer get composer;
  Map<String, String> get drafts;
  String? draftScope({bool thread = false});
  Future<void> restoreDraft(String id);
}

abstract interface class WorkspaceMessageNotificationPort {
  Listenable get changes;
}
