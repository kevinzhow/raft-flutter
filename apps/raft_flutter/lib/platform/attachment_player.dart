import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:raft_client/system_proxy.dart';

import 'attachment_player_log.dart';
import 'media_failure.dart';
import 'media_probe.dart';
import 'video_cache.dart';

const Duration kLoopingVideoMaxDuration = Duration(seconds: 60);

bool loopsAtEnd(Duration length) =>
    length > Duration.zero && length <= kLoopingVideoMaxDuration;

class AttachmentPlayback {
  const AttachmentPlayback({
    this.playing = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 100,
    this.error = false,
    this.hasFrame = false,
    this.buffering = false,
    this.videoSize,
    this.failure,
  });

  final bool playing, error, hasFrame, buffering;

  final Size? videoSize;

  final MediaFailure? failure;
  final Duration position, duration;
  final double volume;
}

class AttachmentSource {
  const AttachmentSource.file(File this.file)
    : url = null,
      headers = const {},
      refresh = null,
      cacheKey = null,
      cacheAccount = null,
      start = Duration.zero;

  const AttachmentSource.network(
    Uri this.url, {
    this.headers = const {},
    this.refresh,
    this.start = Duration.zero,
    this.cacheKey,
    this.cacheAccount,
  }) : file = null;

  final File? file;
  final Uri? url;
  final Map<String, String> headers;
  final Future<Uri> Function()? refresh;
  final Duration start;

  final String? cacheKey;
  final VideoCacheAccount? cacheAccount;
  bool get isNetwork => url != null;

  AttachmentSource resigned(Uri url, {required Duration start}) =>
      AttachmentSource.network(
        url,
        headers: headers,
        start: start,
        cacheKey: cacheKey,
        cacheAccount: cacheAccount,
      );
}

abstract interface class AttachmentPlayer {
  Stream<AttachmentPlayback> get changes;

  AttachmentPlayback get playback;

  bool get usesPlatformView;
  Widget video();
  Future<void> open(AttachmentSource source);
  Future<void> toggle();
  Future<void> pause();
  Future<void> seek(Duration value);
  Future<void> volume(double value);
  Future<void> dispose();
}

class NativeAttachmentPlayer implements AttachmentPlayer {
  NativeAttachmentPlayer({
    bool video = true,
    this.maxVideoSize = const Size(1920, 1080),
    this.transparentVideo = false,
  }) {
    MediaKit.ensureInitialized();
    hwdecRequested =
        parseLinuxHwdec(Platform.environment[linuxHwdecVariable]) ?? 'no';
    player = Player(
      configuration: const PlayerConfiguration(
        protocolWhitelist: ['file', 'http', 'https', 'tcp', 'tls', 'crypto'],
        libass: false,
        logLevel: MPVLogLevel.warn,
      ),
    );
    controller = video
        ? VideoController(
            player,
            configuration: Platform.isLinux
                ? VideoControllerConfiguration(
                    enableHardwareAcceleration: false,
                    hwdec: hwdecRequested,
                  )
                : const VideoControllerConfiguration(),
          )
        : null;
    for (final stream in <Stream<dynamic>>[
      player.stream.playing,
      player.stream.position,
      player.stream.duration,
      player.stream.volume,
      player.stream.width,
      player.stream.height,
      player.stream.buffering,
    ]) {
      subscriptions.add(stream.listen((_) => publish()));
    }
    if (controller != null) {
      if (Platform.isLinux) {
        for (final stream in <Stream<int?>>[
          player.stream.width,
          player.stream.height,
        ]) {
          subscriptions.add(stream.listen((_) => fitSurface()));
        }
      }
      unawaited(
        controller!.waitUntilFirstFrameRendered.then((_) {
          hasFrame = true;
          publish();
          if (Platform.isLinux) unawaited(logDecoder());
        }, onError: (_) {}),
      );
    }
    if (controller != null) {
      subscriptions.add(player.stream.duration.listen(_loopShortClip));
    }
    subscriptions.add(player.stream.error.listen((text) => _remember(text)));
    subscriptions.add(
      player.stream.log.listen((event) {
        final line = limiter.admit(
          formatMediaLog(event.level, event.prefix, event.text),
        );
        if (line != null) _writeLog(line);
        if (_evidence(event.prefix)) _remember(event.text);
        if (isPlaybackFailure(
          event.level,
          event.prefix,
          event.text,
          video: controller != null,
        )) {
          unawaited(onFailure());
        }
      }),
    );
  }

  @visibleForTesting
  static String loopFileFor(Duration length) =>
      loopsAtEnd(length) ? 'inf' : 'no';

