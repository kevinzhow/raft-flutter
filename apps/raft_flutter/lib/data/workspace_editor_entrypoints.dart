import 'workspace_uploads.dart';

typedef ComposerSendWarnings = ({
  List<String> unresolved,
  bool agentStopped,
  bool agentStuck,
});

abstract interface class WorkspaceEditorEntrypoints {
  Map<String, String> get drafts;
  Map<String, List<Map<String, dynamic>>> get pendingMentionActions;
  Map<String, ComposerSendWarnings> get sendWarnings;
  Map<String, String?> get shareHolds;
  bool get conversationPaused;
  String? draftScope({bool thread = false});
  void saveDraft(String text, {bool thread = false});
  List<UploadDraft> uploads({bool thread = false});
  bool sharedBlocked({bool thread = false});

  Future<SelectionLimits> uploadLimits();
  Future<Map<String, Map<String, dynamic>>> executeMentionActionResults(
    String action,
    List<String> resolutionIds,
  );
}
