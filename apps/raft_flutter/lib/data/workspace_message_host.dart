import 'workspace_messages.dart';

export 'conversation_window.dart' show MessageContextLoadError;
export 'thread_search.dart' show WorkspaceThreadIdentity;

abstract interface class WorkspaceMessageHost {
  WorkspaceMessages get messageDomain;
}
