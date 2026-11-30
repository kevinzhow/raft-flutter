// ignore_for_file: camel_case_types, non_constant_identifier_names, constant_identifier_names, unused_field
import 'dart:ffi' as ffi;

class MPV {
  final ffi.Pointer<T> Function<T extends ffi.NativeType>(String symbolName)
  _lookup;
  MPV(ffi.DynamicLibrary dynamicLibrary) : _lookup = dynamicLibrary.lookup;
  MPV.fromLookup(
    ffi.Pointer<T> Function<T extends ffi.NativeType>(String symbolName) lookup,
  ) : _lookup = lookup;
  ffi.Pointer<ffi.Int8> mpv_error_string(int error) {
    return _mpv_error_string(error);
  }

  late final _mpv_error_stringPtr =
      _lookup<ffi.NativeFunction<ffi.Pointer<ffi.Int8> Function(ffi.Int32)>>(
        'mpv_error_string',
      );
  late final _mpv_error_string = _mpv_error_stringPtr
      .asFunction<ffi.Pointer<ffi.Int8> Function(int)>();
  void mpv_free(ffi.Pointer<ffi.Void> data) {
    return _mpv_free(data);
  }

  late final _mpv_freePtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>>(
        'mpv_free',
      );
  late final _mpv_free = _mpv_freePtr
      .asFunction<void Function(ffi.Pointer<ffi.Void>)>();
  ffi.Pointer<mpv_handle> mpv_create() {
    return _mpv_create();
  }

  late final _mpv_createPtr =
      _lookup<ffi.NativeFunction<ffi.Pointer<mpv_handle> Function()>>(
        'mpv_create',
      );
  late final _mpv_create = _mpv_createPtr
      .asFunction<ffi.Pointer<mpv_handle> Function()>();
  int mpv_initialize(ffi.Pointer<mpv_handle> ctx) {
    return _mpv_initialize(ctx);
  }

  late final _mpv_initializePtr =
      _lookup<ffi.NativeFunction<ffi.Int32 Function(ffi.Pointer<mpv_handle>)>>(
        'mpv_initialize',
      );
  late final _mpv_initialize = _mpv_initializePtr
      .asFunction<int Function(ffi.Pointer<mpv_handle>)>();
  void mpv_terminate_destroy(ffi.Pointer<mpv_handle> ctx) {
    return _mpv_terminate_destroy(ctx);
  }