  Future<void> _loopShortClip(Duration length) async {
    if (closed || length <= Duration.zero) return;
    final native = player.platform;
    if (native is! NativePlayer) return;
    try {
      await native.setProperty('loop-file', loopFileFor(length));
    } on Object {
      // Looping is a nicety; playback goes on without it.
    }
  }

  final recent = <String>[];

  static bool _evidence(String prefix) =>
      prefix == 'ffmpeg' ||
      prefix == 'stream' ||
      prefix == 'file' ||
      prefix == 'demux' ||
      prefix == 'cplayer' ||
      prefix.startsWith('lavf');

  void _remember(String text) {
    if (recent.length >= 24) recent.removeAt(0);
    recent.add(text);
  }

  bool diagnosing = false;

  int attempt = 0;
  int? queuedAttempt;

  MediaFailure? failure;

  @visibleForTesting
  Future<void> onFailure() async {
    if (failed || closed) return;
    if (diagnosing) {
      queuedAttempt = attempt;
      return;
    }
    diagnosing = true;
    final handled = attempt;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      if (closed) return;
      final current = source;
      final network = current != null && current.isNetwork;
      final found = await MediaDiagnosis.diagnose(
        text: recent.join('\n'),
        url: network ? current.url : null,
        headers: network ? current.headers : const {},
        playerFollowsApp: true,
        started: player.state.position > Duration.zero,
      );
      if (closed) return;
      _writeLog('raft.media: playback failed ${found.logLine}');
      if (found.worthResigning && current?.refresh != null && !refreshed) {
        if (await refreshExpired()) return;
      }
      failure = found;
      publish(error: true);
    } finally {
      diagnosing = false;
      if (queuedAttempt != null &&
          queuedAttempt != handled &&
          queuedAttempt == attempt &&
          !failed &&
          !closed) {
        queuedAttempt = null;
        unawaited(onFailure());
      }
    }
  }

  final limiter = MediaLogLimiter();
  static void _writeLog(String line) {
    try {
      stderr.writeln(line);
    } on Object {
      // stderr may be closed (detached GUI session); logging is best effort.
    }
  }

  late final String hwdecRequested;

  Future<void> logDecoder() async {
    final native = player.platform;
    if (closed || native is! NativePlayer) return;
    try {
      if ((player.state.width ?? 0) <= 0) {
        await player.stream.width
            .firstWhere((w) => (w ?? 0) > 0)
            .timeout(const Duration(seconds: 20));
      }
      Future<String?> read(String name) async {
        try {
          return await native.getProperty(name, waitForInitialization: false);
        } on Object {
          return null;
        }
      }

      final current = await read('hwdec-current');
      final codec = await read('video-format');
      if (closed) return;
      _writeLog(
        formatHwdecLog(
          requested: hwdecRequested,
          current: current,
          codec: codec,
          width: player.state.width,
          height: player.state.height,
        ),
      );
    } on Object {
      // Diagnostics only.
    }
  }

  late final Player player;
  late final VideoController? controller;
  final Size maxVideoSize;

  final bool transparentVideo;
  bool hasFrame = false;
  Size? surface;

  static Size? fitted(int? width, int? height, Size bound) {
    if (width == null || height == null || width <= 0 || height <= 0) {
      return null;
    }
    final scale = [
      1.0,
      bound.width / width,
      bound.height / height,
    ].reduce((a, b) => a < b ? a : b);
    return Size(
      (width * scale).roundToDouble().clamp(2, double.infinity),
      (height * scale).roundToDouble().clamp(2, double.infinity),
    );
  }

  void fitSurface() {
    if (closed) return;
    final size = fitted(player.state.width, player.state.height, maxVideoSize);
    if (size == null || size == surface) return;
    surface = size;
    unawaited(() async {
      try {
        await controller!.setSize(
          width: size.width.round(),
          height: size.height.round(),
        );
        if (!closed && !player.state.playing) await player.seek(Duration.zero);
      } catch (_) {}
    }());
  }

  final output = StreamController<AttachmentPlayback>.broadcast();
  final subscriptions = <StreamSubscription<dynamic>>[];
  bool closed = false, failed = false;
  void publish({bool error = false}) {
    if (closed) return;
    failed = failed || error;
    output.add(
      AttachmentPlayback(
        playing: player.state.playing,
        position: player.state.position,
        duration: player.state.duration,
        volume: player.state.volume,
        error: failed,
        hasFrame: hasFrame,
        buffering: player.state.buffering,
        videoSize: _videoSize(),
        failure: failed ? failure : null,
      ),
    );
  }

  Size? _videoSize() {
    final w = player.state.width, h = player.state.height;
    return w == null || h == null || w <= 0 || h <= 0
        ? null
        : Size(w.toDouble(), h.toDouble());
  }

  @override
  Stream<AttachmentPlayback> get changes => output.stream;
  @override
  AttachmentPlayback get playback => AttachmentPlayback(
    playing: player.state.playing,
    position: player.state.position,
    duration: player.state.duration,
    volume: player.state.volume,
    error: failed,
    hasFrame: hasFrame,
    buffering: player.state.buffering,
    videoSize: _videoSize(),
    failure: failed ? failure : null,
  );
  @override
  bool get usesPlatformView => false;
  @override
  Widget video() => Video(
    controller: controller!,
    // ds-allow: native video surface backdrop, not themed UI
    fill: transparentVideo ? const Color(0x00000000) : const Color(0xFF000000),
    controls: NoVideoControls,
    pauseUponEnteringBackgroundMode: true,
    resumeUponEnteringForegroundMode: false,
  );
  AttachmentSource? source;
  bool refreshed = false;

  @override
  Future<void> open(AttachmentSource source) async {
    this.source = source;
    refreshed = false;
    failure = null;
    attempt++;
    recent.clear();
    final native = player.platform;
    final mine = attempt;
    final routed = controller == null ? source : await VideoCache.route(source);
    if (closed || mine != attempt) return;
    final cached = !identical(routed, source);
    final target = source.isNetwork ? routed.url.toString() : source.file!.path;
    if (native is NativePlayer) {
      for (final property in const [
        'cache-on-disk',
        'access-references',
        'load-scripts',
        'ytdl',
        'sub-auto',
        'audio-file-auto',
        'autoload-files',
      ]) {
        await native.setProperty(property, 'no');
      }
      await native.setProperty('cache', source.isNetwork ? 'yes' : 'no');
      if (source.isNetwork) {
        await native.setProperty(
          'demuxer-max-bytes',
          '${maxVideoSize.width > 1000 ? 64 : 32}MiB',
        );
        await native.setProperty('demuxer-max-back-bytes', '8MiB');
        if (cached) {
          await native.setProperty('http-proxy', '');
          await native.setProperty('stream-lavf-o', 'http_proxy=');
          await native.setProperty('http-header-fields', '');
        } else {
          final u = source.url!;
          await native.setProperty('http-proxy', httpProxyFor(u));
          await native.setProperty('stream-lavf-o', lavfOptionsFor(u));
          await native.setProperty(
            'http-header-fields',
            source.headers.entries.map((e) => '${e.key}: ${e.value}').join(','),
          );
        }
      }
      await native.setProperty(
        'start',
        source.start > Duration.zero
            ? '${source.start.inMilliseconds / 1000}'
            : 'none',
      );
      await native.setProperty('pause', 'yes');
      await native.setProperty('loop-file', 'no');
      await native.command(['loadfile', target, 'replace']);
      return;
    }
    await player.open(
      Media(
        source.isNetwork ? target : source.file!.uri.toString(),
        httpHeaders: source.headers.isEmpty ? null : source.headers,
        start: source.start > Duration.zero ? source.start : null,
      ),
      play: false,
    );
  }

  @visibleForTesting
  static String httpProxyFor(Uri url) {
    final decision = SystemProxy.instance.findProxyForClient(url);
    for (final part in decision.split(';')) {
      final entry = part.trim();
      if (entry.toUpperCase().startsWith('PROXY ')) {
        return 'http://${entry.substring(6).trim()}';
      }
      if (entry.toUpperCase() == 'DIRECT') return '';
    }
    return '';
  }

  @visibleForTesting
  static String lavfOptionsFor(Uri url) =>
      httpProxyFor(url).isEmpty ? 'http_proxy=' : '';

  @visibleForTesting
  static Duration resignPosition(Duration position, Duration start) =>
      position > Duration.zero ? position : start;

  Future<bool> refreshExpired() async {
    final current = source;
    final refresh = current?.refresh;
    if (closed ||
        current == null ||
        !current.isNetwork ||
        refresh == null ||
        refreshed) {
      return false;
    }
    refreshed = true;
    try {
      final url = await refresh();
      if (closed) return false;
      final at = resignPosition(player.state.position, current.start);
      failed = false;
      await open(current.resigned(url, start: at));
      refreshed = true;
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> toggle() => player.playOrPause();
  @override
  Future<void> pause() => player.pause();
  @override
  Future<void> seek(Duration value) => player.seek(value);
  @override
  Future<void> volume(double value) => player.setVolume(value);
  @override
  Future<void> dispose() async {
    if (closed) return;
    closed = true;
    for (final s in subscriptions) {
      await s.cancel();
    }
    await player.dispose();
    await output.close();
  }
}
