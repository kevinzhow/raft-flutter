import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kPrimaryButton;
import 'package:flutter/scheduler.dart' show SchedulerBinding, SchedulerPhase;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:timezone/timezone.dart' show LocationNotFoundException;

import '../data/cause_notice.dart';
import '../data/source_time_formatter.dart';
import '../data/workspace_controller.dart';
import '../platform/dictation_capture.dart';
import '../platform/raft_deployment_links.dart';
import 'activity_row_time.dart' show activityRowFormatter;
import 'dictation_contact_hints.dart';
import 'server_rollout_flags.dart';

typedef ComposerVoiceBuilder = Widget Function(
  BuildContext context,
  RaftComposerDictation? dictation,
);

/// An Artifact may be open independently of the active chat. Only the
/// conversation that opened this viewer can supply its speech context.
Widget artifactVoiceDictation({
  required WorkspaceController workspace,
  required String? channelId,
  required Object scope,
  required TextEditingController controller,
  required bool Function() active,
  required ComposerVoiceBuilder builder,
}) {
  if (!ComposerVoiceDictation.supports(workspace)) {
    return Builder(builder: (context) => builder(context, null));
  }
  return ComposerVoiceDictation(
    key: ValueKey((
      workspace,
      scope,
      workspace.client.authenticationGeneration,
      workspace.client.generation,
    )),
    workspace: workspace,
    channelId: channelId,
    controller: controller,
    active: active,
    builder: builder,
  );
}

class ComposerVoiceDictation extends StatefulWidget {
  const ComposerVoiceDictation({
    super.key,
    required this.workspace,
    required this.channelId,
    this.handle,
    this.controller,
    required this.active,
    required this.builder,
  }) : assert((controller == null) != (handle == null));

  final WorkspaceController workspace;
  final String? channelId;
  final RaftComposerHandle? handle;
  final TextEditingController? controller;
  final bool Function() active;
  final ComposerVoiceBuilder builder;

  static bool supports(WorkspaceController workspace) {
    final role = workspace.server?.string('role');
    return dictationCaptureSupported &&
        workspace.server?.id == workspace.client.serverId &&
        role != null &&
        role.isNotEmpty &&
        role != 'guest';
  }

  @override
  State<ComposerVoiceDictation> createState() => _ComposerVoiceDictationState();
}

class _ComposerVoiceDictationState extends State<ComposerVoiceDictation> {
  static const _holdThreshold = Duration(milliseconds: 350);

  final _capture = createDictationCapture();
  final _audioLevel = ValueNotifier(0.0);
  late final _dictationNotice = CauseNotice(scope: _noticeScope);
  ({Object scope, DateTime? reset, String tooltip})? _quota;
  Timer? _quotaResetTimer;
  _DictationRollout? _rollout;
  ({RaftClient client, RaftClientConfig? config})? _feedbackConfig;
  _DictationFeedbackTarget? _feedback;
  late final AppLifecycleListener _lifecycle;
  RaftDictationSession? _session;
  Future<bool>? _finalized;
  ({RaftDictationSnapshot event, RaftComposerDictationEdit edit})? _snapshot;
  ({
    int pointer,
    Duration down,
    DateTime started,
    RaftDictationSession? previous,
  })?
  _press;
  Timer? _holdTimer;
  RaftDictationMode? _mode;
  bool _discardOpening = false;
  bool _permission = false;
  bool _finishing = false;
  bool _visible = false;
  ModalRoute<dynamic>? _callerRoute;
  Listenable? _expansionPresentation;

  bool get _presented =>
      _visible &&
      (widget.handle?.expansionIsCurrent ?? _callerRoute?.isCurrent ?? true);