  late final _mpv_terminate_destroyPtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<mpv_handle>)>>(
        'mpv_terminate_destroy',
      );
  late final _mpv_terminate_destroy = _mpv_terminate_destroyPtr
      .asFunction<void Function(ffi.Pointer<mpv_handle>)>();
  void mpv_free_node_contents(ffi.Pointer<mpv_node> node) {
    return _mpv_free_node_contents(node);
  }

  late final _mpv_free_node_contentsPtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<mpv_node>)>>(
        'mpv_free_node_contents',
      );
  late final _mpv_free_node_contents = _mpv_free_node_contentsPtr
      .asFunction<void Function(ffi.Pointer<mpv_node>)>();
  int mpv_set_option_string(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> name,
    ffi.Pointer<ffi.Int8> data,
  ) {
    return _mpv_set_option_string(ctx, name, data);
  }

  late final _mpv_set_option_stringPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Int8>,
            ffi.Pointer<ffi.Int8>,
          )
        >
      >('mpv_set_option_string');
  late final _mpv_set_option_string = _mpv_set_option_stringPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Int8>,
          ffi.Pointer<ffi.Int8>,
        )
      >();
  int mpv_command(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Pointer<ffi.Int8>> args,
  ) {
    return _mpv_command(ctx, args);
  }

  late final _mpv_commandPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Pointer<ffi.Int8>>,
          )
        >
      >('mpv_command');
  late final _mpv_command = _mpv_commandPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Pointer<ffi.Int8>>,
        )
      >();
  int mpv_command_ret(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Pointer<ffi.Int8>> args,
    ffi.Pointer<mpv_node> result,
  ) {
    return _mpv_command_ret(ctx, args, result);
  }

  late final _mpv_command_retPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Pointer<ffi.Int8>>,
            ffi.Pointer<mpv_node>,
          )
        >
      >('mpv_command_ret');
  late final _mpv_command_ret = _mpv_command_retPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Pointer<ffi.Int8>>,
          ffi.Pointer<mpv_node>,
        )
      >();
  int mpv_command_string(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> args,
  ) {
    return _mpv_command_string(ctx, args);
  }

  late final _mpv_command_stringPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(ffi.Pointer<mpv_handle>, ffi.Pointer<ffi.Int8>)
        >
      >('mpv_command_string');
  late final _mpv_command_string = _mpv_command_stringPtr
      .asFunction<
        int Function(ffi.Pointer<mpv_handle>, ffi.Pointer<ffi.Int8>)
      >();
  int mpv_command_async(
    ffi.Pointer<mpv_handle> ctx,
    int reply_userdata,
    ffi.Pointer<ffi.Pointer<ffi.Int8>> args,
  ) {
    return _mpv_command_async(ctx, reply_userdata, args);
  }

  late final _mpv_command_asyncPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Uint64,
            ffi.Pointer<ffi.Pointer<ffi.Int8>>,
          )
        >
      >('mpv_command_async');
  late final _mpv_command_async = _mpv_command_asyncPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          int,
          ffi.Pointer<ffi.Pointer<ffi.Int8>>,
        )
      >();
  int mpv_set_property(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> name,
    int format,
    ffi.Pointer<ffi.Void> data,
  ) {
    return _mpv_set_property(ctx, name, format, data);
  }

  late final _mpv_set_propertyPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Int8>,
            ffi.Int32,
            ffi.Pointer<ffi.Void>,
          )
        >
      >('mpv_set_property');
  late final _mpv_set_property = _mpv_set_propertyPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Int8>,
          int,
          ffi.Pointer<ffi.Void>,
        )
      >();
  int mpv_set_property_string(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> name,
    ffi.Pointer<ffi.Int8> data,
  ) {
    return _mpv_set_property_string(ctx, name, data);
  }

  late final _mpv_set_property_stringPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Int8>,
            ffi.Pointer<ffi.Int8>,
          )
        >
      >('mpv_set_property_string');
  late final _mpv_set_property_string = _mpv_set_property_stringPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Int8>,
          ffi.Pointer<ffi.Int8>,
        )
      >();
  int mpv_set_property_async(
    ffi.Pointer<mpv_handle> ctx,
    int reply_userdata,
    ffi.Pointer<ffi.Int8> name,
    int format,
    ffi.Pointer<ffi.Void> data,
  ) {
    return _mpv_set_property_async(ctx, reply_userdata, name, format, data);
  }

  late final _mpv_set_property_asyncPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Uint64,
            ffi.Pointer<ffi.Int8>,
            ffi.Int32,
            ffi.Pointer<ffi.Void>,
          )
        >
      >('mpv_set_property_async');
  late final _mpv_set_property_async = _mpv_set_property_asyncPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          int,
          ffi.Pointer<ffi.Int8>,
          int,
          ffi.Pointer<ffi.Void>,
        )
      >();
  int mpv_get_property(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> name,
    int format,
    ffi.Pointer<ffi.Void> data,
  ) {
    return _mpv_get_property(ctx, name, format, data);
  }

  late final _mpv_get_propertyPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Int8>,
            ffi.Int32,
            ffi.Pointer<ffi.Void>,
          )
        >
      >('mpv_get_property');
  late final _mpv_get_property = _mpv_get_propertyPtr
      .asFunction<
        int Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Int8>,
          int,
          ffi.Pointer<ffi.Void>,
        )
      >();
  ffi.Pointer<ffi.Int8> mpv_get_property_string(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> name,
  ) {
    return _mpv_get_property_string(ctx, name);
  }

  late final _mpv_get_property_stringPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Pointer<ffi.Int8> Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<ffi.Int8>,
          )
        >
      >('mpv_get_property_string');
  late final _mpv_get_property_string = _mpv_get_property_stringPtr
      .asFunction<
        ffi.Pointer<ffi.Int8> Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<ffi.Int8>,
        )
      >();
  int mpv_observe_property(
    ffi.Pointer<mpv_handle> mpv,
    int reply_userdata,
    ffi.Pointer<ffi.Int8> name,
    int format,
  ) {
    return _mpv_observe_property(mpv, reply_userdata, name, format);
  }

  late final _mpv_observe_propertyPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Uint64,
            ffi.Pointer<ffi.Int8>,
            ffi.Int32,
          )
        >
      >('mpv_observe_property');
  late final _mpv_observe_property = _mpv_observe_propertyPtr
      .asFunction<
        int Function(ffi.Pointer<mpv_handle>, int, ffi.Pointer<ffi.Int8>, int)
      >();
  int mpv_unobserve_property(
    ffi.Pointer<mpv_handle> mpv,
    int registered_reply_userdata,
  ) {
    return _mpv_unobserve_property(mpv, registered_reply_userdata);
  }

  late final _mpv_unobserve_propertyPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(ffi.Pointer<mpv_handle>, ffi.Uint64)
        >
      >('mpv_unobserve_property');
  late final _mpv_unobserve_property = _mpv_unobserve_propertyPtr
      .asFunction<int Function(ffi.Pointer<mpv_handle>, int)>();
  int mpv_request_log_messages(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.Int8> min_level,
  ) {
    return _mpv_request_log_messages(ctx, min_level);
  }

  late final _mpv_request_log_messagesPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(ffi.Pointer<mpv_handle>, ffi.Pointer<ffi.Int8>)
        >
      >('mpv_request_log_messages');
  late final _mpv_request_log_messages = _mpv_request_log_messagesPtr
      .asFunction<
        int Function(ffi.Pointer<mpv_handle>, ffi.Pointer<ffi.Int8>)
      >();
  ffi.Pointer<mpv_event> mpv_wait_event(
    ffi.Pointer<mpv_handle> ctx,
    double timeout,
  ) {
    return _mpv_wait_event(ctx, timeout);
  }

  late final _mpv_wait_eventPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Pointer<mpv_event> Function(ffi.Pointer<mpv_handle>, ffi.Double)
        >
      >('mpv_wait_event');
  late final _mpv_wait_event = _mpv_wait_eventPtr
      .asFunction<
        ffi.Pointer<mpv_event> Function(ffi.Pointer<mpv_handle>, double)
      >();
  void mpv_wakeup(ffi.Pointer<mpv_handle> ctx) {
    return _mpv_wakeup(ctx);
  }

  late final _mpv_wakeupPtr =
      _lookup<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<mpv_handle>)>>(
        'mpv_wakeup',
      );
  late final _mpv_wakeup = _mpv_wakeupPtr
      .asFunction<void Function(ffi.Pointer<mpv_handle>)>();
  void mpv_set_wakeup_callback(
    ffi.Pointer<mpv_handle> ctx,
    ffi.Pointer<ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>>
    cb,
    ffi.Pointer<ffi.Void> d,
  ) {
    return _mpv_set_wakeup_callback(ctx, cb, d);
  }

  late final _mpv_set_wakeup_callbackPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Void Function(
            ffi.Pointer<mpv_handle>,
            ffi.Pointer<
              ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>
            >,
            ffi.Pointer<ffi.Void>,
          )
        >
      >('mpv_set_wakeup_callback');
  late final _mpv_set_wakeup_callback = _mpv_set_wakeup_callbackPtr
      .asFunction<
        void Function(
          ffi.Pointer<mpv_handle>,
          ffi.Pointer<
            ffi.NativeFunction<ffi.Void Function(ffi.Pointer<ffi.Void>)>
          >,
          ffi.Pointer<ffi.Void>,
        )
      >();
  int mpv_hook_add(
    ffi.Pointer<mpv_handle> ctx,
    int reply_userdata,
    ffi.Pointer<ffi.Int8> name,
    int priority,
  ) {
    return _mpv_hook_add(ctx, reply_userdata, name, priority);
  }

  late final _mpv_hook_addPtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(
            ffi.Pointer<mpv_handle>,
            ffi.Uint64,
            ffi.Pointer<ffi.Int8>,
            ffi.Int32,
          )
        >
      >('mpv_hook_add');
  late final _mpv_hook_add = _mpv_hook_addPtr
      .asFunction<
        int Function(ffi.Pointer<mpv_handle>, int, ffi.Pointer<ffi.Int8>, int)
      >();
  int mpv_hook_continue(ffi.Pointer<mpv_handle> ctx, int id) {
    return _mpv_hook_continue(ctx, id);
  }

  late final _mpv_hook_continuePtr =
      _lookup<
        ffi.NativeFunction<
          ffi.Int32 Function(ffi.Pointer<mpv_handle>, ffi.Uint64)
        >
      >('mpv_hook_continue');
  late final _mpv_hook_continue = _mpv_hook_continuePtr
      .asFunction<int Function(ffi.Pointer<mpv_handle>, int)>();
}

