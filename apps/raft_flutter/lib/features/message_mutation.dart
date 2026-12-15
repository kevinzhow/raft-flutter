import 'package:flutter/foundation.dart' show Expando;
import 'package:raft_client/raft_client.dart';

import '../data/feature_flag_client_facts.dart';
import '../data/workspace_controller.dart';
import 'server_rollout_flags.dart';

// Editing and deleting your own message (#proj-chat:#55, behind
// message_edit_delete_v0). Web's messageMutation.ts is this module's source;
// this client reads the marks the server puts on a message, and offers none of
// the actions yet.

/// Web `MESSAGE_EDIT_DELETE_FEATURE_FLAG_KEY`, evaluated per server: the
/// marker and its grouping rule appear only where the feature is on.
class MessageEditDeleteFlag extends ServerRolloutFlags {
  MessageEditDeleteFlag._(super.w) : super(includeRoleInAuthority: false) {
    watchWorkspace();
  }

  static final _owners = Expando<MessageEditDeleteFlag>();

  /// The flag of [w]'s presentation (created, and evaluated, on first use).
  static MessageEditDeleteFlag of(WorkspaceController w) =>
      _owners[w] ??= MessageEditDeleteFlag._(w);

  static const key = RaftFeatureFlags.messageEditDelete;

  @override
  List<String> get rolloutKeys => const [key];

  bool get enabled => rolloutValue(key) ?? false;
}

/// Web `opensOwnGroupAfterMutation`: a message that starts its own group once
/// edit/delete is on — an edited one, so "(edited)" follows a visible time,
/// and a deleted one, whose notice keeps the avatar, name and time (design 2b,
/// 2c). A row this reader merely hid is neither (Web `isRetractedMessage`).
bool messageOpensOwnGroupAfterMutation(RaftMessage message) =>
    message.editedAt != null || message.retracted;