  Object _noticeScope() {
    final workspace = widget.workspace;
    final client = workspace.client;
    return (
      client,
      client.generation,
      client.authenticationGeneration,
      widget.channelId,
    );
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onPause: _cancel,
      onResume: _scheduleQuotaReset,
    );
    _watchMountedExpansion();
    unawaited(_checkMicrophone());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visible = Visibility.of(context) && TickerMode.valuesOf(context).enabled;
    _callerRoute = ModalRoute.of(context);
    _watchExpansion();
    if (!_presented) _cancel(refresh: false);
  }

  @override
  void didUpdateWidget(covariant ComposerVoiceDictation oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchExpansion();
    if (!identical(widget.handle, oldWidget.handle)) _watchMountedExpansion();
    if (oldWidget.channelId != widget.channelId ||
        oldWidget.controller != widget.controller ||
        !_active) {
      _cancel(refresh: false);
    }
  }

  void _watchMountedExpansion() {
    // The child binds the handle after this parent first mounts.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _watchExpansion();
    });
  }

  void _watchExpansion() {
    final changes = widget.handle?.expansionPresentation;
    if (identical(changes, _expansionPresentation)) return;
    _expansionPresentation?.removeListener(_onExpansionChanged);
    _expansionPresentation = changes?..addListener(_onExpansionChanged);
  }

  void _onExpansionChanged() {
    if (!mounted) return;
    if (!_presented) _cancel(refresh: false);
    setState(() {});
  }

  Future<void> _checkMicrophone() async {
    try {
      if (!await _capture.isAvailable() || !mounted) return;
      final rollout = _DictationRollout.of(widget.workspace)
        ..addListener(_onRollout);
      setState(() => _rollout = rollout);
      _checkFeedbackPrivacy();
    } on PlatformException {
      // An unavailable recorder does not expose a composer action.
    }
  }

  void _onRollout() {
    if (_rollout?.enabled != true) {
      _cancel(refresh: false);
      _clearNoticeAndQuota();
    }
    if (_rollout?.feedbackEnabled != true) _feedback = null;
    _checkFeedbackPrivacy();
    if (mounted) setState(() {});
  }

  void _checkFeedbackPrivacy() {
    if (!mounted || _rollout?.feedbackEnabled != true) return;
    final client = widget.workspace.client;
    if (identical(_feedbackConfig?.client, client)) return;
    _feedbackConfig = (client: client, config: null);
    unawaited(
      RaftDeploymentLinks.of(client).load().then((config) {
        if (mounted && identical(widget.workspace.client, client)) {
          setState(() => _feedbackConfig = (client: client, config: config));
        }
      }),
    );
  }

  RaftClientConfig? get _feedbackDeployment =>
      identical(_feedbackConfig?.client, widget.workspace.client)
      ? _feedbackConfig?.config
      : null;

  bool get _feedbackAllowed =>
      _rollout?.feedbackEnabled == true &&
      _feedbackDeployment?.privacyModeKnown == true &&
      _feedbackDeployment?.privacyMode == false;

  bool get _active {
    final workspace = widget.workspace;
    return mounted &&
        _presented &&
        widget.active() &&
        _rollout?.enabled == true &&
        ComposerVoiceDictation.supports(workspace) &&
        !workspace.client.restoredOffline;
  }

  void _cancel({bool refresh = true}) {
    final hadFeedback = _feedback != null;
    _feedback = null;
    final hadNotice = !_quotaBlocked && _dictationNotice.isActive;
    if (hadNotice) _dictationNotice.clear();
    final session = _session;
    if (!_discardOpening && (session != null || _permission)) {
      _discardOpening = true;
      _snapshot = null;
      _clearPress();
      if (session != null) unawaited(session.cancel());
    } else if (!hadNotice && !hadFeedback) {
      return;
    }
    if (!refresh || !mounted) return;
    // The child composer can revoke ownership while rebuilding its editor.
    // The draft and snapshot are already retired before this visual refresh.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(_session, session)) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _clearPress() {
    _press = null;
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _settleMode(RaftDictationMode mode) {
    if (_mode != null) return;
    _mode = mode;
    _session?.settleMode(mode);
  }

  void _pointerDown(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton || _press != null || !_canActivate) {
      return;
    }
    final previous = _session;
    _press = (
      pointer: event.pointer,
      down: event.timeStamp,
      started: sourceTimeNow(),
      previous: previous,
    );
    if (previous != null) return;
    _holdTimer = Timer(
      _holdThreshold,
      () => setState(() => _settleMode(RaftDictationMode.hold)),
    );
    unawaited(_start(null));
  }

  void _pointerFinished(PointerEvent event) {
    final press = _press;
    if (press == null || press.pointer != event.pointer) return;
    _clearPress();
    if (press.previous case final previous?) {
      if (event is PointerUpEvent && identical(_session, previous)) {
        unawaited(_finish(previous));
      }
      return;
    }
    if (_mode == RaftDictationMode.hold ||
        event.timeStamp - press.down >= _holdThreshold) {
      _settleMode(RaftDictationMode.hold);
      if (_session case final session?) {
        unawaited(_finish(session));
      } else {
        // Permission has not returned. A released hold cannot open the mic.
        setState(() => _discardOpening = true);
      }
      return;
    }
    // The Android permission dialog can cancel the first short press.
    _settleMode(RaftDictationMode.tap);
  }

  bool get _canActivate =>
      _active &&
      !_quotaBlocked &&
      !_permission &&
      !_finishing &&
      !(_discardOpening && _session != null);

  Future<void> _toggle() async {
    if (!_canActivate) return;
    final existing = _session;
    if (existing != null) {
      await _finish(existing);
    } else {
      await _start(RaftDictationMode.tap);
    }
  }

  Future<void> _start(RaftDictationMode? mode) async {
    final field = widget.controller;
    final edit = field == null
        ? widget.handle!.beginDictation()
        : beginRaftTextDictation(
            field,
            () => _active && identical(widget.controller, field),
          );
    if (edit == null) {
      _clearPress();
      return;
    }
    _mode = mode;
    _audioLevel.value = 0;
    _discardOpening = false;
    final client = widget.workspace.client;
    final generation = client.generation;
    final authentication = client.authenticationGeneration;
    final startedHere = widget.active;
    bool inScope() =>
        _active &&
        startedHere() &&
        identical(client, widget.workspace.client) &&
        client.generation == generation &&
        client.authenticationGeneration == authentication;
    bool current() => inScope() && !_discardOpening && edit.isCurrent;
    final language = Localizations.maybeLocaleOf(context)?.languageCode;
    setState(() {
      _clearNoticeAndQuota();
      _feedback = null;
      _permission = true;
    });
    try {
      final allowed = await _capture.requestPermission();
      if (_discardOpening || !current()) return;
      if (!allowed) {
        _notice(
          "Raft can't use your microphone. Allow microphone access in your system settings, then try again.",
        );
        return;
      }
      final session = client.startVoiceDictation(
        currentConversation: current,
        capture: () async => (await _capture.capture()).map((frame) {
          if (current() && !_finishing) _observeAudio(frame);
          return frame;
        }),
        flushCapture: _capture.flush,
        mode: _mode,
        channelId: widget.channelId,
        language: language,
        contactHints: dictationContactHints(widget.workspace),
      );
      _session = session;
      _finalized = _read(session, edit, current, inScope);
    } on PlatformException {
      if (!_discardOpening && current()) {
        _notice(
          "Voice dictation isn't available right now. Try again in a moment.",
        );
      }
    } finally {
      if (_session == null) {
        edit.close();
        _clearPress();
      }
      if (mounted) setState(() => _permission = false);
    }
  }

  // The capture port delivers signed PCM16LE at 16 kHz. Only the level is
  // retained. The original frame continues to the session unchanged.
  void _observeAudio(Uint8List frame) {
    var sumOfSquares = 0;
    for (var offset = 0; offset < frame.length; offset += 2) {
      final value = frame[offset] | (frame[offset + 1] << 8);
      final sample = value >= 0x8000 ? value - 0x10000 : value;
      sumOfSquares += sample * sample;
    }
    final rms = math.sqrt(sumOfSquares / (frame.length ~/ 2)) / 32768;
    // Web voiceDictationPresentation's perceptual curve and attack/release.
    final linear = ((rms - .015) / (.16 - .015)).clamp(0.0, 1.0);
    final target = (math.pow(linear, .65) * 10000).round() / 10000;
    final previous = _audioLevel.value;
    final timeConstant = target >= previous ? 60 : 250;
    final milliseconds = frame.length / 32;
    final weight = 1 - math.exp(-milliseconds / timeConstant);
    final level = previous + (target - previous) * weight;
    _audioLevel.value = target == 0 && level < .005
        ? 0
        : (level * 10000).round() / 10000;
  }

  Future<bool> _read(
    RaftDictationSession session,
    RaftComposerDictationEdit edit,
    bool Function() current,
    bool Function() inScope,
  ) async {
    final stopWatching = edit.cancelOnEdit(_cancel);
    DateTime? permitReset;
    String? readySessionId;
    String? raw;
    try {
      await for (final event in session.events) {
        if (!current()) {
          unawaited(session.cancel());
          break;
        }
        if (event is RaftDictationReady) {
          readySessionId = event.sessionId;
          permitReset = DateTime.tryParse(event.quota.resetsAt);
        } else if (event is RaftDictationSnapshot) {
          if (_feedbackAllowed &&
              !event.refined &&
              event.text.trim().isNotEmpty) {
            raw = _feedbackText(event.text);
          }
          setState(() => _snapshot = (event: event, edit: edit));
        }
      }
      final confirmed = await session.completionConfirmed;
      final snapshot = _snapshot;
      if (!current() || !confirmed || snapshot == null) return false;
      if (!edit.insert(snapshot.event.text)) return false;
      if (readySessionId != null && _feedbackAllowed && inScope()) {
        final refined = _feedbackText(snapshot.event.text);
        _feedback = _DictationFeedbackTarget(
          session: session,
          inScope: inScope,
          sample: (raw: raw ?? refined, refined: refined, sent: null),
        );
      }
      return true;
    } on RaftApiException catch (error) {
      if (current()) {
        if (error.code == 'quota_exceeded' ||
            error.code == 'dictation_quota_exceeded') {
          _quotaFailure(error, permitReset);
          return false;
        }
        _notice(switch (error.code) {
          'rate_limited' || 'dictation_rate_limited' => 'Too many dictation starts in a row. Wait a moment, then try again.',
          'voice_dictation_disabled' =>
            "Voice dictation isn't enabled for this server.",
          'busy' => 'Voice dictation is busy right now. Try again in a moment.',
          'connection_lost' => 'The dictation connection dropped. Tap the microphone to try again.',
          _ =>
            "Voice dictation isn't available right now. Try again in a moment.",
        });
      }
      return false;
    } finally {
      stopWatching();
      edit.close();
      if (identical(_session, session)) {
        _clearPress();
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

  bool get _quotaBlocked {
    final quota = _quota;
    if (quota == null || quota.scope != _noticeScope()) return false;
    final reset = quota.reset;
    return reset == null
        ? _dictationNotice.isActive
        : sourceTimeNow().isBefore(reset);
  }

  void _quotaFailure(RaftApiException error, DateTime? permitReset) {
    final details = error.details['details'];
    final rawReset = details is Map ? details['resetsAt'] : null;
    final reset =
        (rawReset is String ? DateTime.tryParse(rawReset) : null) ??
        permitReset;
    final now = sourceTimeNow();
    const fallback =
        "Today's voice dictation limit is reached. Try again tomorrow.";
    if (reset != null && !now.isBefore(reset)) {
      _notice(fallback);
      return;
    }
    var message = fallback;
    var tooltip = 'Try again tomorrow.';
    if (reset != null) {
      try {
        final formatter = activityRowFormatter(
          context,
          widget.workspace.client.user?.json,
        );
        final today = formatter.wallTime(now);
        final day = formatter.wallTime(reset);
        final tomorrow = DateTime.utc(today.year, today.month, today.day + 1);
        final isTomorrow =
            DateTime.utc(day.year, day.month, day.day) == tomorrow;
        final time =
            formatter.effectiveTimeFormat == SourceTimeFormat.twelveHour
            ? formatter.rowClock(reset)
            : formatter.clock(reset);
        message = raftFormat(
          context,
          isTomorrow
              ? "Today's voice dictation limit is reached. Back tomorrow at {time}."
              : "Today's voice dictation limit is reached. Back at {time}.",
          {'time': time},
        );
        tooltip = raftFormat(
          context,
          isTomorrow ? 'Back tomorrow at {time}.' : 'Back at {time}.',
          {'time': time},
        );
      } on LocationNotFoundException {
        // Keep the quota deadline without displaying a time in the wrong zone.
      }
    }
    _quota = (scope: _noticeScope(), reset: reset, tooltip: tooltip);
    _notice(message, quota: true);
    _scheduleQuotaReset();
  }

  void _scheduleQuotaReset() {
    _quotaResetTimer?.cancel();
    _quotaResetTimer = null;
    final quota = _quota;
    final reset = quota?.reset;
    if (reset == null || quota?.scope != _noticeScope()) return;
    final remaining = reset.difference(sourceTimeNow());
    if (remaining > Duration.zero) {
      _quotaResetTimer = Timer(remaining, _scheduleQuotaReset);
    } else if (mounted) {
      setState(_clearNoticeAndQuota);
    }
  }

  void _clearNoticeAndQuota() {
    _quotaResetTimer?.cancel();
    _quotaResetTimer = null;
    _quota = null;
    _dictationNotice.clear();
  }

  static String _feedbackText(String value) {
    final text = value.trim();
    const limit = 2000;
    if (text.length <= limit) return text;
    final next = text.codeUnitAt(limit);
    return text.substring(
      0,
      next >= 0xdc00 && next <= 0xdfff ? limit - 1 : limit,
    );
  }

  bool _currentFeedback(_DictationFeedbackTarget target) =>
      identical(_feedback, target) &&
      target.inScope() &&
      _feedbackAllowed &&
      _session == null &&
      !_permission &&
      !_quotaBlocked &&
      _dictationNotice.message == null;

  Widget? _feedbackStrip() {
    final target = _feedback;
    if (target == null || !_currentFeedback(target)) return null;
    return RaftComposerDictationFeedback<RaftDictationFeedbackTag>(
      key: ObjectKey(target),
      tags: const {
        RaftDictationFeedbackTag.wrongWord: 'Wrong words',
        RaftDictationFeedbackTag.badRefine: 'Over-edited',
        RaftDictationFeedbackTag.tooSlow: 'Too slow',
        RaftDictationFeedbackTag.cutOff: 'Cut off',
        RaftDictationFeedbackTag.other: 'Other',
      },
      onDismiss: () {
        if (identical(_feedback, target)) setState(() => _feedback = null);
      },
      onSubmit: (tags, note, consent) {
        if (!_currentFeedback(target)) return Future.value(false);
        return target.session.submitBadCaseFeedback(
          feedbackEnabled: _rollout?.feedbackEnabled == true,
          deploymentConfig: _feedbackDeployment,
          feedbackTargetIsCurrent: () => _currentFeedback(target),
          consent: consent,
          sample: consent ? target.sample : null,
          tags: tags,
          note: note,
        );
      },
    );
  }

  void _notice(String message, {bool quota = false}) {
    if (mounted) {
      setState(
        () => _dictationNotice.raise(
          message,
          whileTrue: quota ? null : () => _active && !_discardOpening,
        ),
      );
    }
  }

  Future<bool> _finish(RaftDictationSession session) {
    _clearPress();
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
    return session == null || _discardOpening ? true : _finish(session);
  }

  @override
  void dispose() {
    _cancel(refresh: false);
    _quotaResetTimer?.cancel();
    _lifecycle.dispose();
    unawaited(_capture.dispose());
    _audioLevel.dispose();
    _expansionPresentation?.removeListener(_onExpansionChanged);
    _rollout?.removeListener(_onRollout);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_active) {
      return widget.builder(context, (
        action: null,
        pending: false,
        prepare: null,
        cancel: _cancel,
        preview: null,
        notice: null,
      ));
    }
    final snapshot = _snapshot;
    final recording = (_permission || _session != null) && !_discardOpening;
    final started = _mode == RaftDictationMode.hold ? _press?.started : null;
    final notice = _dictationNotice.message;
    return widget.builder(context, (
      action: RaftComposerAction(
        key: const ValueKey('composer-dictation'),
        glyph: RaftGlyph.mic,
        dictation: (
          active: recording && !_finishing,
          level: _audioLevel,
          heldFor: started == null
              ? null
              : () => sourceTimeNow().difference(started),
        ),
        tooltip: _quotaBlocked
            ? _quota!.tooltip
            : recording
            ? 'Stop voice dictation'
            : 'Start voice dictation',
        onPressed: _canActivate ? _toggle : null,
        pointerActivation: (
          down: _pointerDown,
          up: _pointerFinished,
          cancel: _pointerFinished,
        ),
      ),
      pending: snapshot?.event.text.trim().isNotEmpty ?? false,
      prepare: _prepare,
      cancel: _cancel,
      preview: snapshot == null
          ? null
          : () => _discardOpening
                ? null
                : snapshot.edit.preview(
                    snapshot.event.text,
                    snapshot.event.stableLength,
                    cancel: _cancel,
                  ),
      notice: notice == null
          ? _feedbackStrip()
          : RaftBanner(
              key: const ValueKey('composer-dictation-notice'),
              status: RaftBannerRecipeStatus.warning,
              size: RaftBannerRecipeSize.sm,
              glyph: RaftGlyph.triangleAlert,
              description: raftText(context, notice),
              closeLabel: raftText(context, 'Dismiss dictation notice'),
              onClose: () => setState(_dictationNotice.clear),
            ),
    ));
  }
}

class _DictationFeedbackTarget {
  const _DictationFeedbackTarget({
    required this.session,
    required this.inScope,
    required this.sample,
  });

  final RaftDictationSession session;
  final bool Function() inScope;
  final RaftDictationSample sample;
}

class _DictationRollout extends ServerRolloutFlags {
  _DictationRollout(super.w) {
    watchWorkspace();
  }

  static final _workspaces = Expando<_DictationRollout>();
  static _DictationRollout of(WorkspaceController workspace) =>
      _workspaces[workspace] ??= _DictationRollout(workspace);

  static const _key = 'voice_dictation_v1';
  static const _feedbackKey = 'voice_feedback_sample_v0';

  bool get enabled => rolloutValue(_key) == true;
  bool get feedbackEnabled => rolloutValue(_feedbackKey) == true;

  @override
  List<String> get rolloutKeys => const [_key, _feedbackKey];
}
