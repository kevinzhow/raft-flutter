import 'package:raft_client/raft_client.dart';

import '../data/workspace_controller.dart';
import '../data/resource_row_reconcile.dart' show activityScopeId;

final _sessions = Expando<AgentMessageCollapseSession>();

typedef _Visit = (RaftClient, int, String?, String?, String?);
typedef _Cursor = ({BigInt? maxReadSeq});
final _opening = Expando<({_Visit visit, _Cursor cursor})>();

_Visit _visit(WorkspaceController w, String? scope) => (
  w.client,
  w.client.generation,
  w.client.serverId,
  w.client.user?.id,
  scope,
);

_Cursor _cursor(WorkspaceController w, String? scope) => (
  maxReadSeq: scopeReadCursor(
    state: w.readState.state,
    serverId: w.client.serverId,
    principalId: w.client.user?.id,
    scopeId: scope,
  ),
);

void captureActivityAgentCollapse(
  WorkspaceController w,
  String section,
  Map<String, dynamic> row,
) {
  if (section != 'activity') return;
  final scope = activityScopeId(row);
  if (scope == null) return;
  _opening[w] = (visit: _visit(w, scope), cursor: _cursor(w, scope));
}

AgentMessageCollapseSession agentCollapseOf(Object chat) =>
    _sessions[chat] ??= AgentMessageCollapseSession();

void releaseAgentCollapse(Object chat) {
  _sessions[chat] = null;
}

void bindAgentCollapse(
  Object chat,
  WorkspaceController workspace,
  String? scope,
) {
  final visit = _visit(workspace, scope);
  final opening = _opening[workspace];
  final captured = opening?.visit == visit ? opening : null;
  if (captured != null) _opening[workspace] = null;
  agentCollapseOf(chat).bind(
    visit,
    readAtOpen: captured?.cursor ?? _cursor(workspace, scope),
    newVisit: captured != null,
  );
}

({bool collapse, bool open}) agentMessageOpens(
  AgentMessageCollapseSession session,
  bool parent,
  bool agent,
  RaftMessage message,
  WorkspaceController workspace,
  String? scope,
) {
  final collapse = longMessagesCollapse(message.json, workspace.channel?.json);
  if (parent || !collapse) return (collapse: collapse, open: false);
  return (
    collapse: true,
    open: session.startsOpen(
      messageId: message.id,
      agent: agent,
      seq: message.seq,
      maxReadSeq: scopeReadCursor(
        state: workspace.readState.state,
        serverId: workspace.client.serverId,
        principalId: workspace.client.user?.id,
        scopeId: scope,
      ),
    ),
  );
}

class AgentMessageCollapseSession {
  Object? _scope;
  _Cursor? _readAtOpen;
  final _open = <String, bool>{};

  void bind(
    Object? scope, {
    ({BigInt? maxReadSeq})? readAtOpen,
    bool newVisit = false,
  }) {
    if (scope == _scope && !newVisit) return;
    _scope = scope;
    _readAtOpen = readAtOpen;
    _open.clear();
  }

  bool startsOpen({
    required String messageId,
    required bool agent,
    required BigInt seq,
    required BigInt? maxReadSeq,
  }) {
    final remembered = _open[messageId];
    if (remembered != null) return remembered;
    if (!agent) return false;
    final cursor = _readAtOpen == null ? maxReadSeq : _readAtOpen!.maxReadSeq;
    final open = cursor == null || seq > cursor;
    _open[messageId] = open;
    return open;
  }

  void choose(String messageId, bool open) {
    _open[messageId] = open;
  }
}

bool longMessagesCollapse(
  Map<String, dynamic> message,
  Map<String, dynamic>? channel,
) {
  final metadata = message['actionMetadata'];
  return (metadata is! Map ||
          (metadata['kind'] != 'action-card' &&
              metadata['kind'] != 'forwarded-bundle')) &&
      channel?['collapseLongMessages'] != false;
}

BigInt? scopeReadCursor({
  required Map<String, dynamic>? Function(
    String server,
    String principal,
    String scope,
  )
  state,
  required String? serverId,
  required String? principalId,
  required String? scopeId,
}) {
  if (serverId == null || principalId == null || scopeId == null) return null;
  final seq = state(serverId, principalId, scopeId)?['maxReadSeq'];
  return seq is int ? BigInt.from(seq) : null;
}
