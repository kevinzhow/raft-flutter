// ignore_for_file: camel_case_types, non_constant_identifier_names, constant_identifier_names, unused_field, library_private_types_in_public_api
import 'dart:ffi' as ffi;

typedef _H = ffi.Pointer<mpv_handle>;
typedef _S = ffi.Pointer<ffi.Int8>;
typedef _SS = ffi.Pointer<_S>;
typedef _V = ffi.Pointer<ffi.Void>;
typedef _Cb = ffi.Pointer<ffi.NativeFunction<ffi.Void Function(_V)>>;

class MPV {
  final ffi.Pointer<T> Function<T extends ffi.NativeType>(String symbolName)
  _lookup;
  MPV(ffi.DynamicLibrary dynamicLibrary) : _lookup = dynamicLibrary.lookup;
  MPV.fromLookup(this._lookup);

  late final mpv_error_string =
      _lookup<ffi.NativeFunction<_S Function(ffi.Int32)>>('mpv_error_string')
          .asFunction<_S Function(int)>();
  late final mpv_free = _lookup<ffi.NativeFunction<ffi.Void Function(_V)>>(
    'mpv_free',
  ).asFunction<void Function(_V)>();
  late final mpv_create = _lookup<ffi.NativeFunction<_H Function()>>(
    'mpv_create',
  ).asFunction<_H Function()>();
  late final mpv_initialize =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H)>>('mpv_initialize')
          .asFunction<int Function(_H)>();
  late final mpv_terminate_destroy =
      _lookup<ffi.NativeFunction<ffi.Void Function(_H)>>(
        'mpv_terminate_destroy',
      ).asFunction<void Function(_H)>();
  late final mpv_free_node_contents =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<mpv_node>)>>(
        'mpv_free_node_contents',
      ).asFunction<void Function(ffi.Pointer<mpv_node>)>();
  late final mpv_set_option_string =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S, _S)>>(
        'mpv_set_option_string',
      ).asFunction<int Function(_H, _S, _S)>();
  late final mpv_command =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _SS)>>('mpv_command')
          .asFunction<int Function(_H, _SS)>();
  late final mpv_command_ret =
      _lookup<
            ffi.NativeFunction<
              ffi.Int32 Function(_H, _SS, ffi.Pointer<mpv_node>)
            >
          >('mpv_command_ret')
          .asFunction<int Function(_H, _SS, ffi.Pointer<mpv_node>)>();
  late final mpv_command_string =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S)>>(
        'mpv_command_string',
      ).asFunction<int Function(_H, _S)>();
  late final mpv_command_async =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, ffi.Uint64, _SS)>>(
        'mpv_command_async',
      ).asFunction<int Function(_H, int, _SS)>();
  late final mpv_set_property =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S, ffi.Int32, _V)>>(
        'mpv_set_property',
      ).asFunction<int Function(_H, _S, int, _V)>();
  late final mpv_set_property_string =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S, _S)>>(
        'mpv_set_property_string',
      ).asFunction<int Function(_H, _S, _S)>();
  late final mpv_set_property_async =
      _lookup<
            ffi.NativeFunction<
              ffi.Int32 Function(_H, ffi.Uint64, _S, ffi.Int32, _V)
            >
          >('mpv_set_property_async')
          .asFunction<int Function(_H, int, _S, int, _V)>();
  late final mpv_get_property =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S, ffi.Int32, _V)>>(
        'mpv_get_property',
      ).asFunction<int Function(_H, _S, int, _V)>();
  late final mpv_get_property_string =
      _lookup<ffi.NativeFunction<_S Function(_H, _S)>>(
        'mpv_get_property_string',
      ).asFunction<_S Function(_H, _S)>();
  late final mpv_observe_property =
      _lookup<
            ffi.NativeFunction<
              ffi.Int32 Function(_H, ffi.Uint64, _S, ffi.Int32)
            >
          >('mpv_observe_property')
          .asFunction<int Function(_H, int, _S, int)>();
  late final mpv_unobserve_property =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, ffi.Uint64)>>(
        'mpv_unobserve_property',
      ).asFunction<int Function(_H, int)>();
  late final mpv_request_log_messages =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, _S)>>(
        'mpv_request_log_messages',
      ).asFunction<int Function(_H, _S)>();
  late final mpv_wait_event =
      _lookup<
            ffi.NativeFunction<ffi.Pointer<mpv_event> Function(_H, ffi.Double)>
          >('mpv_wait_event')
          .asFunction<ffi.Pointer<mpv_event> Function(_H, double)>();
  late final mpv_wakeup = _lookup<ffi.NativeFunction<ffi.Void Function(_H)>>(
    'mpv_wakeup',
  ).asFunction<void Function(_H)>();
  late final mpv_set_wakeup_callback =
      _lookup<ffi.NativeFunction<ffi.Void Function(_H, _Cb, _V)>>(
        'mpv_set_wakeup_callback',
      ).asFunction<void Function(_H, _Cb, _V)>();
  late final mpv_hook_add =
      _lookup<
            ffi.NativeFunction<
              ffi.Int32 Function(_H, ffi.Uint64, _S, ffi.Int32)
            >
          >('mpv_hook_add')
          .asFunction<int Function(_H, int, _S, int)>();
  late final mpv_hook_continue =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(_H, ffi.Uint64)>>(
        'mpv_hook_continue',
      ).asFunction<int Function(_H, int)>();
}

