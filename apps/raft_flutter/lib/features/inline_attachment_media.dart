import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/workspace_controller.dart';
import '../platform/attachment_files.dart';
import '../platform/attachment_player.dart';
import '../platform/attachment_player_factory.dart';
import '../platform/attachment_player_sessions.dart';
import '../platform/attachment_stream.dart';
import '../platform/media_failure.dart';
import '../platform/linux_dependencies.dart';
import 'linux_dependency_notice.dart';
import '../platform/video_frame_probe.dart';
import '../platform/video_frame_scheduler.dart';
import 'media_failure_text.dart';
import 'media_browser.dart' show MediaBrowser;
import 'video_card_poster.dart';

abstract final class InlineMediaTestHooks {
  static AttachmentPlayer Function()? playerFactory;

  static Future<ui.Image> Function(
    RenderRepaintBoundary boundary,
    double pixelRatio,
  )?
  stillSnapshot;
}

enum PlayerRelease { ended, offscreen, hidden, background, evicted }

mixin InlineMediaLoader<T extends StatefulWidget> on State<T> {
  WorkspaceController get controller;
  Map<String, dynamic> get metadata;
  String? get channelId;
  bool get pending;
  bool Function() get authorized;
  AttachmentPlayer Function()? get playerFactoryOverride;
  bool get wantsVideo;

  bool get autoLoad => true;

  Size get maxVideoSize => const Size(1920, 1080);
  bool get transparentVideo => false;

  void mediaReady() {}

  void playbackChanged(AttachmentPlayback value) {}

  PlayerHold? hold;
  Duration resumeAt = Duration.zero;

  ui.Image? still;
  final stillKey = GlobalKey();

  AttachmentPlayer? player;
  StreamSubscription<AttachmentPlayback>? playbackEvents;
  AttachmentPlayback playback = const AttachmentPlayback();
  RaftInlineMediaState mediaState = RaftInlineMediaState.idle;

  MediaFailure? failure;
  LinuxDependencyMissing? dependency;
  bool disposed = false;

  String get filename => '${metadata['filename'] ?? 'attachment'}';
  bool get current => mounted && !disposed && authorized();

  bool get viewerHolds => hold?.session.viewerOpen ?? false;

  static const settle = Duration(milliseconds: 250);
  Timer? settleTimer;

  String get mediaKey => attachmentMediaKey(metadata);

  @override
  void initState() {
    super.initState();
    final sessions = controller.attachmentMedia.playerSessions;
    still = sessions.stillFor(mediaKey);
    resumeAt = sessions.resumeAt[mediaKey] ?? Duration.zero;
    if (!pending && autoLoad && !sessions.prepared.contains(mediaKey)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        waitUntilSeen();
      });
    }
  }

  void waitUntilSeen() {
    settleTimer?.cancel();
    settleTimer = Timer(settle, () {
      if (!mounted || disposed) return;
      if (nearViewport()) {
        unawaited(loadMedia());
      } else {
        waitUntilSeen();
      }
    });
  }

  bool nearViewport({double margin = 160}) {
    final box = context.findRenderObject();
    final scrollable = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    if (scrollable is! RenderBox || !scrollable.attached) return true;
    final card = box.localToGlobal(Offset.zero) & box.size;
    final view = scrollable.localToGlobal(Offset.zero) & scrollable.size;
    return card.overlaps(view.inflate(margin));
  }

  AttachmentPlayer createPlayer() =>
      (playerFactoryOverride ??
      InlineMediaTestHooks.playerFactory ??
      () => createAttachmentPlayer(
        video: wantsVideo,
        maxVideoSize: maxVideoSize,
        transparentVideo: transparentVideo,
      ))();

  Future<void> loadMedia() async {
    if (mediaState == RaftInlineMediaState.loading ||
        mediaState == RaftInlineMediaState.ready) {
      return;
    }
    setState(() {
      mediaState = RaftInlineMediaState.loading;
      dependency = null;
    });
    try {
      if (LinuxDependencies.instance.supported) {
        await LinuxDependencies.instance.ensure(LinuxDependency.mpv);
        if (!current) return;
      }
      final owner = channelId ?? metadata['channelId'] as String?;
      final acquired = controller.attachmentMedia.playerSessions.acquire(
        mediaKey,
        scope: controller.attachmentImageScope,
        channelId: owner,
        create: createPlayer,
        source: () => attachmentStreamSource(
          controller,
          '${metadata['id']}',
          channelId: owner,
          start: resumeAt,
        ),
      );
      controller.attachmentMedia.playerSessions.prepared.add(mediaKey);
      hold = acquired;
      acquired.onEvicted = () =>
          unawaited(releasePlayer(PlayerRelease.evicted));
      player = acquired.player;
      playback = acquired.player.playback;
      // ignore: raft_lints/avoid_unreleased_resource -- Cancelled through the `events` alias in releaseInputs().
      playbackEvents = acquired.player.changes.listen((value) {
        if (!current) return;
        setState(() {
          playback = value;
          if (value.error) {
            mediaState = RaftInlineMediaState.failed;
            failure = value.failure ?? failure;
          }
        });
        playbackChanged(value);
        if (value.hasFrame) keepFirstStill();
        if (mediaState == RaftInlineMediaState.ready && playbackEnded(value)) {
          scheduleEndedRelease();
        }
      });
      await acquired.ready;
      if (current && !acquired.orphaned) {
        final now = acquired.player.playback;
        setState(() {
          playback = now;
          if (now.error) {
            mediaState = RaftInlineMediaState.failed;
            failure = now.failure ?? failure;
          } else {
            mediaState = RaftInlineMediaState.ready;
          }
        });
        if (!now.error) mediaReady();
      }
    } catch (error) {
      if (current) {
        setState(() {
          mediaState = RaftInlineMediaState.failed;
          dependency = error is LinuxDependencyMissing ? error : null;
          failure = dependency == null ? failureOfError(error) : null;
        });
      }
    }
  }

  Future<void> retryMedia() async {
    if (!current || mediaState != RaftInlineMediaState.failed) return;
    final held = hold, events = playbackEvents;
    hold = null;
    player = null;
    playbackEvents = null;
    unawaited(events?.cancel());
    held?.session.failed = true;
    held?.release();
    setState(() {
      mediaState = RaftInlineMediaState.idle;
      failure = null;
      playback = const AttachmentPlayback();
    });
    await loadMedia();
  }

  static bool playbackEnded(AttachmentPlayback value) =>
      !value.playing &&
      !value.error &&
      value.duration > Duration.zero &&
      value.position >= value.duration - const Duration(milliseconds: 250);

  bool endedReleaseQueued = false;
  void scheduleEndedRelease() {
    if (endedReleaseQueued || viewerHolds) return;
    endedReleaseQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      endedReleaseQueued = false;
      if (!mounted || disposed || viewerHolds) return;
      final value = playback;
      if (playbackEnded(value)) unawaited(releasePlayer(PlayerRelease.ended));
    });
  }

  static const releaseGrace = Duration(seconds: 3);
  Timer? graceTimer;

  void armRelease(PlayerRelease reason) {
    if (player == null || graceTimer != null || viewerHolds) return;
    graceTimer = Timer(releaseGrace, () {
      graceTimer = null;
      if (!mounted || disposed || viewerHolds) return;
      unawaited(releasePlayer(reason));
    });
  }

  void cancelRelease() {
    graceTimer?.cancel();
    graceTimer = null;
  }

  bool stillQueued = false;

  void keepFirstStill() {
    final sessions = controller.attachmentMedia.playerSessions;
    if (stillQueued || sessions.hasStill(mediaKey)) return;
    stillQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || disposed) return;
      if (!stillCaptureSafe) {
        stillQueued = false;
        return;
      }
      final image = await captureStill();
      if (image == null) return;
      if (disposed) {
        image.dispose();
        return;
      }
      sessions.keepStill(mediaKey, image);
      image.dispose();
    });
  }

  bool get stillCaptureSafe {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    return lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  Future<ui.Image?> captureStill() async {
    if (!stillCaptureSafe) return null;
    final boundary = stillKey.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary || !playback.hasFrame) return null;
    try {
      final snapshot = InlineMediaTestHooks.stillSnapshot;
      return await (snapshot != null
          ? snapshot(boundary, 1.5)
          : boundary.toImage(pixelRatio: 1.5));
    } on Object {
      return null;
    }
  }

  Future<void> releasePlayer(PlayerRelease reason) async {
    final held = hold;
    if (held == null || disposed) return;
    cancelRelease();
    final last = playback;
    final captured = reason == PlayerRelease.evicted && held.orphaned
        ? null
        : await captureStill();
    if (disposed || !mounted || !identical(hold, held)) {
      captured?.dispose();
      return;
    }
    resumeAt = reason == PlayerRelease.ended ? Duration.zero : last.position;
    final sessions = controller.attachmentMedia.playerSessions;
    sessions.resumeAt[mediaKey] = resumeAt;
    if (captured != null) sessions.keepStill(mediaKey, captured);
    final events = playbackEvents;
    hold = null;
    player = null;
    playbackEvents = null;
    unawaited(events?.cancel());
    held.release();
    final old = still;
    setState(() {
      if (captured != null) still = captured;
      mediaState = RaftInlineMediaState.idle;
      playback = AttachmentPlayback(
        duration: last.duration,
        videoSize: last.videoSize,
      );
    });
    if (old != null && captured != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    mediaReleased(reason);
  }

  void mediaReleased(PlayerRelease reason) {}

  Future<void> guarded(Future<void> Function(AttachmentPlayer) run) async {
    final p = player;
    if (!current || p == null) return;
    try {
      await run(p);
    } catch (error) {
      if (current) {
        setState(() {
          mediaState = RaftInlineMediaState.failed;
          failure = playback.failure ?? failureOfError(error);
        });
      }
    }
  }

  @override
  void dispose() {
    disposed = true;
    settleTimer?.cancel();
    graceTimer?.cancel();
    if (hold != null && !pending) {
      controller.attachmentMedia.playerSessions.resumeAt[mediaKey] =
          playbackEnded(playback) ? Duration.zero : playback.position;
    }
    final events = playbackEvents, held = hold, picture = still;
    hold = null;
    player = null;
    playbackEvents = null;
    still = null;
    picture?.dispose();
    unawaited(events?.cancel());
    held?.release();
    super.dispose();
  }
}

