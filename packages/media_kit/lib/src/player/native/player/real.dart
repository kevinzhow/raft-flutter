import 'dart:async';
import 'dart:collection';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:image/image.dart';
import 'package:meta/meta.dart';
import 'package:safe_local_storage/safe_local_storage.dart';
import 'package:synchronized/synchronized.dart';
import 'package:uri_parser/uri_parser.dart';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart' as generated;
import 'package:media_kit/src/models/audio_device.dart';
import 'package:media_kit/src/models/audio_params.dart';
import 'package:media_kit/src/models/media/media.dart';
import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/player_log.dart';
import 'package:media_kit/src/models/player_state.dart';
import 'package:media_kit/src/models/playlist.dart';
import 'package:media_kit/src/models/playlist_mode.dart';
import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/models/video_params.dart';
import 'package:media_kit/src/player/native/core/fallback_bitrate_handler.dart';
import 'package:media_kit/src/player/native/core/initializer.dart';
import 'package:media_kit/src/player/native/core/native_library.dart';
import 'package:media_kit/src/player/native/utils/isolates.dart';
import 'package:media_kit/src/player/native/utils/native_reference_holder.dart';
import 'package:media_kit/src/player/native/utils/temp_file.dart';
import 'package:media_kit/src/player/platform_player.dart';

void nativeEnsureInitialized({String? libmpv}) {
  NativeLibrary.ensureInitialized(libmpv: libmpv);
  NativeReferenceHolder.ensureInitialized((references) async {
    if (references.isEmpty) return;
    const tag = NativeReferenceHolder.kTag;
    print(
      '$tag Found ${references.length} reference(s).\n$tag Disposing:\n${references.map((e) => e.address).join('\n')}',
    );
    final mpv = generated.MPV(DynamicLibrary.open(NativeLibrary.path));
    final cmd = 'quit'.toNativeUtf8();
    try {
      for (final ref in references) {
        mpv.mpv_command_string(ref.cast(), cmd.cast());
      }
    } finally {
      calloc.free(cmd);
    }
  });
}

class NativePlayer extends PlatformPlayer {
  NativePlayer({required super.configuration})
    : mpv = generated.MPV(DynamicLibrary.open(NativeLibrary.path)) {
    future = _create()
      ..then((_) {
        try {
          configuration.ready?.call();
        } catch (_) {}
      });
  }

  Future<T> _run<T>(bool synchronized, Future<T> Function() fn) {
    Future<T> wrapped() async {
      await _ready();
      return fn();
    }

    return synchronized ? lock.synchronized(wrapped) : wrapped();
  }

  Future<void> _ready([bool wait = true]) async {
    if (disposed) throw AssertionError('[Player] has been disposed');
    if (wait) {
      await waitForPlayerInitialization;
      await waitForVideoControllerInitializationIfAttached;
    }
  }

  void _emit<T>(StreamController<T> c, T v) {
    if (!c.isClosed) c.add(v);
  }

  void _setPropStrSync(String property, String value) {
    final p = property.toNativeUtf8(), v = value.toNativeUtf8();
    try {
      mpv.mpv_set_property_string(ctx, p.cast(), v.cast());
    } finally {
      calloc.free(p);
      calloc.free(v);
    }
  }

  @override
  Future<void> dispose({bool synchronized = true}) =>
      _run(synchronized, () async {
        await NativeReferenceHolder.instance.remove(ctx);
        await stop(notify: false, synchronized: false);
        disposed = true;
        await super.dispose();
        Initializer(mpv).dispose(ctx);
        Future.delayed(
          const Duration(seconds: 5),
          () => mpv.mpv_terminate_destroy(ctx),
        );
      });

  @override
  Future<void> open(
    Playable playable, {
    bool play = true,
    bool synchronized = true,
  }) => _run(synchronized, () async {
    final (int index, List<Media> playlist) = switch (playable) {
      Media() => (0, [playable]),
      Playlist() => (playable.index, [...playable.medias]),
      _ => (-1, <Media>[]),
    };
    current = playlist;
    final pl = Playlist(playlist, index: index);
    state = state.copyWith(playlist: pl);
    _emit(playlistController, pl);
    await stop(open: true, synchronized: false);
    await _setPropertyFlag('pause', true);
    if (playlist.any((m) => m.uri.startsWith('fd://'))) {
      for (final m in playlist) {
        await _command(['loadfile', _sanitizeUri(m.uri), 'append']);
      }
    } else {
      final file = await TempFile.create();
      await file.write_(playlist.map((m) => '${_sanitizeUri(m.uri)}\n').join());
      await _command(['loadlist', file.path, 'append']);
      Future.delayed(const Duration(seconds: 5), file.delete_);
    }
    if (play) {
      isPlayingStateChangeAllowed = true;
      await _setPropertyFlag('pause', false);
      state = state.copyWith(playing: true);
      _emit(playingController, true);
    }
    await _setPropertyInt64('playlist-pos', index);
  });

  @override
  Future<void> stop({
    bool open = false,
    bool notify = true,
    bool synchronized = true,
  }) => _run(synchronized, () async {
    isShuffleEnabled = isPlayingStateChangeAllowed =
        isBufferingStateChangeAllowed = false;
    for (final cmd in const [
      ['stop'],
      ['playlist-clear'],
      ['playlist-play-index', 'none'],
    ]) {
      await _command(cmd);
    }
    state = PlayerState().copyWith(
      volume: state.volume,
      rate: state.rate,
      pitch: state.pitch,
      playlistMode: state.playlistMode,
      shuffle: isShuffleEnabled,
      audioDevice: state.audioDevice,
      audioDevices: state.audioDevices,
    );
    if (notify) {
      if (!open) _emit(playlistController, Playlist([]));
      _emit(playingController, false);
      _emit(completedController, false);
      _emit(positionController, Duration.zero);
      _emit(durationController, Duration.zero);
      _emit(bufferingController, false);
      _emit(bufferController, Duration.zero);
      _emit(shuffleController, isShuffleEnabled);
      _emit(videoParamsController, const VideoParams());
      _emit(trackController, Track());
      _emit(tracksController, Tracks());
      _emit(widthController, null);
      _emit(heightController, null);
      _emit(subtitleController, ['', '']);
    }
  });