final class mpv_handle extends ffi.Opaque {}

abstract class mpv_format {
  static const int MPV_FORMAT_NONE = 0,
      MPV_FORMAT_STRING = 1,
      MPV_FORMAT_OSD_STRING = 2,
      MPV_FORMAT_FLAG = 3,
      MPV_FORMAT_INT64 = 4,
      MPV_FORMAT_DOUBLE = 5,
      MPV_FORMAT_NODE = 6,
      MPV_FORMAT_NODE_ARRAY = 7,
      MPV_FORMAT_NODE_MAP = 8,
      MPV_FORMAT_BYTE_ARRAY = 9;
}

final class mpv_node extends ffi.Struct {
  external UnnamedUnion1 u;
  @ffi.Int32()
  external int format;
}

final class UnnamedUnion1 extends ffi.Union {
  external _S string;
  @ffi.Int32()
  external int flag;
  @ffi.Int64()
  external int int64;
  @ffi.Double()
  external double double_;
  external ffi.Pointer<mpv_node_list> list;
  external ffi.Pointer<mpv_byte_array> ba;
}

final class mpv_node_list extends ffi.Struct {
  @ffi.Int32()
  external int num;
  external ffi.Pointer<mpv_node> values;
  external _SS keys;
}

final class mpv_byte_array extends ffi.Struct {
  external _V data;
  @size_t()
  external int size;
}

typedef size_t = ffi.Uint64;

abstract class mpv_event_id {
  static const int MPV_EVENT_NONE = 0,
      MPV_EVENT_SHUTDOWN = 1,
      MPV_EVENT_LOG_MESSAGE = 2,
      MPV_EVENT_GET_PROPERTY_REPLY = 3,
      MPV_EVENT_SET_PROPERTY_REPLY = 4,
      MPV_EVENT_COMMAND_REPLY = 5,
      MPV_EVENT_START_FILE = 6,
      MPV_EVENT_END_FILE = 7,
      MPV_EVENT_FILE_LOADED = 8,
      MPV_EVENT_TRACKS_CHANGED = 9,
      MPV_EVENT_TRACK_SWITCHED = 10,
      MPV_EVENT_IDLE = 11,
      MPV_EVENT_PAUSE = 12,
      MPV_EVENT_UNPAUSE = 13,
      MPV_EVENT_TICK = 14,
      MPV_EVENT_SCRIPT_INPUT_DISPATCH = 15,
      MPV_EVENT_CLIENT_MESSAGE = 16,
      MPV_EVENT_VIDEO_RECONFIG = 17,
      MPV_EVENT_AUDIO_RECONFIG = 18,
      MPV_EVENT_METADATA_UPDATE = 19,
      MPV_EVENT_SEEK = 20,
      MPV_EVENT_PLAYBACK_RESTART = 21,
      MPV_EVENT_PROPERTY_CHANGE = 22,
      MPV_EVENT_CHAPTER_CHANGE = 23,
      MPV_EVENT_QUEUE_OVERFLOW = 24,
      MPV_EVENT_HOOK = 25;
}

final class mpv_event_property extends ffi.Struct {
  external _S name;
  @ffi.Int32()
  external int format;
  external _V data;
}

final class mpv_event_log_message extends ffi.Struct {
  external _S prefix;
  external _S level;
  external _S text;
  @ffi.Int32()
  external int log_level;
}

final class mpv_event_hook extends ffi.Struct {
  external _S name;
  @ffi.Uint64()
  external int id;
}

final class mpv_event extends ffi.Struct {
  @ffi.Int32()
  external int event_id;
  @ffi.Int32()
  external int error;
  @ffi.Uint64()
  external int reply_userdata;
  external _V data;
}
