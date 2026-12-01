import 'dart:typed_data';

import 'package:universal_platform/universal_platform.dart';

import 'package:media_kit/src/models/audio_device.dart';
import 'package:media_kit/src/models/media/media.dart';
import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/player_state.dart';
import 'package:media_kit/src/models/player_stream.dart';
import 'package:media_kit/src/models/playlist_mode.dart';
import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/player/native/player/player.dart';
import 'package:media_kit/src/player/platform_player.dart';
import 'package:media_kit/src/player/web/player/player.dart';

class Player {
  Player({
    PlayerConfiguration configuration = const PlayerConfiguration(),
    PlatformPlayer? platformPlayer,
  }) : platform =
           platformPlayer ??
           (UniversalPlatform.isWeb
               ? WebPlayer(configuration: configuration)
               : UniversalPlatform.isWindows ||
                     UniversalPlatform.isLinux ||
                     UniversalPlatform.isMacOS ||
                     UniversalPlatform.isIOS ||
                     UniversalPlatform.isAndroid
               ? NativePlayer(configuration: configuration)
               : null);

  PlatformPlayer? platform;
  PlayerState get state => platform!.state;
  PlayerStream get stream => platform!.stream;
  @Deprecated('Use [stream] instead')
  PlayerStream get streams => stream;
  Future<void> dispose() async => platform?.dispose();
  Future<void> open(Playable playable, {bool play = true}) async =>
      platform?.open(playable, play: play);
  Future<void> stop() async => platform?.stop();
  Future<void> play() async => platform?.play();
  Future<void> pause() async => platform?.pause();
  Future<void> playOrPause() async => platform?.playOrPause();
  Future<void> add(Media media) async => platform?.add(media);
  Future<void> remove(int index) async => platform?.remove(index);
  Future<void> next() async => platform?.next();
  Future<void> previous() async => platform?.previous();
  Future<void> jump(int index) async => platform?.jump(index);
  Future<void> move(int from, int to) async => platform?.move(from, to);
  Future<void> seek(Duration duration) async => platform?.seek(duration);
  Future<void> setPlaylistMode(PlaylistMode playlistMode) async =>
      platform?.setPlaylistMode(playlistMode);
  Future<void> setVolume(double volume) async => platform?.setVolume(volume);
  Future<void> setRate(double rate) async => platform?.setRate(rate);
  Future<void> setPitch(double pitch) async => platform?.setPitch(pitch);
  Future<void> setShuffle(bool shuffle) async => platform?.setShuffle(shuffle);
  Future<void> setAudioDevice(AudioDevice audioDevice) async =>
      platform?.setAudioDevice(audioDevice);
  Future<void> setVideoTrack(VideoTrack track) async =>
      platform?.setVideoTrack(track);
  Future<void> setAudioTrack(AudioTrack track) async =>
      platform?.setAudioTrack(track);
  Future<void> setSubtitleTrack(SubtitleTrack track) async =>
      platform?.setSubtitleTrack(track);
  Future<Uint8List?> screenshot({
    String? format = 'image/jpeg',
    bool includeLibassSubtitles = false,
  }) async => platform?.screenshot(
    format: format,
    includeLibassSubtitles: includeLibassSubtitles,
  );
  Future<int> get handle => platform!.handle;
}