  @override
  Future<void> play({bool synchronized = true}) => _run(synchronized, () async {
    state = state.copyWith(playing: true);
    _emit(playingController, true);
    isPlayingStateChangeAllowed = true;
    if (state.completed) {
      await seek(Duration.zero, synchronized: false);
      await _setPropertyInt64('playlist-pos', 0);
    }
    await _setPropertyFlag('pause', false);
  });

  @override
  Future<void> pause({bool synchronized = true}) =>
      _run(synchronized, () async {
        state = state.copyWith(playing: false);
        _emit(playingController, false);
        isPlayingStateChangeAllowed = state.playing;
        isBufferingStateChangeAllowed = false;
        await _setPropertyFlag('pause', true);
      });

  @override
  Future<void> playOrPause({bool notify = true, bool synchronized = true}) =>
      _run(synchronized, () async {
        if (notify) {
          state = state.copyWith(playing: !state.playing);
          _emit(playingController, state.playing);
        }
        isPlayingStateChangeAllowed = state.playing;
        isBufferingStateChangeAllowed = false;
        if (state.completed) {
          await seek(Duration.zero, synchronized: false);
          await _setPropertyInt64('playlist-pos', 0);
        }
        await _command(['cycle', 'pause']);
      });

  @override
  Future<void> add(Media media, {bool synchronized = true}) =>
      _run(synchronized, () async {
        current = [...current, media];
        final pl = state.playlist.copyWith(medias: current);
        state = state.copyWith(playlist: pl);
        _emit(playlistController, pl);
        await _command(['loadfile', _sanitizeUri(media.uri), 'append']);
      });

  @override
  Future<void> remove(
    int index, {
    bool synchronized = true,
  }) => _run(synchronized, () async {
    var currentIndex = state.playlist.index;
    final atLast = currentIndex == index && current.length - 1 == index;
    if (atLast && state.playlistMode != PlaylistMode.loop) {
      currentIndex = current.length - 2 < 0 ? 0 : current.length - 2;
      current = current.sublist(0, current.length - 1);
      state = state.copyWith(
        completed: true,
        playing: false,
        playlist: state.playlist.copyWith(medias: current, index: currentIndex),
      );
      _emit(playingController, false);
      _emit(completedController, true);
    } else if (atLast) {
      current = current.sublist(0, current.length - 1);
      state = state.copyWith(
        completed: true,
        playlist: state.playlist.copyWith(medias: current, index: 0),
      );
      _emit(completedController, true);
    } else {
      current = [...current]..removeAt(index);
      if (currentIndex > index) currentIndex--;
      state = state.copyWith(
        playlist: state.playlist.copyWith(medias: current, index: currentIndex),
      );
    }
    _emit(playlistController, state.playlist);
    await _command(['playlist-remove', '$index']);
  });

  @override
  Future<void> next({bool synchronized = true}) => _run(synchronized, () async {
    if (state.playlistMode != PlaylistMode.loop &&
        state.playlist.index == state.playlist.medias.length - 1) {
      return;
    }
    await play(synchronized: false);
    await _command(['playlist-next']);
  });

  @override
  Future<void> previous({bool synchronized = true}) =>
      _run(synchronized, () async {
        if (state.playlistMode != PlaylistMode.loop &&
            state.playlist.index == 0) {
          return;
        }
        await play(synchronized: false);
        await _command(['playlist-prev']);
      });

  @override
  Future<void> jump(int index, {bool synchronized = true}) =>
      _run(synchronized, () async {
        await play(synchronized: false);
        await _setPropertyInt64('playlist-pos', index);
      });

  @override
  Future<void> move(int from, int to, {bool synchronized = true}) =>
      _run(synchronized, () async {
        final map = SplayTreeMap<double, Media>.from(
          current.asMap().map((k, v) => MapEntry(k * 1.0, v)),
        );
        final item = map.remove(from * 1.0);
        if (item != null) map[to - 0.5] = item;
        current = map.values.toList();
        final pl = state.playlist.copyWith(medias: current);
        state = state.copyWith(playlist: pl);
        _emit(playlistController, pl);
        await _command(['playlist-move', '$from', '$to']);
      });

  @override
  Future<void> seek(Duration duration, {bool synchronized = true}) =>
      _run(synchronized, () async {
        await _command([
          'seek',
          (duration.inMilliseconds / 1000).toStringAsFixed(4),
          'absolute',
        ]);
        state = state.copyWith(completed: false);
        _emit(completedController, false);
      });

  @override
  Future<void> setPlaylistMode(
    PlaylistMode playlistMode, {
    bool synchronized = true,
  }) => _run(synchronized, () async {
    await _setPropertyString(
      'loop-file',
      playlistMode == PlaylistMode.single ? 'yes' : 'no',
    );
    await _setPropertyString(
      'loop-playlist',
      playlistMode == PlaylistMode.loop ? 'yes' : 'no',
    );
    state = state.copyWith(playlistMode: playlistMode);
    _emit(playlistModeController, playlistMode);
  });

  @override
  Future<void> setVolume(double volume, {bool synchronized = true}) =>
      _run(synchronized, () => _setPropertyDouble('volume', volume));

  @override
  Future<void> setRate(double rate, {bool synchronized = true}) =>
      _run(synchronized, () async {
        if (rate <= 0.0) {
          throw ArgumentError.value(rate, 'rate', 'Must be greater than 0.0');
        }
        state = state.copyWith(rate: rate);
        _emit(rateController, state.rate);
        if (configuration.pitch) {
          await _setPropertyFlag('audio-pitch-correction', false);
          await _setPropertyString(
            'af',
            'scaletempo:scale=${(state.rate / state.pitch).toStringAsFixed(8)}',
          );
        } else {
          await _setPropertyDouble('speed', rate);
        }
      });

