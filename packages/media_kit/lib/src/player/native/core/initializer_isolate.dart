import 'dart:ffi';
import 'dart:async';
import 'dart:isolate';
import 'dart:collection';

import 'package:media_kit/ffi/ffi.dart';
import 'package:media_kit/generated/libmpv/bindings.dart' as generated;
import 'package:media_kit/src/player/native/core/native_library.dart';
import 'package:media_kit/src/values.dart';

class InitializerIsolate {
  static InitializerIsolate? _instance;

  InitializerIsolate._(this.libmpv);

  factory InitializerIsolate() {
    _instance ??= InitializerIsolate._(NativeLibrary.path);
    return _instance!;
  }

  final String libmpv;

  Future<Pointer<generated.mpv_handle>> create(
    Future<void> Function(Pointer<generated.mpv_event>) callback, {
    Map<String, String> options = const {},
  }) async {
    final completer = Completer();
    final receiver = ReceivePort();
    late SendPort port;
    late Pointer<generated.mpv_handle> handle;
    final isolate = await Isolate.spawn(_mainloop, receiver.sendPort);
    receiver.listen((message) async {
      if (!completer.isCompleted && message is SendPort) {
        port = message;
        port.send(options);
        port.send(libmpv);
      } else if (!completer.isCompleted && message is int) {
        handle = Pointer.fromAddress(message);
        completer.complete();
      } else if (message != null) {
        Pointer<generated.mpv_event> event = Pointer.fromAddress(message);
        try {
          await callback(event);
        } catch (exception, stacktrace) {
          print(exception.toString());
          print(stacktrace.toString());
        }
        port.send(true);
      } else {
        receiver.close();
      }
    });
    await completer.future;

    _ports[handle.address] = port;
    _isolates[handle.address] = isolate;

    return handle;
  }

  void dispose(generated.MPV mpv, Pointer<generated.mpv_handle> handle) {
    final port = _ports[handle.address];
    final isolate = _isolates[handle.address];
    if (port != null && isolate != null) {
      port.send(null);

      _ports.remove(handle.address);
      _isolates.remove(handle.address);

      mpv.mpv_wakeup(handle);

      Future.delayed(const Duration(seconds: 2), () {
        isolate.kill(priority: Isolate.immediate);
      });
    }
  }

  static void _mainloop(SendPort port) async {
    Completer completer = Completer();

    final receiver = ReceivePort();
    port.send(receiver.sendPort);

    late Map<String, String> options;
    late generated.MPV mpv;

    bool disposed = false;

    Pointer<generated.mpv_handle>? handle;

    receiver.listen((message) {
      if (message is Map<String, String>) {
        options = message;
      } else if (message is String) {
        mpv = generated.MPV(DynamicLibrary.open(message));
        completer.complete();
      } else if (message is bool) {
        completer.complete();
      } else if (message == null) {
        if (handle != null) {
          disposed = true;
          completer.complete();
        }
      }
    });

    await completer.future;

    handle ??= mpv.mpv_create();

    for (final entry in options.entries) {
      final name = entry.key.toNativeUtf8();
      final value = entry.value.toNativeUtf8();
      mpv.mpv_set_option_string(handle, name.cast(), value.cast());
      calloc.free(name);
      calloc.free(value);
    }

    mpv.mpv_initialize(handle);
    port.send(handle.address);

    while (!disposed) {
      completer = Completer();
      final event = mpv.mpv_wait_event(handle, kReleaseMode ? -1 : 0.1);
      if (disposed) {
        break;
      }
      if (event.ref.event_id != generated.mpv_event_id.MPV_EVENT_NONE) {
        port.send(event.address);
        await completer.future;
      } else {
        // ignore: raft_lints/avoid_unreviewed_idle_work -- Upstream: follows a blocking mpv_wait_event, so it yields once per wake-up and does not spin.
        await Future.delayed(Duration.zero);
      }
    }

    port.send(null);
    receiver.close();
  }

  final _ports = HashMap<int, SendPort>();
  final _isolates = HashMap<int, Isolate>();
}
