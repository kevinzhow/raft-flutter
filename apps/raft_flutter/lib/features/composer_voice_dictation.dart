import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/dictation_contact_hints.dart';
import '../data/workspace_controller.dart';
import '../platform/android_dictation_capture.dart';
import 'server_rollout_flags.dart';

typedef ComposerVoiceControls = ({
  Widget action,
  bool pending,
  FutureOr<bool> Function() prepare,
});

typedef ComposerVoiceBuilder = Widget Function(
  BuildContext context,
  ComposerVoiceControls? dictation,
);

class ComposerVoiceDictation extends StatefulWidget {
  const ComposerVoiceDictation({
    super.key,
    required this.workspace,
    required this.channelId,
    required this.handle,
    required this.active,
    required this.builder,
  });

  final WorkspaceController workspace;
  final String channelId;
  final RaftComposerHandle handle;
  final bool Function() active;
  final ComposerVoiceBuilder builder;

  static bool supports(WorkspaceController workspace, bool thread) {
    final channel = workspace.channel;
    final role = workspace.server?.string('role');
    return AndroidDictationCapture.supportedPlatform &&
        !thread &&
        role != null &&
        role != 'guest' &&
        channel != null &&
        channel.joined &&
        !channel.archived &&
        const {'channel', 'private', 'joint'}.contains(channel.type);
  }

  @override
  State<ComposerVoiceDictation> createState() => _ComposerVoiceDictationState();
}

class _ComposerVoiceDictationState extends State<ComposerVoiceDictation> {
  final _capture = AndroidDictationCapture();
  _DictationRollout? _rollout;
  late final AppLifecycleListener _lifecycle;
  RaftDictationSession? _session;
  Future<bool>? _finalized;
  RaftDictationSnapshot? _snapshot;
  bool _permission = false;
  bool _finishing = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onPause: _cancel);
    unawaited(_checkMicrophone());
  }

  Future<void> _checkMicrophone() async {
    try {
      if (!await _capture.isAvailable() || !mounted) return;
      final rollout = _DictationRollout.of(widget.workspace)
        ..addListener(_onRollout);
      setState(() => _rollout = rollout);
    } on PlatformException {
      // An unavailable recorder does not expose a composer action.
    }
  }

  void _onRollout() {
    if (_rollout?.enabled != true) _cancel();
    if (mounted) setState(() {});
  }

  bool get _active =>
      mounted &&
      widget.active() &&
      _rollout?.enabled == true &&
      widget.workspace.channel?.id == widget.channelId &&
      ComposerVoiceDictation.supports(widget.workspace, false);

  void _cancel() {
    final session = _session;
    if (session != null) unawaited(session.cancel());
  }

  Future<void> _toggle() async {
    final existing = _session;
    if (existing != null) {
      await _finish(existing);
      return;
    }
    if (!_active || _permission) return;
    final edit = widget.handle.beginDictation();
    if (edit == null) return;
    final language = Localizations.maybeLocaleOf(context)?.languageCode;
    setState(() => _permission = true);
    try {
      final allowed = await _capture.requestPermission();
      if (!_active || !edit.isCurrent) return;
      if (!allowed) {
        _notice(
          "Raft can't use your microphone. Allow microphone access in your system settings, then try again.",
        );
        return;
      }
      final session = widget.workspace.client.startVoiceDictation(
        currentConversation: () => _active && edit.isCurrent,
        capture: _capture.capture,
        flushCapture: _capture.flush,
        channelId: widget.channelId,
        language: language,
        contactHints: dictationContactHints(widget.workspace),
      );
      _session = session;
      _finalized = _read(session, edit);
    } on PlatformException {
      _notice(
        "Voice dictation isn't available right now. Try again in a moment.",
      );
    } finally {
      if (mounted) setState(() => _permission = false);
    }
  }

  Future<bool> _read(
    RaftDictationSession session,
    RaftComposerDictationEdit edit,
  ) async {
    try {
      await for (final event in session.events) {
        if (!_active || !edit.isCurrent) {
          unawaited(session.cancel());
          break;
        }
        if (event is RaftDictationSnapshot) {
          setState(() => _snapshot = event);
        }
      }
      final confirmed = await session.completionConfirmed;
      final snapshot = _snapshot;
      if (!_active || !confirmed || snapshot == null) return false;
      return edit.insert(snapshot.text);
    } on RaftApiException catch (error) {
      if (_active) {
        _notice(switch (error.code) {
          'quota_exceeded' || 'dictation_quota_exceeded' =>
            "Today's voice dictation limit is reached. Try again tomorrow.",
          'rate_limited' || 'dictation_rate_limited' => 'Too many dictation starts in a row. Wait a moment, then try again.',
          'voice_dictation_disabled' =>
            "Voice dictation isn't enabled for this server.",
          'busy' => 'Voice dictation is busy right now. Try again in a moment.',
          _ =>
            "Voice dictation isn't available right now. Try again in a moment.",
        });
      }
      return false;
    } finally {
      if (identical(_session, session)) {
        if (mounted) {
          setState(() {
            _session = null;
            _snapshot = null;
            _finalized = null;
            _finishing = false;
          });
        }
        unawaited(session.cancel());
      }
    }
  }

  void _notice(String message) {
    if (mounted) showRaftToast(context, raftText(context, message));
  }

  Future<bool> _finish(RaftDictationSession session) {
    final finalized = _finalized!;
    if (!_finishing) {
      setState(() => _finishing = true);
      unawaited(session.finish());
    }
    return finalized;
  }

  FutureOr<bool> _prepare() {
    if (_permission) return false;
    final session = _session;
    return session == null ? true : _finish(session);
  }

  @override
  void dispose() {
    _cancel();
    _lifecycle.dispose();
    _rollout?.removeListener(_onRollout);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(
    context,
    _active
        ? (
            action: RaftComposerAction(
              key: const ValueKey('composer-dictation'),
              glyph: _session == null ? RaftGlyph.mic : RaftGlyph.micOff,
              tooltip: _session == null
                  ? 'Start voice dictation'
                  : 'Stop voice dictation',
              onPressed: _permission || _finishing ? null : _toggle,
            ),
            pending: _snapshot?.text.trim().isNotEmpty ?? false,
            prepare: _prepare,
          )
        : null,
  );
}

class _DictationRollout extends ServerRolloutFlags {
  _DictationRollout(super.w) {
    watchWorkspace();
  }

  static final _workspaces = Expando<_DictationRollout>();
  static _DictationRollout of(WorkspaceController workspace) =>
      _workspaces[workspace] ??= _DictationRollout(workspace);

  static const _key = 'voice_dictation_v1';

  bool get enabled => rolloutValue(_key) == true;

  @override
  List<String> get rolloutKeys => const [_key];
}
