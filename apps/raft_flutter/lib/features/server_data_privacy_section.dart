// Settings › Administration › Data & privacy (Web v1.45.0 features/settings/
// administration/ServerDataPrivacySection.tsx): the owner's switch "Allow
// members to export this server's context" and Export server data, beside the
// workspace's product analytics switch as one section. Both show only while
// the server's data export list answers for this caller (404 while the flag
// is off, `available` false for anyone but an owner), so the app follows the
// server's own evaluation.
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';
import 'data_export_request_dialog.dart';
import 'data_export_section.dart';
import 'management_support.dart' show pageIdentity;

/// This server's export mount, or null before a server is open.
DataExportMount? serverDataExportMount(WorkspaceController w) {
  final server = w.server;
  final slug = server?.string('slug');
  return server == null || slug == null
      ? null
      : DataExportMount.server(id: server.id, slug: slug);
}

/// The owner's switch and the server's exports, under the Data & privacy
/// heading the product analytics section carries while data export is on.
class ServerDataPrivacyBody extends StatelessWidget {
  const ServerDataPrivacyBody({
    super.key,
    required this.controller,
    required this.mount,
    required this.view,
    this.files,
    this.now,
  });

  final WorkspaceController controller;
  final DataExportMount mount;
  final DataExportView view;
  final AttachmentFiles? files;
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) => Column(
    key: const ValueKey('server-data-export-section'),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    spacing: RaftSpace.x3,
    children: [
      ServerContextExportSwitch(
        controller: controller,
        serverId: mount.serverId!,
      ),
      DataExportCard(
        controller: controller,
        mount: mount,
        view: view,
        title: raftText(context, 'Export server data'),
        description: view.list.closed
            ? raftText(
                context,
                'This server is closed. Its export holds its full history.',
              )
            : raftText(
                context,
                "The messages in this server's public channels. On the Free plan, the last 30 days. We'll email you when it's ready, and you can download it for 7 days.",
              ),
        cooldownNotice: raftText(
          context,
          'A server can be exported once every 24 hours. You can ask again on {date}.',
        ),
        scope: ServerDataExportScopeStep(closed: view.list.closed),
        keyPrefix: 'server-data-export',
        files: files,
        now: now,
      ),
    ],
  );
}

/// "Allow members to export this server's context": other people's messages
/// in a member's own export, off by default. Any member reads it; only an
/// owner may change it (`canManage`).
class ServerContextExportSwitch extends StatefulWidget {
  const ServerContextExportSwitch({
    super.key,
    required this.controller,
    required this.serverId,
  });

  final WorkspaceController controller;
  final String serverId;

  @override
  State<ServerContextExportSwitch> createState() =>
      _ServerContextExportSwitchState();
}

class _ServerContextExportSwitchState extends State<ServerContextExportSwitch> {
  WorkspaceController get w => widget.controller;
  ServerDataExportSettings? settings;
  bool saving = false, failed = false;

  /// The page, controller and server an answer belongs to; an answer for
  /// another one changes nothing here.
  Object get identity => (w, pageIdentity(w), widget.serverId);

  @override
  void initState() {
    super.initState();
    unawaited(read());
  }

  @override
  void didUpdateWidget(ServerContextExportSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.serverId == widget.serverId &&
        oldWidget.controller == widget.controller) {
      return;
    }
    settings = null;
    saving = failed = false;
    unawaited(read());
  }

  Future<void> read() async {
    final identity = this.identity;
    try {
      final value = await w.client.serverDataExportSettings(widget.serverId);
      if (!mounted || identity != this.identity) return;
      setState(() => settings = value);
    } catch (_) {
      if (mounted && identity == this.identity) {
        setState(() => failed = true);
      }
    }
  }

  Future<void> change(bool checked) async {
    final identity = this.identity;
    setState(() {
      saving = true;
      failed = false;
    });
    try {
      final saved = await w.client.setServerMemberContextExport(
        widget.serverId,
        checked,
      );
      if (!mounted || identity != this.identity) return;
      setState(() => settings = saved);
    } catch (_) {
      if (mounted && identity == this.identity) setState(() => failed = true);
    } finally {
      if (mounted && identity == this.identity) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final read = settings;
    return RaftAdminSwitchCard(
      switchKey: const ValueKey('server-data-export-context-switch'),
      title: raftText(context, "Allow members to export this server's context"),
      description: raftText(
        context,
        "When on, members' own exports can include other people's messages in the conversations they can see here. Members can always export their own messages.",
      ),
      checked: read?.memberContextExportEnabled ?? false,
      onChanged: saving || read == null || !read.canManage ? null : change,
      error: failed
          ? raftText(context, "Couldn't save this setting. Try again.")
          : null,
    );
  }
}