class InlineVideoAttachment extends StatefulWidget {
  const InlineVideoAttachment({
    super.key,
    required this.controller,
    required this.metadata,
    this.channelId,
    required this.authorized,
    required this.pending,
    this.onOpenPreview,
    this.files,
    this.frameProbe,
    this.frameScheduler,
    this.heroActive = false,
    this.posterListenable,
    this.onDownload,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> metadata;
  final String? channelId;
  final bool Function() authorized;

  final VoidCallback? onDownload;

  final AttachmentFiles? files;

  final VideoFrameProbe? frameProbe;
  final VideoFrameScheduler? frameScheduler;

  final bool heroActive;

  final ValueNotifier<ImageProvider?>? posterListenable;

  final bool pending;

  final VoidCallback? onOpenPreview;

  @override
  State<InlineVideoAttachment> createState() => _InlineVideoAttachmentState();
}

class _InlineVideoAttachmentState extends State<InlineVideoAttachment> {
  ScrollPosition? watched;

  Map<String, dynamic> get metadata => widget.metadata;
  String get filename => '${metadata['filename'] ?? 'attachment'}';
  bool get current => mounted && widget.authorized();

  AttachmentFiles? _ownFiles;
  AttachmentFiles get files =>
      widget.files ?? (_ownFiles ??= AttachmentFiles());

  late final VideoCardPoster poster = VideoCardPoster(
    controller: widget.controller,
    metadata: () => widget.metadata,
    channelId: () => widget.channelId ?? '${metadata['channelId'] ?? ''}',
    files: files,
    authorized: () => current,
    nearViewport: nearViewport,
    probeOverride: widget.frameProbe,
    scheduler: widget.frameScheduler,
    onChanged: posterChanged,
  );

  ImageProvider? announced;

  void posterChanged() {
    if (!mounted) return;
    setState(() {});
    announcePoster();
  }

  void announcePoster() {
    final listenable = widget.posterListenable;
    final image = poster.image;
    if (listenable == null || identical(announced, image)) return;
    announced = image;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && identical(announced, image)) listenable.value = image;
    });
  }

  void syncPoster() {
    if (widget.pending) return;
    poster.sync(
      box: Size(448, MediaQuery.sizeOf(context).height * .6),
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    );
    announcePoster();
  }

  bool nearViewport({double margin = 160}) {
    final box = context.findRenderObject();
    final scrollable = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    if (scrollable is! RenderBox || !scrollable.attached) return true;
    final card = box.localToGlobal(Offset.zero) & box.size;
    final view = scrollable.localToGlobal(Offset.zero) & scrollable.size;
    return card.overlaps(view.inflate(margin));
  }

  void watchViewport() {
    final position = Scrollable.maybeOf(context)?.position;
    if (position == watched) return;
    unwatchViewport();
    watched = position;
    position?.addListener(checkViewport);
  }

  void unwatchViewport() {
    watched?.removeListener(checkViewport);
    watched = null;
  }

  bool viewportCheckQueued = false;

  void checkViewport() {
    if (viewportCheckQueued || !mounted) return;
    viewportCheckQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      viewportCheckQueued = false;
      if (mounted) poster.gate();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    syncPoster();
    watchViewport();
  }

  @override
  void didUpdateWidget(InlineVideoAttachment oldWidget) {
    super.didUpdateWidget(oldWidget);
    syncPoster();
  }

  @override
  void dispose() {
    poster.dispose();
    unwatchViewport();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shape = poster.shape;
    return RaftTooltip(
      message: filename,
      child: RaftVideoPosterCard(
        filename: filename,
        poster: widget.pending ? null : poster.image,
        aspectRatio: shape?.aspect,
        duration: shape == null || shape.duration <= Duration.zero
            ? null
            : shape.duration,
        loading: widget.pending,
        onOpen: widget.pending ? null : widget.onOpenPreview,
        failure: widget.pending ? null : poster.failure,
        onRetry: poster.retry,
        onDownload: widget.onDownload,
        heroTag: MediaBrowser.heroTagFor('${metadata['id']}'),
        heroEnabled: widget.heroActive,
      ),
    );
  }
}

