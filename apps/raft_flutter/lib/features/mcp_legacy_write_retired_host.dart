// Global notice for retired older MCP writes (409
// `managed_mcp_legacy_write_retired`, Web v1.71.2
// components/settings/mcpApps/accountModel/mcpLegacyWriteRetired.ts).
// Mounted once inside [buildAppViewport] under [RaftToastHost], matching
// Web `App.tsx:installMcpLegacyWriteRetiredNotice`.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart'
    show RaftClient, RaftEvent, mcpLegacyWriteRetiredEventName;
import 'package:raft_ui/raft_ui.dart'
    show RaftToastRecipeTone, raftText, showRaftToast;

import '../data/mcp_account_model.dart' show mcpLegacyWriteAppId;
import '../data/mcp_account_model_view.dart' show mcpModelAccountsLocation;
import '../data/workspace_controller.dart';

class McpLegacyWriteRetiredHost extends StatefulWidget {
  const McpLegacyWriteRetiredHost({
    super.key,
    required this.workspace,
    required this.openLocation,
    required this.child,
  });

  final WorkspaceController? workspace;
  final Future<void> Function(Uri) openLocation;
  final Widget child;

  @override
  State<McpLegacyWriteRetiredHost> createState() =>
      _McpLegacyWriteRetiredHostState();
}

class _McpLegacyWriteRetiredHostState extends State<McpLegacyWriteRetiredHost> {
  RaftClient? _client;
  StreamSubscription<RaftEvent>? _subscription;

  @override
  void initState() {
    super.initState();
    _bind();
  }

  @override
  void didUpdateWidget(McpLegacyWriteRetiredHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.workspace?.client, widget.workspace?.client)) {
      _bind();
    }
  }

  void _bind() {
    unawaited(_subscription?.cancel());
    _subscription = null;
    _client = widget.workspace?.client;
    if (_client case final client?) {
      _subscription = client.events.listen(_onEvent);
    }
  }

  void _onEvent(RaftEvent event) {
    if (!mounted || event.name != mcpLegacyWriteRetiredEventName) return;
    final payload = event.payload;
    final path = payload is Map ? payload['path'] as String? : null;
    final appId = mcpLegacyWriteAppId(path);
    final slug = widget.workspace?.server?.string('slug').trim();
    final target = mcpModelAccountsLocation(slug, appId: appId);
    showRaftToast(
      context,
      raftText(context, "This setting moved to the App's Accounts"),
      tone: RaftToastRecipeTone.info,
      actionLabel: raftText(context, 'Open accounts'),
      onAction: () => unawaited(widget.openLocation(target)),
    );
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
