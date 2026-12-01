import 'package:collection/collection.dart';

abstract class _Track {
  final String id;
  final String? title, language, codec, decoder, channels;
  final bool? image, albumart, isDefault;
  final int? w, h, channelscount, samplerate, bitrate, rotate, audiochannels;
  final double? fps, par;

  const _Track(
    this.id,
    this.title,
    this.language, {
    this.image,
    this.albumart,
    this.isDefault,
    this.codec,
    this.decoder,
    this.w,
    this.h,
    this.channelscount,
    this.channels,
    this.samplerate,
    this.fps,
    this.bitrate,
    this.rotate,
    this.par,
    this.audiochannels,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (runtimeType == other.runtimeType && other is _Track && id == other.id);

  @override
  int get hashCode =>
      (this is VideoTrack
          ? 1
          : this is AudioTrack
          ? 2
          : this is SubtitleTrack
          ? 3
          : 0) ^
      id.hashCode;

  @override
  String toString() =>
      '$runtimeType($id, $title, $language, image: $image, albumart: $albumart, isDefault: $isDefault, codec: $codec, decoder: $decoder, w: $w, h: $h, channelscount: $channelscount, channels: $channels, samplerate: $samplerate, fps: $fps, bitrate: $bitrate, rotate: $rotate, par: $par, audiochannels: $audiochannels)';
}

class VideoTrack extends _Track {
  const VideoTrack(
    super.id,
    super.title,
    super.language, {
    super.image,
    super.albumart,
    super.isDefault,
    super.codec,
    super.decoder,
    super.w,
    super.h,
    super.channelscount,
    super.channels,
    super.samplerate,
    super.fps,
    super.bitrate,
    super.rotate,
    super.par,
    super.audiochannels,
  });
  factory VideoTrack.no() => const VideoTrack('no', null, null);
  factory VideoTrack.auto() => const VideoTrack('auto', null, null);
}

class AudioTrack extends _Track {
  final bool uri;
  const AudioTrack(
    super.id,
    super.title,
    super.language, {
    super.image,
    super.albumart,
    super.isDefault,
    super.codec,
    super.decoder,
    super.w,
    super.h,
    super.channelscount,
    super.channels,
    super.samplerate,
    super.fps,
    super.bitrate,
    super.rotate,
    super.par,
    super.audiochannels,
    this.uri = false,
  });
  factory AudioTrack.no() => const AudioTrack('no', null, null);
  factory AudioTrack.auto() => const AudioTrack('auto', null, null);
  factory AudioTrack.uri(String uri, {String? title, String? language}) =>
      AudioTrack(uri, title, language, uri: true);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AudioTrack && id == other.id && uri == other.uri);
  @override
  int get hashCode => 0x3 ^ id.hashCode ^ uri.hashCode;
}

class SubtitleTrack extends _Track {
  final bool uri, data;
  const SubtitleTrack(
    super.id,
    super.title,
    super.language, {
    super.image,
    super.albumart,
    super.isDefault,
    super.codec,
    super.decoder,
    super.w,
    super.h,
    super.channelscount,
    super.channels,
    super.samplerate,
    super.fps,
    super.bitrate,
    super.rotate,
    super.par,
    super.audiochannels,
    this.uri = false,
    this.data = false,
  });
  factory SubtitleTrack.no() => const SubtitleTrack('no', null, null);
  factory SubtitleTrack.auto() => const SubtitleTrack('auto', null, null);
  factory SubtitleTrack.uri(String uri, {String? title, String? language}) =>
      SubtitleTrack(uri, title, language, uri: true);
  factory SubtitleTrack.data(String data, {String? title, String? language}) =>
      SubtitleTrack(data, title, language, data: true);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SubtitleTrack &&
          id == other.id &&
          uri == other.uri &&
          data == other.data);
  @override
  int get hashCode => 0x3 ^ id.hashCode ^ uri.hashCode ^ data.hashCode;
}

class Track {
  final VideoTrack video;
  final AudioTrack audio;
  final SubtitleTrack subtitle;
  const Track({
    this.video = const VideoTrack('auto', null, null),
    this.audio = const AudioTrack('auto', null, null),
    this.subtitle = const SubtitleTrack('auto', null, null),
  });
  Track copyWith({
    VideoTrack? video,
    AudioTrack? audio,
    SubtitleTrack? subtitle,
  }) => Track(
    video: video ?? this.video,
    audio: audio ?? this.audio,
    subtitle: subtitle ?? this.subtitle,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Track &&
          video == other.video &&
          audio == other.audio &&
          subtitle == other.subtitle);
  @override
  int get hashCode => video.hashCode ^ audio.hashCode ^ subtitle.hashCode;
  @override
  String toString() =>
      'Track(video: $video, audio: $audio, subtitle: $subtitle)';
}

class Tracks {
  final List<VideoTrack> video;
  final List<AudioTrack> audio;
  final List<SubtitleTrack> subtitle;
  const Tracks({
    this.video = const [
      VideoTrack('auto', null, null),
      VideoTrack('no', null, null),
    ],
    this.audio = const [
      AudioTrack('auto', null, null),
      AudioTrack('no', null, null),
    ],
    this.subtitle = const [
      SubtitleTrack('auto', null, null),
      SubtitleTrack('no', null, null),
    ],
  });
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is Tracks &&
          const ListEquality().equals(video, other.video) &&
          const ListEquality().equals(audio, other.audio) &&
          const ListEquality().equals(subtitle, other.subtitle));
  @override
  int get hashCode =>
      const ListEquality().hash(video) ^
      const ListEquality().hash(audio) ^
      const ListEquality().hash(subtitle);
  @override
  String toString() =>
      'Tracks(video: $video, audio: $audio, subtitle: $subtitle)';
}
