import 'dart:ffi';

import 'package:media_kit/generated/libmpv/bindings.dart' as generated;
import 'package:media_kit/src/player/native/core/execmem_restriction.dart';
import 'package:media_kit/src/player/native/core/initializer_isolate.dart';
import 'package:media_kit/src/player/native/core/initializer_native_callable.dart';

class Initializer {
  static Initializer? _instance;
  Initializer._(this.mpv);
  factory Initializer(generated.MPV mpv) => _instance ??= Initializer._(mpv);
  final generated.MPV mpv;

  Future<Pointer<generated.mpv_handle>> create(
    Future<void> Function(Pointer<generated.mpv_event>) callback, {
    Map<String, String> options = const {},
  }) => isExecmemRestricted
      ? InitializerIsolate().create(callback, options: options)
      : InitializerNativeCallable(mpv).create(callback, options: options);

  void dispose(Pointer<generated.mpv_handle> ctx) => isExecmemRestricted
      ? InitializerIsolate().dispose(mpv, ctx)
      : InitializerNativeCallable(mpv).dispose(ctx);
}