  @override
  Future<void> setPitch(double pitch, {bool synchronized = true}) =>
      _run(synchronized, () async {
        if (!configuration.pitch) {
          throw ArgumentError('[PlayerConfiguration.pitch] is false');
        }
        if (pitch <= 0.0) {
          throw ArgumentError.value(pitch, 'pitch', 'Must be greater than 0.0');
        }
        state = state.copyWith(pitch: pitch);
        _emit(pitchController, state.pitch);
        await _setPropertyFlag('audio-pitch-correction', false);
        await _setPropertyDouble('speed', pitch);
        await _setPropertyString(
          'af',
          'scaletempo:scale=${(state.rate / state.pitch).toStringAsFixed(8)}',
        );
      });

  @override
  Future<void> setShuffle(bool shuffle, {bool synchronized = true}) =>
      _run(synchronized, () async {
        if (shuffle == isShuffleEnabled) return;
        isShuffleEnabled = shuffle;
        isPlaylistStateChangeAllowed = false;
        await _command([shuffle ? 'playlist-shuffle' : 'playlist-unshuffle']);
        final res = await compute(_getPlaylist, (
          ctx.address,
          NativeLibrary.path,
        ));
        final medias = res.$2.map(Media.new).toList();
        final pl = Playlist(medias, index: res.$1);
        state = state.copyWith(playlist: pl, shuffle: isShuffleEnabled);
        _emit(playlistController, pl);
        _emit(shuffleController, isShuffleEnabled);
        current = medias;
        isPlaylistStateChangeAllowed = true;
      });

  @override
  Future<void> setAudioDevice(
    AudioDevice audioDevice, {
    bool synchronized = true,
  }) => _run(
    synchronized,
    () => _setPropertyString('audio-device', audioDevice.name),
  );

  @override
  Future<void> setVideoTrack(VideoTrack track, {bool synchronized = true}) =>
      _run(synchronized, () async {
        await _setPropertyString('vid', track.id);
        state = state.copyWith(track: state.track.copyWith(video: track));
        _emit(trackController, state.track);
      });

  @override
  Future<void> setAudioTrack(AudioTrack track, {bool synchronized = true}) =>
      _run(synchronized, () async {
        if (track.uri) {
          await _command([
            'audio-add',
            track.id,
            'select',
            track.title ?? 'external',
            track.language ?? 'auto',
          ]);
        } else {
          await _setPropertyString('aid', track.id);
        }
        state = state.copyWith(track: state.track.copyWith(audio: track));
        _emit(trackController, state.track);
      });

  @override
  Future<void> setSubtitleTrack(
    SubtitleTrack track, {
    bool synchronized = true,
  }) => _run(synchronized, () async {
    state = state.copyWith(subtitle: const PlayerState().subtitle);
    _emit(subtitleController, state.subtitle);
    if (track.uri || track.data) {
      String uri;
      if (track.uri) {
        uri = track.id;
      } else {
        final temp = await TempFile.create();
        await temp.write_(track.id);
        release.add(temp.delete_);
        uri = temp.uri.toString();
      }
      await _command([
        'sub-add',
        uri,
        'select',
        track.title ?? 'external',
        track.language ?? 'auto',
      ]);
    } else {
      await _setPropertyString('sid', track.id);
    }
    state = state.copyWith(track: state.track.copyWith(subtitle: track));
    _emit(trackController, state.track);
  });

  @override
  Future<Uint8List?> screenshot({
    String? format = 'image/jpeg',
    bool synchronized = true,
    bool includeLibassSubtitles = false,
  }) => _run(synchronized, () {
    if (!const ['image/jpeg', 'image/png', null].contains(format)) {
      throw ArgumentError.value(
        format,
        'format',
        'Supported values are: image/jpeg, image/png, null',
      );
    }
    return compute(_screenshot, (
      ctx.address,
      NativeLibrary.path,
      format,
      includeLibassSubtitles,
    ));
  });

  @override
  Future<int> get handle async {
    await waitForPlayerInitialization;
    return ctx.address;
  }

  Future<void> setProperty(
    String property,
    String value, {
    bool waitForInitialization = true,
  }) async {
    await _ready(waitForInitialization);
    _setPropStrSync(property, value);
  }

  Future<String> getProperty(
    String property, {
    bool waitForInitialization = true,
  }) async {
    await _ready(waitForInitialization);
    final name = property.toNativeUtf8();
    final value = mpv.mpv_get_property_string(ctx, name.cast());
    calloc.free(name);
    if (value == nullptr) return '';
    final result = value.cast<Utf8>().toDartString();
    mpv.mpv_free(value.cast());
    return result;
  }

  Future<void> observeProperty(
    String property,
    Future<void> Function(String) listener, {
    bool waitForInitialization = true,
  }) async {
    await _ready(waitForInitialization);
    if (observed.containsKey(property)) {
      throw ArgumentError.value(property, 'property', 'Already observed');
    }
    observed[property] = listener;
    final name = property.toNativeUtf8();
    mpv.mpv_observe_property(
      ctx,
      property.hashCode,
      name.cast(),
      generated.mpv_format.MPV_FORMAT_NONE,
    );
    calloc.free(name);
  }

  Future<void> unobserveProperty(
    String property, {
    bool waitForInitialization = true,
  }) async {
    await _ready(waitForInitialization);
    if (!observed.containsKey(property)) {
      throw ArgumentError.value(property, 'property', 'Not observed');
    }
    observed.remove(property);
    mpv.mpv_unobserve_property(ctx, property.hashCode);
  }

  Future<void> command(
    List<String> command, {
    bool waitForInitialization = true,
  }) async {
    await _ready(waitForInitialization);
    await _command(command);
  }

