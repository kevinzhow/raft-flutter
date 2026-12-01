import 'dart:async';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:meta/meta.dart';

import 'package:media_kit/src/models/audio_device.dart';
import 'package:media_kit/src/models/audio_params.dart';
import 'package:media_kit/src/models/media/media.dart';
import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/player_log.dart';
import 'package:media_kit/src/models/player_state.dart';
import 'package:media_kit/src/models/player_stream.dart';
import 'package:media_kit/src/models/playlist.dart';
import 'package:media_kit/src/models/playlist_mode.dart';
import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/models/video_params.dart';

abstract class PlatformPlayer {
  PlatformPlayer({required this.configuration});

  final PlayerConfiguration configuration;
  late PlayerState state = PlayerState();
  late PlayerStream stream = PlayerStream(
    playlistController.stream.distinct(),
    playingController.stream.distinct(),
    completedController.stream.distinct(),
    positionController.stream.distinct(),
    durationController.stream.distinct(),
    volumeController.stream.distinct(),
    rateController.stream.distinct(),
    pitchController.stream.distinct(),
    bufferingController.stream.distinct(),
    bufferingPercentageController.stream.distinct(),
    bufferController.stream.distinct(),
    playlistModeController.stream.distinct(),
    shuffleController.stream.distinct(),
    audioParamsController.stream,
    videoParamsController.stream,
    audioBitrateController.stream.distinct(),
    audioDeviceController.stream.distinct(),
    audioDevicesController.stream.distinct(const ListEquality().equals),
    trackController.stream.distinct(),
    tracksController.stream.distinct(),
    widthController.stream.distinct(),
    heightController.stream.distinct(),
    subtitleController.stream.distinct(const ListEquality().equals),
    logController.stream.distinct(),
    errorController.stream,
  );

  @mustCallSuper
  Future<void> dispose() async {
    await Future.wait([
      playlistController.close(),
      playingController.close(),
      completedController.close(),
      positionController.close(),
      durationController.close(),
      volumeController.close(),
      rateController.close(),
      pitchController.close(),
      bufferingController.close(),
      bufferingPercentageController.close(),
      bufferController.close(),
      playlistModeController.close(),
      shuffleController.close(),
      audioParamsController.close(),
      videoParamsController.close(),
      audioBitrateController.close(),
      audioDeviceController.close(),
      audioDevicesController.close(),
      trackController.close(),
      tracksController.close(),
      widthController.close(),
      heightController.close(),
      subtitleController.close(),
      logController.close(),
      errorController.close(),
    ]);
    for (final callback in release) {
      try {
        await callback();
      } catch (e, s) {
        print('$e\n$s');
      }
    }
  }

  Never _unimpl(String m) =>
      throw UnimplementedError('[PlatformPlayer.$m] is not implemented');
  Future<void> open(Playable playable, {bool play = true}) => _unimpl('open');
  Future<void> stop() => _unimpl('stop');
  Future<void> play() => _unimpl('play');
  Future<void> pause() => _unimpl('pause');
  Future<void> playOrPause() => _unimpl('playOrPause');
  Future<void> add(Media media) => _unimpl('add');
  Future<void> remove(int index) => _unimpl('remove');
  Future<void> next() => _unimpl('next');
  Future<void> previous() => _unimpl('previous');
  Future<void> jump(int index) => _unimpl('jump');
  Future<void> move(int from, int to) => _unimpl('move');
  Future<void> seek(Duration duration) => _unimpl('seek');
  Future<void> setPlaylistMode(PlaylistMode playlistMode) =>
      _unimpl('setPlaylistMode');
  Future<void> setVolume(double volume) => _unimpl('volume');
  Future<void> setRate(double rate) => _unimpl('rate');
  Future<void> setPitch(double pitch) => _unimpl('pitch');
  Future<void> setShuffle(bool shuffle) => _unimpl('shuffle');
  Future<void> setAudioDevice(AudioDevice audioDevice) =>
      _unimpl('setAudioDevice');
  Future<void> setVideoTrack(VideoTrack track) => _unimpl('setVideoTrack');
  Future<void> setAudioTrack(AudioTrack track) => _unimpl('setAudioTrack');
  Future<void> setSubtitleTrack(SubtitleTrack track) =>
      _unimpl('setSubtitleTrack');
  Future<Uint8List?> screenshot({
    String? format = 'image/jpeg',
    bool includeLibassSubtitles = false,
  }) async => _unimpl('screenshot');
  Future<int> get handle => _unimpl('handle');

  @protected
  final playlistController = StreamController<Playlist>.broadcast();
  @protected
  final playingController = StreamController<bool>.broadcast(),
      completedController = StreamController<bool>.broadcast(),
      bufferingController = StreamController<bool>.broadcast(),
      shuffleController = StreamController<bool>.broadcast();
  @protected
  final positionController = StreamController<Duration>.broadcast(),
      durationController = StreamController<Duration>.broadcast(),
      bufferController = StreamController<Duration>.broadcast();
  @protected
  final volumeController = StreamController<double>.broadcast(),
      rateController = StreamController<double>.broadcast(),
      pitchController = StreamController<double>.broadcast(),
      bufferingPercentageController = StreamController<double>.broadcast();
  @protected
  final playlistModeController = StreamController<PlaylistMode>.broadcast();
  @protected
  final logController = StreamController<PlayerLog>.broadcast();
  @protected
  final errorController = StreamController<String>.broadcast();
  @protected
  final audioParamsController = StreamController<AudioParams>.broadcast();
  @protected
  final videoParamsController = StreamController<VideoParams>.broadcast();
  @protected
  final audioBitrateController = StreamController<double?>.broadcast();
  @protected
  final audioDeviceController = StreamController<AudioDevice>.broadcast();
  @protected
  final audioDevicesController =
      StreamController<List<AudioDevice>>.broadcast();
  @protected
  final trackController = StreamController<Track>.broadcast();
  @protected
  final tracksController = StreamController<Tracks>.broadcast();
  @protected
  final widthController = StreamController<int?>.broadcast(),
      heightController = StreamController<int?>.broadcast();
  @protected
  final subtitleController = StreamController<List<String>>.broadcast();

  final Completer<void> completer = Completer<void>(),
      videoControllerCompleter = Completer<void>();
  Future<void> get waitForPlayerInitialization => completer.future;
  bool isVideoControllerAttached = false;
  Future<void> get waitForVideoControllerInitializationIfAttached =>
      isVideoControllerAttached
      ? videoControllerCompleter.future
      : Future.value(null);
  final List<Future<void> Function()> release = [];
}

class PlayerConfiguration {
  final String? vo, libassAndroidFont, libassAndroidFontName;
  final bool osc, pitch, muted, async, libass;
  final String title;
  final void Function()? ready;
  final MPVLogLevel logLevel;
  final int bufferSize;
  final List<String> protocolWhitelist;

  const PlayerConfiguration({
    this.vo = 'null',
    this.osc = false,
    this.pitch = false,
    this.title = 'package:media_kit',
    this.ready,
    this.muted = false,
    this.async = true,
    this.libass = false,
    this.libassAndroidFont,
    this.libassAndroidFontName,
    this.logLevel = MPVLogLevel.error,
    this.bufferSize = 32 * 1024 * 1024,
    this.protocolWhitelist = const [
      'udp',
      'rtp',
      'tcp',
      'tls',
      'data',
      'file',
      'http',
      'https',
      'crypto',
    ],
  });
}

enum MPVLogLevel { error, warn, info, v, debug, trace }
