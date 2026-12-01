import 'package:flutter/material.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import 'management_support.dart';

String? normalizeAppSetupUrl(Object? raw) {
  if (raw == null || raw == '') return null;
  if (raw is! String || raw.length > 2000) {
    throw const FormatException('setup URL must be at most 2000 characters');
  }
  final value = raw.trim();
  if (value.isEmpty) return null;
  if (!isSafeAppSetupUrl(value)) {
    throw const FormatException('setup URL must be HTTPS');
  }
  return value;
}

bool isSafeAppSetupUrl(String value) {
  final uri = Uri.tryParse(value);
  if (uri == null || !uri.hasAuthority || uri.host.isEmpty) return false;
  final loopback = const {'localhost', '127.0.0.1', '::1'}.contains(uri.host);
  return (uri.scheme == 'https' || (uri.scheme == 'http' && loopback)) &&
      uri.userInfo.isEmpty &&
      !uri.hasFragment;
}

bool hasAppSetup(Map<String, dynamic> app) {
  final url = app['setupUrl'];
  return url is String && url.isNotEmpty;
}

String? appSetupDomain(Object? url) {
  try {
    final value = normalizeAppSetupUrl(url);
    if (value == null) return null;
    final uri = Uri.parse(value);
    return uri.hasPort ? '${uri.host}:${uri.port}' : uri.host;
  } on FormatException {
    return null;
  }
}

/// `GET /integrations/clients/:id/setup`: the configuration progress of one
class AppSetupState {
  const AppSetupState({
    required this.status,
    required this.url,
    required this.description,
    required this.canConfigure,
  });
  final String status;
  final String? url, description;
  final bool canConfigure;

  bool get complete => status == 'complete';

  static AppSetupState? parse(Object? raw) {
    if (raw is! Map) return null;
    final status = raw['status'];
    final revision = raw['revision'];
    final description = raw['description'];
    final completedAt = raw['completedAt'];
    final canConfigure = raw['canConfigure'];
    if (!const {'not_required', 'pending', 'complete'}.contains(status) ||
        canConfigure is! bool ||
        (description != null && description is! String) ||
        revision is! int ||
        revision < 1 ||
        (completedAt != null && completedAt is! String) ||
        (canConfigure && status != 'not_required' && raw['url'] == null)) {
      return null;
    }
    try {
      return AppSetupState(
        status: status as String,
        url: normalizeAppSetupUrl(raw['url']),
        description: description as String?,
        canConfigure: canConfigure,
      );
    } on FormatException {
      return null;
    }
  }
}

class AppSetupPanel extends StatefulWidget {
  AppSetupPanel({
    required WorkspaceController this.controller,
    required this.clientId,
    this.open = managementLaunch,
  }) : client = null,
       serverId = null,
       super(key: ValueKey('app-setup:${controller.server?.id}:$clientId'));

  AppSetupPanel.forServer({
    required RaftClient this.client,
    required String this.serverId,
    required this.clientId,
    this.open = managementLaunch,
  }) : controller = null,
       super(
         key: ValueKey((
           client,
           client.authenticationGeneration,
           serverId,
           clientId,
         )),
       );
  final WorkspaceController? controller;
  final RaftClient? client;
  final String? serverId;
  final String clientId;
  final Future<void> Function(String url) open;
  @override
  State<AppSetupPanel> createState() => _AppSetupPanelState();
}

class _AppSetupPanelState extends State<AppSetupPanel>
    with WidgetsBindingObserver {
  AppSetupState? state;
  bool failed = false;
  int _request = 0;
  RaftClient get api => widget.controller?.client ?? widget.client!;
  Object get identity => widget.controller == null
      ? (api, api.user?.id, api.authenticationGeneration, widget.serverId)
      : pageIdentity(widget.controller!);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (lifecycle == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    final expected = identity;
    try {
      final path = '/integrations/clients/${widget.clientId}/setup';
      final data = AppSetupState.parse(
        widget.serverId == null
            ? await api.get(path)
            : await api.getForServer(widget.serverId!, path),
      );
      if (data == null) throw const FormatException('app setup state');
      if (!mounted || request != _request || expected != identity) {
        return;
      }
      setState(() {
        state = data;
        failed = false;
      });
    } catch (_) {
      if (mounted && request == _request && expected == identity) {
        setState(() {
          state = null;
          failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = state;
    if (s?.status == 'not_required') return const SizedBox.shrink();
    return RaftAppSetupPanel(
      failed: failed,
      view: s == null
          ? null
          : RaftAppSetupView(
              complete: s.complete,
              canConfigure: s.canConfigure && s.url != null,
              description: s.description,
              domain: appSetupDomain(s.url),
            ),
      onOpen: s?.url == null ? null : () => _open(s!.url!),
      onRefresh: _load,
    );
  }

  Future<void> _open(String url) async {
    try {
      await widget.open(url);
    } catch (_) {
      if (mounted) {
        showRaftToast(context, 'Could not open this address.');
      }
    }
  }
}