  static Map<String, dynamic> _readNodeMap(generated.mpv_node_list list) {
    final m = <String, dynamic>{};
    for (var i = 0; i < list.num; i++) {
      final k = list.keys[i].cast<Utf8>().toDartString();
      final v = list.values[i];
      switch (v.format) {
        case generated.mpv_format.MPV_FORMAT_INT64:
          m[k] = v.u.int64;
        case generated.mpv_format.MPV_FORMAT_DOUBLE:
          m[k] = v.u.double_;
        case generated.mpv_format.MPV_FORMAT_FLAG:
          m[k] = v.u.flag > 0;
        case generated.mpv_format.MPV_FORMAT_STRING:
          m[k] = v.u.string.cast<Utf8>().toDartString();
      }
    }
    return m;
  }

  Future<void> _handler(Pointer<generated.mpv_event> event) async {
    final id = event.ref.event_id;
    if (id == generated.mpv_event_id.MPV_EVENT_PROPERTY_CHANGE) {
      final prop = event.ref.data.cast<generated.mpv_event_property>().ref;
      final name = prop.name.cast<Utf8>().toDartString();
      final fmt = prop.format;
      if (name == 'idle-active' &&
          fmt == generated.mpv_format.MPV_FORMAT_FLAG) {
        await future;
        if (!completer.isCompleted) completer.complete();
      } else if (name == 'audio-device' &&
          fmt == generated.mpv_format.MPV_FORMAT_NODE) {
        final v = prop.data.cast<generated.mpv_node>().ref;
        if (v.format == generated.mpv_format.MPV_FORMAT_STRING) {
          final dev = AudioDevice(v.u.string.cast<Utf8>().toDartString(), '');
          state = state.copyWith(audioDevice: dev);
          _emit(audioDeviceController, dev);
        }
      } else if (name == 'audio-device-list' &&
          fmt == generated.mpv_format.MPV_FORMAT_NODE) {
        final v = prop.data.cast<generated.mpv_node>().ref;
        if (v.format == generated.mpv_format.MPV_FORMAT_NODE_ARRAY) {
          final list = v.u.list.ref;
          final devs = [
            for (var i = 0; i < list.num; i++)
              if (list.values[i].format ==
                  generated.mpv_format.MPV_FORMAT_NODE_MAP)
                () {
                  final m = _readNodeMap(list.values[i].u.list.ref);
                  return AudioDevice(
                    m['name'] as String? ?? '',
                    m['description'] as String? ?? '',
                  );
                }(),
          ];
          state = state.copyWith(audioDevices: devs);
          _emit(audioDevicesController, devs);
        }
      }
    } else if (id == generated.mpv_event_id.MPV_EVENT_SET_PROPERTY_REPLY) {
      final c = _setPropertyRequests.remove(event.ref.reply_userdata);
      c != null
          ? c.complete(event.ref.error)
          : print(
              'Warning: Received MPV_EVENT_SET_PROPERTY_REPLY with unregistered ID ${event.ref.reply_userdata}',
            );
    } else if (id == generated.mpv_event_id.MPV_EVENT_COMMAND_REPLY) {
      final c = _commandRequests.remove(event.ref.reply_userdata);
      c != null
          ? c.complete(event.ref.error)
          : print(
              'Warning: Received MPV_EVENT_COMMAND_REPLY with unregistered ID ${event.ref.reply_userdata}',
            );
    }

    if (!completer.isCompleted) return;
    _logError(event.ref.error, 'event:$id ${event.ref.data.cast<Uint8>()}');

    switch (id) {
      case generated.mpv_event_id.MPV_EVENT_START_FILE:
        if (isPlayingStateChangeAllowed) {
          state = state.copyWith(playing: true, completed: false);
          _emit(playingController, true);
          _emit(completedController, false);
        }
        state = state.copyWith(buffering: true);
        _emit(bufferingController, true);

      case generated.mpv_event_id.MPV_EVENT_PROPERTY_CHANGE:
        await _handleProperty(
          event.ref.data.cast<generated.mpv_event_property>().ref,
        );

      case generated.mpv_event_id.MPV_EVENT_LOG_MESSAGE:
        final msg = event.ref.data.cast<generated.mpv_event_log_message>().ref;
        final prefix = msg.prefix.cast<Utf8>().toDartString().trim();
        final level = msg.level.cast<Utf8>().toDartString().trim();
        final text = msg.text.cast<Utf8>().toDartString().trim();
        if (!logController.isClosed) {
          logController.add(
            PlayerLog(prefix: prefix, level: level, text: text),
          );
          if (level == 'error' &&
              (const {
                    'file',
                    'vd',
                    'ad',
                    'cplayer',
                    'stream',
                  }.contains(prefix) ||
                  (prefix == 'ffmpeg' && text.startsWith('tcp:')))) {
            _emit(errorController, text);
          }
        }

      case generated.mpv_event_id.MPV_EVENT_HOOK:
        await _handleHook(event.ref.data.cast<generated.mpv_event_hook>().ref);
    }
  }

