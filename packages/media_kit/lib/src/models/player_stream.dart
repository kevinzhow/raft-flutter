import 'package:media_kit/src/models/audio_device.dart';
import 'package:media_kit/src/models/audio_params.dart';
import 'package:media_kit/src/models/player_log.dart';
import 'package:media_kit/src/models/playlist.dart';
import 'package:media_kit/src/models/playlist_mode.dart';
import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/models/video_params.dart';

class PlayerStream {
  final Stream<Playlist> playlist;
  final Stream<bool> playing, completed, buffering, shuffle;
  final Stream<Duration> position, duration, buffer;
  final Stream<double> volume, rate, pitch, bufferingPercentage;
  final Stream<PlaylistMode> playlistMode;
  final Stream<AudioParams> audioParams;
  final Stream<VideoParams> videoParams;
  final Stream<double?> audioBitrate;
  final Stream<AudioDevice> audioDevice;
  final Stream<List<AudioDevice>> audioDevices;
  final Stream<Track> track;
  final Stream<Tracks> tracks;
  final Stream<int?> width, height;
  final Stream<List<String>> subtitle;
  final Stream<PlayerLog> log;
  final Stream<String> error;

  const PlayerStream(
    this.playlist,
    this.playing,
    this.completed,
    this.position,
    this.duration,
    this.volume,
    this.rate,
    this.pitch,
    this.buffering,
    this.bufferingPercentage,
    this.buffer,
    this.playlistMode,
    this.shuffle,
    this.audioParams,
    this.videoParams,
    this.audioBitrate,
    this.audioDevice,
    this.audioDevices,
    this.track,
    this.tracks,
    this.width,
    this.height,
    this.subtitle,
    this.log,
    this.error,
  );
}
