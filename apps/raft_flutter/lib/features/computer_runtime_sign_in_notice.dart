import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/runtime_auth.dart';
import '../data/workspace_controller.dart';
import 'computer_runtime_sign_in_dialog.dart';
import 'computers_rack/computers_rack_model.dart' show rackRuntimeDisplayName;

class RuntimeAuthViewWatch {
  RuntimeAuthViewWatch({required this.onChange});

  final VoidCallback onChange;

  RuntimeAuthView? view;
  RuntimeAuthClient? _client;
  String _server = '', _machine = '';
  void Function()? _unwatch;
  int _seq = 0;

  void start(
    RuntimeAuthClient client,
    String server,
    String machine, {
    bool enabled = true,
  }) {
    stop();
    view = null;
    if (!enabled) return;
    _client = client;
    _server = server;
    _machine = machine;
    view = client.cached(server, machine);
    _unwatch = client.watch(machine, reread);
    reread();
  }

  void reread() {
    final client = _client;
    if (client == null) return;
    final seq = ++_seq;
    client.read(_server, _machine).then((next) {
      if (_client != client || seq != _seq) return;
      view = next;
      onChange();
    }, onError: (Object _) {});
  }

  void stop() {
    _unwatch?.call();
    _unwatch = null;
    _client = null;
    _seq++;
  }

  void dispose() => stop();
}

class RuntimeSignInNotice extends StatefulWidget {
  const RuntimeSignInNotice({
    super.key,
    required this.controller,
    required this.serverId,
    required this.machineId,
    required this.machineName,
    required this.runtimeId,
    required this.enabled,
    this.client,
  });
  final WorkspaceController controller;
  final String? serverId, machineId;
  final String machineName, runtimeId;

  final bool enabled;
  final RuntimeAuthClient? client;

  @override
  State<RuntimeSignInNotice> createState() => _RuntimeSignInNoticeState();
}

class _RuntimeSignInNoticeState extends State<RuntimeSignInNotice> {
  late final watch = RuntimeAuthViewWatch(onChange: _changed);
  late RuntimeAuthClient client;

  String? get authRuntime {
    final runtime = runtimeAuthRuntimeFor(widget.runtimeId);
    return runtime != null &&
            runtimeAuthSupports(runtime, 'login') &&
            !runtimeAuthSignsInPerProvider(runtime)
        ? runtime
        : null;
  }

  bool get active =>
      widget.enabled &&
      authRuntime != null &&
      (widget.serverId?.isNotEmpty ?? false) &&
      (widget.machineId?.isNotEmpty ?? false);

  void _changed() {
    if (mounted) setState(() {});
  }

  void _start() {
    client = widget.client ?? runtimeAuthClientOf(widget.controller);
    watch.start(
      client,
      widget.serverId ?? '',
      widget.machineId ?? '',
      enabled: active,
    );
  }

  @override
  void initState() {
    super.initState();
    _start();
  }

  @override
  void didUpdateWidget(RuntimeSignInNotice old) {
    super.didUpdateWidget(old);
    if (old.serverId != widget.serverId ||
        old.machineId != widget.machineId ||
        old.runtimeId != widget.runtimeId ||
        old.enabled != widget.enabled ||
        old.client != widget.client) {
      _start();
    }
  }

  @override
  void dispose() {
    watch.dispose();
    super.dispose();
  }

  Future<void> signIn(String runtime) async {
    await showComputerRuntimeSignInDialog(
      context,
      controller: widget.controller,
      client: client,
      serverId: widget.serverId!,
      machineId: widget.machineId!,
      runtimeId: widget.runtimeId,
      runtime: runtime,
    );
    client.invalidate(widget.serverId!, widget.machineId!);
  }

  @override
  Widget build(BuildContext context) {
    final runtime = authRuntime;
    final view = watch.view;
    if (!active || runtime == null) return const SizedBox.shrink();
    if (view?.statusOf(runtime)?.loggedOut != true) {
      return const SizedBox.shrink();
    }
    final canSignIn = view!.canAct && view.availability == 'ok';
    return RaftBanner(
      key: const ValueKey('runtime-picker-not-signed-in'),
      status: RaftBannerRecipeStatus.warning,
      size: RaftBannerRecipeSize.sm,
      glyph: RaftGlyph.alertTriangle,
      description: raftFormat(
        context,
        '{runtime} is not signed in on {computer}.',
        {
          'runtime': rackRuntimeDisplayName(widget.runtimeId),
          'computer': widget.machineName,
        },
      ),
      action: canSignIn
          ? RaftButton(
              key: const ValueKey('runtime-picker-sign-in'),
              label: raftText(context, 'Sign in'),
              glyph: RaftGlyph.logIn,
              uiVariant: RaftButtonVariant.standard,
              uiSize: RaftButtonSize.md,
              onPressed: () => unawaited(signIn(runtime)),
            )
          : null,
    );
  }
}

RuntimeAuthClient runtimeAuthClientOf(WorkspaceController w) =>
    w.agentTabCache.putIfAbsent(
      'runtime-auth',
      () => RuntimeAuthClient(
        get: (path) => w.query(path),
        post: (path, body) => w.command('POST', path, data: body),
        events: w.client.events,
      ),
    ) as RuntimeAuthClient;