  Future<void> _handleProperty(generated.mpv_event_property prop) async {
    final name = prop.name.cast<Utf8>().toDartString();
    final fmt = prop.format;
    Duration dblDur() =>
        Duration(microseconds: prop.data.cast<Double>().value * 1e6 ~/ 1);

    switch ((name, fmt)) {
      case ('pause', generated.mpv_format.MPV_FORMAT_FLAG):
        final playing = prop.data.cast<Int8>().value == 0;
        if (isPlayingStateChangeAllowed) {
          state = state.copyWith(playing: playing);
          _emit(playingController, playing);
        }
      case ('core-idle', generated.mpv_format.MPV_FORMAT_FLAG):
        final buf = prop.data.cast<Int8>().value == 1;
        if (!buf || isBufferingStateChangeAllowed) {
          state = state.copyWith(buffering: buf);
          _emit(bufferingController, buf);
        }
        isBufferingStateChangeAllowed = true;
      case ('paused-for-cache', generated.mpv_format.MPV_FORMAT_FLAG):
        final buf = prop.data.cast<Int8>().value == 1;
        state = state.copyWith(buffering: buf);
        _emit(bufferingController, buf);
      case ('demuxer-cache-time', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final b = dblDur();
        state = state.copyWith(buffer: b);
        _emit(bufferController, b);
      case ('cache-buffering-state', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final p = prop.data.cast<Double>().value;
        state = state.copyWith(bufferingPercentage: p);
        _emit(bufferingPercentageController, p);
      case ('time-pos', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final pos = dblDur();
        state = state.copyWith(position: pos);
        _emit(positionController, pos);
      case ('duration', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final dur = dblDur();
        state = state.copyWith(duration: dur);
        _emit(durationController, dur);
        final idx = state.playlist.index;
        if (idx >= 0 && idx < state.playlist.medias.length) {
          final uri = state.playlist.medias[idx].uri;
          if (FallbackBitrateHandler.supported(uri)) {
            if (!audioBitrateCache.containsKey(Media.normalizeURI(uri))) {
              audioBitrateCache[uri] =
                  await FallbackBitrateHandler.calculateBitrate(uri, dur);
            }
            final br = audioBitrateCache[uri];
            if (br != null) {
              state = state.copyWith(audioBitrate: br);
              _emit(audioBitrateController, br);
            }
          }
        }
      case ('playlist-playing-pos', generated.mpv_format.MPV_FORMAT_INT64)
          when prop.data != nullptr && isPlaylistStateChangeAllowed:
        final idx = prop.data.cast<Int64>().value;
        if (idx >= 0) {
          final pl = Playlist(current, index: idx);
          state = state.copyWith(playlist: pl);
          _emit(playlistController, pl);
        }
      case ('volume', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final v = prop.data.cast<Double>().value;
        state = state.copyWith(volume: v);
        _emit(volumeController, v);
      case ('audio-params', generated.mpv_format.MPV_FORMAT_NODE):
        final p = _readNodeMap(
          prop.data.cast<generated.mpv_node>().ref.u.list.ref,
        );
        state = state.copyWith(
          audioParams: AudioParams(
            format: p['format'],
            sampleRate: p['samplerate'],
            channels: p['channels'],
            channelCount: p['channel-count'],
            hrChannels: p['hr-channels'],
          ),
        );
        _emit(audioParamsController, state.audioParams);
      case ('audio-bitrate', generated.mpv_format.MPV_FORMAT_DOUBLE):
        final idx = state.playlist.index;
        if (idx >= 0 && idx < state.playlist.medias.length) {
          final uri = state.playlist.medias[idx].uri;
          if (!FallbackBitrateHandler.supported(uri)) {
            final norm = Media.normalizeURI(uri);
            audioBitrateCache.putIfAbsent(
              norm,
              () => prop.data.cast<Double>().value,
            );
            final br = audioBitrateCache[norm];
            if (!audioBitrateController.isClosed && br != state.audioBitrate) {
              audioBitrateController.add(br);
              state = state.copyWith(audioBitrate: br);
            }
          }
        } else if (!audioBitrateController.isClosed) {
          audioBitrateController.add(null);
          state = state.copyWith(audioBitrate: null);
        }
      case ('track-list', generated.mpv_format.MPV_FORMAT_NODE):
        final node = prop.data.cast<generated.mpv_node>().ref;
        if (node.format == generated.mpv_format.MPV_FORMAT_NODE_ARRAY) {
          final video = [VideoTrack.auto(), VideoTrack.no()];
          final audio = [AudioTrack.auto(), AudioTrack.no()];
          final subtitle = [SubtitleTrack.auto(), SubtitleTrack.no()];
          final list = node.u.list.ref;
          for (var i = 0; i < list.num; i++) {
            if (list.values[i].format !=
                generated.mpv_format.MPV_FORMAT_NODE_MAP) {
              continue;
            }
            final m = _readNodeMap(list.values[i].u.list.ref);
            final tid = m['id']?.toString() ?? '';
            final title = m['title'] as String?, lang = m['lang'] as String?;
            switch (m['type']) {
              case 'video':
                video.add(
                  VideoTrack(
                    tid,
                    title,
                    lang,
                    image: m['image'],
                    albumart: m['albumart'],
                    isDefault: m['default'],
                    codec: m['codec'],
                    decoder: m['decoder-desc'],
                    w: m['demux-w'],
                    h: m['demux-h'],
                    channelscount: m['demux-channel-count'],
                    channels: m['demux-channels'],
                    samplerate: m['demux-samplerate'],
                    fps: m['demux-fps'],
                    bitrate: m['demux-bitrate'],
                    rotate: m['demux-rotate'],
                    par: m['demux-par'],
                    audiochannels: m['audio-channels'],
                  ),
                );
              case 'audio':
                audio.add(
                  AudioTrack(
                    tid,
                    title,
                    lang,
                    image: m['image'],
                    albumart: m['albumart'],
                    isDefault: m['default'],
                    codec: m['codec'],
                    decoder: m['decoder-desc'],
                    w: m['demux-w'],
                    h: m['demux-h'],
                    channelscount: m['demux-channel-count'],
                    channels: m['demux-channels'],
                    samplerate: m['demux-samplerate'],
                    fps: m['demux-fps'],
                    bitrate: m['demux-bitrate'],
                    rotate: m['demux-rotate'],
                    par: m['demux-par'],
                    audiochannels: m['audio-channels'],
                  ),
                );
              case 'sub':
                subtitle.add(
                  SubtitleTrack(
                    tid,
                    title,
                    lang,
                    image: m['image'],
                    albumart: m['albumart'],
                    isDefault: m['default'],
                    codec: m['codec'],
                    decoder: m['decoder-desc'],
                    w: m['demux-w'],
                    h: m['demux-h'],
                    channelscount: m['demux-channel-count'],
                    channels: m['demux-channels'],
                    samplerate: m['demux-samplerate'],
                    fps: m['demux-fps'],
                    bitrate: m['demux-bitrate'],
                    rotate: m['demux-rotate'],
                    par: m['demux-par'],
                    audiochannels: m['audio-channels'],
                  ),
                );
            }
          }
          state = state.copyWith(
            tracks: Tracks(video: video, audio: audio, subtitle: subtitle),
          );
          _emit(tracksController, state.tracks);
        }
      case (
        'sub-text' || 'secondary-sub-text',
        generated.mpv_format.MPV_FORMAT_NODE,
      ):
        final v = prop.data.cast<generated.mpv_node>().ref;
        if (v.format == generated.mpv_format.MPV_FORMAT_STRING) {
          final text = v.u.string.cast<Utf8>().toDartString();
          state = state.copyWith(
            subtitle: name == 'sub-text'
                ? [text, state.subtitle[1]]
                : [state.subtitle[0], text],
          );
          _emit(subtitleController, state.subtitle);
        }
      case ('eof-reached', generated.mpv_format.MPV_FORMAT_FLAG):
        if (prop.data.cast<Bool>().value) {
          if (isPlayingStateChangeAllowed) {
            state = state.copyWith(playing: false, completed: true);
            _emit(playingController, false);
            _emit(completedController, true);
          }
          state = state.copyWith(
            buffering: false,
            tracks: Tracks(),
            track: Track(),
          );
          _emit(bufferingController, false);
          _emit(tracksController, Tracks());
          _emit(trackController, Track());
        }
      case ('video-params', generated.mpv_format.MPV_FORMAT_NODE):
        final d = _readNodeMap(
          prop.data.cast<generated.mpv_node>().ref.u.list.ref,
        );
        final params = VideoParams(
          pixelformat: d['pixelformat'],
          hwPixelformat: d['hw-pixelformat'],
          w: d['w'],
          h: d['h'],
          dw: d['dw'],
          dh: d['dh'],
          aspect: d['aspect'],
          par: d['par'],
          colormatrix: d['colormatrix'],
          colorlevels: d['colorlevels'],
          primaries: d['primaries'],
          gamma: d['gamma'],
          sigPeak: d['sig-peak'],
          light: d['light'],
          chromaLocation: d['chroma-location'],
          rotate: d['rotate'],
          stereoIn: d['stereo-in'],
          averageBpp: d['average-bpp'],
          alpha: d['alpha'],
        );
        state = state.copyWith(videoParams: params);
        _emit(videoParamsController, params);
        if (params.dw is int && params.dh is int) {
          final rot = params.rotate ?? 0;
          final w = (rot == 0 || rot == 180) ? params.dw! : params.dh!;
          final h = (rot == 0 || rot == 180) ? params.dh! : params.dw!;
          state = state.copyWith(width: w, height: h);
          _emit(widthController, w);
          _emit(heightController, h);
        }
    }
    if (fmt == generated.mpv_format.MPV_FORMAT_NONE) {
      final fn = observed[name];
      if (fn != null) {
        final data = mpv.mpv_get_property_string(ctx, prop.name);
        if (data != nullptr) {
          try {
            await fn(data.cast<Utf8>().toDartString());
          } catch (e, s) {
            print('$e\n$s');
          }
          mpv.mpv_free(data.cast());
        }
      }
    }
  }

  Future<void> _handleHook(generated.mpv_event_hook prop) async {
    final name = prop.name.cast<Utf8>().toDartString();
    if (name == 'on_load') {
      for (final hook in onLoadHooks) {
        try {
          await hook();
        } catch (e, s) {
          print('$e\n$s');
        }
      }
      try {
        final p = 'path'.toNativeUtf8();
        final uri = mpv.mpv_get_property_string(ctx, p.cast());
        final headers = Media(uri.cast<Utf8>().toDartString()).httpHeaders;
        if (headers != null) {
          final kPtr = 'http-header-fields'.toNativeUtf8();
          final val = calloc<generated.mpv_node>();
          val.ref.format = generated.mpv_format.MPV_FORMAT_NODE_ARRAY;
          val.ref.u.list = calloc<generated.mpv_node_list>();
          val.ref.u.list.ref.num = headers.length;
          val.ref.u.list.ref.values = calloc<generated.mpv_node>(
            headers.length,
          );
          var i = 0;
          for (final e in headers.entries) {
            val.ref.u.list.ref.values[i].format =
                generated.mpv_format.MPV_FORMAT_STRING;
            val.ref.u.list.ref.values[i++].u.string = '${e.key}: ${e.value}'
                .toNativeUtf8()
                .cast();
          }
          mpv.mpv_set_property(
            ctx,
            kPtr.cast(),
            generated.mpv_format.MPV_FORMAT_NODE,
            val.cast(),
          );
          calloc.free(kPtr);
          for (var j = 0; j < headers.length; j++) {
            calloc.free(val.ref.u.list.ref.values[j].u.string);
          }
          calloc.free(val.ref.u.list.ref.values);
          calloc.free(val.ref.u.list);
          calloc.free(val);
        }
        mpv.mpv_free(uri.cast());
        calloc.free(p);
      } catch (e, s) {
        print('$e\n$s');
      }
      try {
        final p = 'playlist-pos'.toNativeUtf8();
        final v = calloc<Int64>()..value = -1;
        mpv.mpv_get_property(
          ctx,
          p.cast(),
          generated.mpv_format.MPV_FORMAT_INT64,
          v.cast(),
        );
        final idx = v.value;
        calloc.free(p);
        calloc.free(v);
        if (idx >= 0) {
          for (final (k, d) in [
            ('start', current[idx].start),
            ('end', current[idx].end),
          ]) {
            if (d != null) {
              try {
                _setPropStrSync(
                  k,
                  (d.inMilliseconds / 1000).toStringAsFixed(3),
                );
              } catch (e, s) {
                print('$e\n$s');
              }
            }
          }
        }
      } catch (_) {}
      mpv.mpv_hook_continue(ctx, prop.id);
    } else if (name == 'on_unload') {
      for (final hook in onUnloadHooks) {
        try {
          await hook();
        } catch (e, s) {
          print('$e\n$s');
        }
      }
      try {
        final p = 'http-header-fields'.toNativeUtf8();
        final v = calloc<generated.mpv_node>()
          ..ref.format = generated.mpv_format.MPV_FORMAT_NONE;
        mpv.mpv_set_property(
          ctx,
          p.cast(),
          generated.mpv_format.MPV_FORMAT_NODE,
          v.cast(),
        );
        calloc.free(p);
        calloc.free(v);
      } catch (e, s) {
        print('$e\n$s');
      }
      for (final k in const ['start', 'end']) {
        try {
          _setPropStrSync(k, 'none');
        } catch (e, s) {
          print('$e\n$s');
        }
      }
      mpv.mpv_hook_continue(ctx, prop.id);
    }
  }

  Future<void> _create() => lock.synchronized(() async {
    ctx = await Initializer(mpv)
        .create(_handler, options: {if (!test) 'vid': 'no'});
    final props = <String, String>{
      'idle': 'yes',
      'pause': 'yes',
      'keep-open': 'yes',
      'audio-display': 'no',
      'network-timeout': '5',
      'scale': 'bilinear',
      'dscale': 'bilinear',
      'dither': 'no',
      'cache': 'yes',
      'cache-on-disk': 'yes',
      'hr-seek': 'yes',
      'hr-seek-framedrop': 'no',
      'correct-downscaling': 'no',
      'linear-downscaling': 'no',
      'sigmoid-upscaling': 'no',
      'hdr-compute-peak': 'no',
      'subs-fallback': 'yes',
      'subs-with-matching-audio': 'yes',
      if (!configuration.osc) ...{'osc': 'no', 'osd-level': '0'},
      'title': configuration.title,
      'demuxer-max-bytes': '${configuration.bufferSize}',
      'demuxer-max-back-bytes': '${configuration.bufferSize}',
      if (configuration.vo != null) 'vo': '${configuration.vo}',
      'demuxer-lavf-o':
          'seg_max_retry=5,strict=experimental,allowed_extensions=ALL,protocol_whitelist=[${configuration.protocolWhitelist.join(',')}]',
      'sub-ass': configuration.libass ? 'yes' : 'no',
      'sub-visibility': configuration.libass ? 'yes' : 'no',
      'secondary-sub-visibility': configuration.libass ? 'yes' : 'no',
      if (test) ...{'vo': 'null', 'ao': 'null'},
    };
    await Future.wait(
      props.entries.map((e) => _setPropertyString(e.key, e.value)),
    );
    if (configuration.muted) {
      await _setPropertyDouble('volume', 0);
      state = state.copyWith(volume: 0.0);
      _emit(volumeController, 0.0);
    }
    const fFlag = generated.mpv_format.MPV_FORMAT_FLAG;
    const fDbl = generated.mpv_format.MPV_FORMAT_DOUBLE;
    const fI64 = generated.mpv_format.MPV_FORMAT_INT64;
    const fNode = generated.mpv_format.MPV_FORMAT_NODE;
    const {
      'pause': fFlag,
      'time-pos': fDbl,
      'duration': fDbl,
      'playlist-playing-pos': fI64,
      'volume': fDbl,
      'speed': fDbl,
      'core-idle': fFlag,
      'paused-for-cache': fFlag,
      'demuxer-cache-time': fDbl,
      'cache-buffering-state': fDbl,
      'audio-params': fNode,
      'audio-bitrate': fDbl,
      'audio-device': fNode,
      'video-params': fNode,
      'track-list': fNode,
      'eof-reached': fFlag,
      'idle-active': fFlag,
      'sub-text': fNode,
      'secondary-sub-text': fNode,
    }.forEach((property, format) {
      final name = property.toNativeUtf8();
      mpv.mpv_observe_property(ctx, property.hashCode, name.cast(), format);
      calloc.free(name);
    });
    final min = configuration.logLevel.name.toNativeUtf8();
    mpv.mpv_request_log_messages(ctx, min.cast());
    calloc.free(min);
    for (final h in const ['on_load', 'on_unload']) {
      final ptr = h.toNativeUtf8();
      mpv.mpv_hook_add(ctx, 0, ptr.cast(), 0);
      calloc.free(ptr);
    }
    await NativeReferenceHolder.instance.add(ctx);
  });

  void _logError(int code, String? text) {
    if (code < 0 && !logController.isClosed) {
      final msg = mpv.mpv_error_string(code).cast<Utf8>().toDartString();
      logController.add(
        PlayerLog(
          prefix: 'media_kit',
          level: 'error',
          text: 'error: $msg $text',
        ),
      );
    }
  }

  int _asyncRequestNumber = 0;
  final Map<int, Completer<int>> _setPropertyRequests = {},
      _commandRequests = {};

  Future<void> _setProperty(String name, int format, Pointer<Void> data) async {
    final req = _asyncRequestNumber++;
    final c = _setPropertyRequests[req] = Completer<int>();
    final namePtr = name.toNativeUtf8();
    try {
      if (configuration.async) {
        final immediate = mpv.mpv_set_property_async(
          ctx,
          req,
          namePtr.cast(),
          format,
          data,
        );
        final text = '_setProperty($name, $format)';
        if (immediate < 0) {
          _logError(immediate, text);
          return;
        }
        _logError(await c.future, text);
      } else {
        mpv.mpv_set_property(ctx, namePtr.cast(), format, data);
      }
    } finally {
      calloc.free(namePtr);
    }
  }

  Future<void> _setPropertyFlag(String name, bool value) async {
    final p = calloc<Bool>(1)..value = value;
    await _setProperty(name, generated.mpv_format.MPV_FORMAT_FLAG, p.cast());
    calloc.free(p);
  }

  Future<void> _setPropertyDouble(String name, double value) async {
    final p = calloc<Double>(1)..value = value;
    await _setProperty(name, generated.mpv_format.MPV_FORMAT_DOUBLE, p.cast());
    calloc.free(p);
  }

  Future<void> _setPropertyInt64(String name, int value) async {
    final p = calloc<Int64>(1)..value = value;
    await _setProperty(name, generated.mpv_format.MPV_FORMAT_INT64, p.cast());
    calloc.free(p);
  }

  Future<void> _setPropertyString(String name, String value) async {
    final s = value.toNativeUtf8();
    final p = calloc<Pointer<Void>>(1)..value = Pointer.fromAddress(s.address);
    await _setProperty(name, generated.mpv_format.MPV_FORMAT_STRING, p.cast());
    calloc.free(p);
    calloc.free(s);
  }

  Future<void> _command(List<String> args) async {
    final ptrs = [for (final e in args) e.toNativeUtf8()];
    final arr = calloc<Pointer<Utf8>>(128);
    for (var i = 0; i < args.length; i++) {
      (arr + i).value = ptrs[i];
    }
    try {
      if (configuration.async) {
        final req = _asyncRequestNumber++;
        final c = _commandRequests[req] = Completer<int>();
        final immediate = mpv.mpv_command_async(ctx, req, arr.cast());
        final text = '_command(${args.join(', ')})';
        if (immediate < 0) {
          _logError(immediate, text);
          return;
        }
        _logError(await c.future, text);
      } else {
        mpv.mpv_command(ctx, arr.cast());
      }
    } finally {
      calloc.free(arr);
      ptrs.forEach(calloc.free);
    }
  }

  String _sanitizeUri(String uri) {
    final p = URIParser(uri);
    return switch (p.type) {
      URIType.file => addPrefix(p.file!.path),
      URIType.directory => addPrefix(p.directory!.path),
      URIType.network => p.uri!.toString(),
      _ => uri,
    };
  }

  final generated.MPV mpv;
  Pointer<generated.mpv_handle> ctx = nullptr;
  Future<void>? future;
  bool disposed = false,
      isShuffleEnabled = false,
      isPlayingStateChangeAllowed = false;
  bool isBufferingStateChangeAllowed = true,
      isPlaylistStateChangeAllowed = true;
  List<Media> current = <Media>[];
  final HashMap<String, Future<void> Function(String)> observed = HashMap();
  final List<Future<void> Function()> onLoadHooks = [], onUnloadHooks = [];
  static final Lock lock = Lock();
  static final HashMap<String, double> audioBitrateCache = HashMap();
  @visibleForTesting
  static bool test = false;
}

Uint8List? _screenshot((int, String, String?, bool) data) {
  final (ctxAddr, lib, format, includeSubs) = data;
  final mpv = generated.MPV(DynamicLibrary.open(lib));
  final ctx = Pointer<generated.mpv_handle>.fromAddress(ctxAddr);
  final args = ['screenshot-raw', includeSubs ? 'subtitles' : 'video'];
  final result = calloc<generated.mpv_node>();
  final ptrs = [for (final e in args) e.toNativeUtf8()];
  final arr = calloc<Pointer<Utf8>>(args.length + 1);
  for (var i = 0; i < args.length; i++) {
    arr[i] = ptrs[i];
  }
  mpv.mpv_command_ret(ctx, arr.cast(), result.cast());
  Uint8List? image;
  if (result.ref.format == generated.mpv_format.MPV_FORMAT_NODE_MAP) {
    int? w, h, stride;
    Uint8List? bytes;
    final map = result.ref.u.list.ref;
    for (var i = 0; i < map.num; i++) {
      final k = map.keys[i].cast<Utf8>().toDartString();
      final v = map.values[i];
      if (v.format == generated.mpv_format.MPV_FORMAT_INT64) {
        if (k == 'w') w = v.u.int64;
        if (k == 'h') h = v.u.int64;
        if (k == 'stride') stride = v.u.int64;
      } else if (v.format == generated.mpv_format.MPV_FORMAT_BYTE_ARRAY &&
          k == 'data') {
        bytes = v.u.ba.ref.data.cast<Uint8>().asTypedList(v.u.ba.ref.size);
      }
    }
    if (w != null && h != null && stride != null && bytes != null) {
      if (format == null) {
        image = bytes.sublist(0);
      } else {
        final pixels = Image(width: w, height: h, numChannels: 3);
        for (final px in pixels) {
          final i = px.y * stride + px.x * 4;
          px
            ..b = bytes[i]
            ..g = bytes[i + 1]
            ..r = bytes[i + 2];
        }
        image = format == 'image/jpeg' ? encodeJpg(pixels) : encodePng(pixels);
      }
    }
  }
  ptrs.forEach(calloc.free);
  mpv.mpv_free_node_contents(result.cast());
  calloc.free(arr);
  calloc.free(result.cast());
  return image;
}

(int, List<String>) _getPlaylist((int, String) data) {
  final mpv = generated.MPV(DynamicLibrary.open(data.$2));
  final ctx = Pointer<generated.mpv_handle>.fromAddress(data.$1);
  final name = 'playlist'.toNativeUtf8();
  final value = calloc<generated.mpv_node>();
  mpv.mpv_get_property(
    ctx,
    name.cast(),
    generated.mpv_format.MPV_FORMAT_NODE,
    value.cast(),
  );
  var index = -1;
  final playlist = <String>[];
  final list = value.ref.u.list.ref;
  for (var i = 0; i < list.num; i++) {
    if (list.values[i].format != generated.mpv_format.MPV_FORMAT_NODE_MAP) {
      continue;
    }
    final map = list.values[i].u.list.ref;
    for (var j = 0; j < map.num; j++) {
      final prop = map.keys[j].cast<Utf8>().toDartString();
      if (map.values[j].format == generated.mpv_format.MPV_FORMAT_FLAG &&
          prop == 'playing' &&
          map.values[j].u.flag == 1) {
        index = i;
      } else if (map.values[j].format ==
              generated.mpv_format.MPV_FORMAT_STRING &&
          prop == 'filename') {
        playlist.add(map.values[j].u.string.cast<Utf8>().toDartString());
      }
    }
  }
  mpv.mpv_free_node_contents(value.cast());
  calloc.free(name);
  calloc.free(value);
  return (index, playlist);
}