final class mpv_handle extends ffi.Opaque {}

abstract class mpv_format {
  static const int MPV_FORMAT_NONE = 0;
  static const int MPV_FORMAT_STRING = 1;
  static const int MPV_FORMAT_OSD_STRING = 2;
  static const int MPV_FORMAT_FLAG = 3;
  static const int MPV_FORMAT_INT64 = 4;
  static const int MPV_FORMAT_DOUBLE = 5;
  static const int MPV_FORMAT_NODE = 6;
  static const int MPV_FORMAT_NODE_ARRAY = 7;
  static const int MPV_FORMAT_NODE_MAP = 8;
  static const int MPV_FORMAT_BYTE_ARRAY = 9;
}

final class mpv_node extends ffi.Struct {
  external UnnamedUnion1 u;
  @ffi.Int32()
  external int format;
}

final class UnnamedUnion1 extends ffi.Union {
  external ffi.Pointer<ffi.Int8> string;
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
  external ffi.Pointer<ffi.Pointer<ffi.Int8>> keys;
}

final class mpv_byte_array extends ffi.Struct {
  external ffi.Pointer<ffi.Void> data;
  @size_t()
  external int size;
}

typedef size_t = ffi.Uint64;

abstract class mpv_event_id {
  static const int MPV_EVENT_NONE = 0;
  static const int MPV_EVENT_SHUTDOWN = 1;
  static const int MPV_EVENT_LOG_MESSAGE = 2;
  static const int MPV_EVENT_GET_PROPERTY_REPLY = 3;
  static const int MPV_EVENT_SET_PROPERTY_REPLY = 4;
  static const int MPV_EVENT_COMMAND_REPLY = 5;
  static const int MPV_EVENT_START_FILE = 6;
  static const int MPV_EVENT_END_FILE = 7;
  static const int MPV_EVENT_FILE_LOADED = 8;
  static const int MPV_EVENT_TRACKS_CHANGED = 9;
  static const int MPV_EVENT_TRACK_SWITCHED = 10;
  static const int MPV_EVENT_IDLE = 11;
  static const int MPV_EVENT_PAUSE = 12;
  static const int MPV_EVENT_UNPAUSE = 13;
  static const int MPV_EVENT_TICK = 14;
  static const int MPV_EVENT_SCRIPT_INPUT_DISPATCH = 15;
  static const int MPV_EVENT_CLIENT_MESSAGE = 16;
  static const int MPV_EVENT_VIDEO_RECONFIG = 17;
  static const int MPV_EVENT_AUDIO_RECONFIG = 18;
  static const int MPV_EVENT_METADATA_UPDATE = 19;
  static const int MPV_EVENT_SEEK = 20;
  static const int MPV_EVENT_PLAYBACK_RESTART = 21;
  static const int MPV_EVENT_PROPERTY_CHANGE = 22;
  static const int MPV_EVENT_CHAPTER_CHANGE = 23;
  static const int MPV_EVENT_QUEUE_OVERFLOW = 24;
  static const int MPV_EVENT_HOOK = 25;
}

final class mpv_event_property extends ffi.Struct {
  external ffi.Pointer<ffi.Int8> name;
  @ffi.Int32()
  external int format;
  external ffi.Pointer<ffi.Void> data;
}

final class mpv_event_log_message extends ffi.Struct {
  external ffi.Pointer<ffi.Int8> prefix;
  external ffi.Pointer<ffi.Int8> level;
  external ffi.Pointer<ffi.Int8> text;
  @ffi.Int32()
  external int log_level;
}

final class mpv_event_hook extends ffi.Struct {
  external ffi.Pointer<ffi.Int8> name;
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
  external ffi.Pointer<ffi.Void> data;
}