class InlineAudioAttachment extends StatefulWidget {
  const InlineAudioAttachment({
    super.key,
    required this.controller,
    required this.metadata,
    this.channelId,
    required this.authorized,
    required this.pending,
    this.onDownload,
    this.onNetworkSettings,
    this.playerFactory,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> metadata;
  final String? channelId;
  final bool Function() authorized;
  final bool pending;
  final VoidCallback? onDownload, onNetworkSettings;
  final AttachmentPlayer Function()? playerFactory;

  @override
  State<InlineAudioAttachment> createState() => _InlineAudioAttachmentState();
}

class _InlineAudioAttachmentState extends State<InlineAudioAttachment>
    with InlineMediaLoader {
  @override
  WorkspaceController get controller => widget.controller;
  @override
  Map<String, dynamic> get metadata => widget.metadata;
  @override
  String? get channelId => widget.channelId;
  @override
  bool get pending => widget.pending;
  @override
  bool Function() get authorized => widget.authorized;
  @override
  AttachmentPlayer Function()? get playerFactoryOverride =>
      widget.playerFactory;
  @override
  bool get wantsVideo => false;

  bool playRequested = false;

  @override
  void mediaReady() {
    if (!playRequested) return;
    playRequested = false;
    unawaited(guarded((p) => p.toggle()));
  }

  Future<void> togglePlay() async {
    if (widget.pending) return;
    if (mediaState == RaftInlineMediaState.idle) {
      playRequested = true;
      await loadMedia();
    } else if (mediaState == RaftInlineMediaState.loading) {
      playRequested = true;
    } else if (mediaState == RaftInlineMediaState.ready) {
      await guarded((p) => p.toggle());
    }
  }

  @override
  Widget build(BuildContext context) => dependency != null && current
      ? LinuxDependencyNotice(
          feature: LinuxDependency.mpv,
          onRetry: () => unawaited(retry()),
          onDownload: widget.onDownload,
        )
      : RaftInlineAudio(
          filename: filename,
          state: widget.pending ? RaftInlineMediaState.loading : mediaState,
          playing: playback.playing,
          position: playback.position,
          duration: playback.duration,
          volume: (playback.volume / 100).clamp(0.0, 1.0),
          onDownload: widget.pending ? null : widget.onDownload,
          onTogglePlay: () => unawaited(togglePlay()),
          onSeek: (v) => guarded((p) => p.seek(v)),
          onVolume: (v) => guarded((p) => p.volume(v * 100)),
          failureMessage: mediaState == RaftInlineMediaState.failed
              ? mediaFailureMessage(context, failure, video: false)
              : null,
          onRetry: failedActions.retry ? () => unawaited(retry()) : null,
          onNetworkSettings: failedActions.networkSettings
              ? widget.onNetworkSettings
              : null,
        );

  MediaFailureActions get failedActions =>
      mediaState == RaftInlineMediaState.failed
      ? MediaFailureActions.of(failure)
      : const MediaFailureActions();

  Future<void> retry() async {
    playRequested = true;
    await retryMedia();
  }
}
