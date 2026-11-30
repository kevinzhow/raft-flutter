import 'dart:typed_data';

import 'package:universal_platform/universal_platform.dart';

import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/media/media.dart';
import 'package:media_kit/src/models/audio_device.dart';
import 'package:media_kit/src/models/player_state.dart';
import 'package:media_kit/src/models/playlist_mode.dart';
import 'package:media_kit/src/models/player_stream.dart';

import 'package:media_kit/src/player/native/player/player.dart';
import 'package:media_kit/src/player/web/player/player.dart';
import 'package:media_kit/src/player/platform_player.dart';

class Player {
  Player({
    PlayerConfiguration configuration = const PlayerConfiguration(),
    PlatformPlayer? platformPlayer,
  }) {
    if (platformPlayer != null) {
      platform = platformPlayer;
    } else if (UniversalPlatform.isWindows) {
      platform = NativePlayer(configuration: configuration);
    } else if (UniversalPlatform.isLinux) {
      platform = NativePlayer(configuration: configuration);
    } else if (UniversalPlatform.isMacOS) {
      platform = NativePlayer(configuration: configuration);
    } else if (UniversalPlatform.isIOS) {
      platform = NativePlayer(configuration: configuration);
    } else if (UniversalPlatform.isAndroid) {
      platform = NativePlayer(configuration: configuration);
    } else if (UniversalPlatform.isWeb) {
      platform = WebPlayer(configuration: configuration);
    }
  }

  PlatformPlayer? platform;

  PlayerState get state => platform!.state;

  PlayerStream get stream => platform!.stream;

  @Deprecated('Use [stream] instead')
  PlayerStream get streams => stream;

  Future<void> dispose() async {
    return platform?.dispose();
  }

  Future<void> open(Playable playable, {bool play = true}) async {
    return platform?.open(playable, play: play);
  }

  Future<void> stop() async {
    return platform?.stop();
  }

  Future<void> play() async {
    return platform?.play();
  }

  Future<void> pause() async {
    return platform?.pause();
  }

  Future<void> playOrPause() async {
    return platform?.playOrPause();
  }

  Future<void> add(Media media) async {
    return platform?.add(media);
  }

  Future<void> remove(int index) async {
    return platform?.remove(index);
  }

  Future<void> next() async {
    return platform?.next();
  }

  Future<void> previous() async {
    return platform?.previous();
  }

  Future<void> jump(int index) async {
    return platform?.jump(index);
  }

  Future<void> move(int from, int to) async {
    return platform?.move(from, to);
  }

  Future<void> seek(Duration duration) async {
    return platform?.seek(duration);
  }

  Future<void> setPlaylistMode(PlaylistMode playlistMode) async {
    return platform?.setPlaylistMode(playlistMode);
  }

  Future<void> setVolume(double volume) async {
    return platform?.setVolume(volume);
  }

  Future<void> setRate(double rate) async {
    return platform?.setRate(rate);
  }

  Future<void> setPitch(double pitch) async {
    return platform?.setPitch(pitch);
  }

  Future<void> setShuffle(bool shuffle) async {
    return platform?.setShuffle(shuffle);
  }

  Future<void> setAudioDevice(AudioDevice audioDevice) async {
    return platform?.setAudioDevice(audioDevice);
  }

  Future<void> setVideoTrack(VideoTrack track) async {
    return platform?.setVideoTrack(track);
  }

  Future<void> setAudioTrack(AudioTrack track) async {
    return platform?.setAudioTrack(track);
  }

  Future<void> setSubtitleTrack(SubtitleTrack track) async {
    return platform?.setSubtitleTrack(track);
  }

  Future<Uint8List?> screenshot({
    String? format = 'image/jpeg',
    bool includeLibassSubtitles = false,
  }) async {
    return platform?.screenshot(
      format: format,
      includeLibassSubtitles: includeLibassSubtitles,
    );
  }

  Future<int> get handle {
    final result = platform?.handle;
    return result!;
  }
}
