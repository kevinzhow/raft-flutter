import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:safe_local_storage/safe_local_storage.dart';
import 'package:synchronized/synchronized.dart';

import 'package:media_kit/ffi/src/allocation.dart';
import 'package:media_kit/src/player/native/utils/temp_file.dart';
import 'package:media_kit/src/values.dart';

typedef NativeReferenceHolderCallback = void Function(List<Pointer<Void>>);

class NativeReferenceHolder {
  static const int kReferenceBufferSize = 512;
  static const String kTag = 'media_kit: NativeReferenceHolder:';
  static final NativeReferenceHolder instance = NativeReferenceHolder._();
  static bool initialized = false;
  NativeReferenceHolder._();

  final Lock _lock = Lock();
  final Completer<void> _completer = Completer<void>();
  final File _file = File(
    path.join(
      TempFile.directory,
      'com.alexmercerind.media_kit.NativeReferenceHolder.$pid',
    ),
  );
  late final Pointer<IntPtr> _referenceBuffer;

  static void ensureInitialized(NativeReferenceHolderCallback callback) {
    if (!kDebugMode || initialized) return;
    initialized = true;
    instance._ensureInitialized(callback);
  }

  void _ensureInitialized(NativeReferenceHolderCallback callback) async {
    if (!await _file.exists_()) {
      _referenceBuffer = calloc<IntPtr>(kReferenceBufferSize);
      await _file.write_('${_referenceBuffer.address}');
      print('$kTag Allocated ${_referenceBuffer.address}');
    } else {
      final address = int.parse((await _file.readAsString_())!);
      _referenceBuffer = Pointer<IntPtr>.fromAddress(address);
      print('$kTag Located $address');
    }
    final references = <Pointer<Void>>[];
    for (var i = 0; i < kReferenceBufferSize; i++) {
      final ptr = _referenceBuffer + i;
      final addr = ptr.value;
      ptr.value = 0;
      if (addr != 0) references.add(Pointer.fromAddress(addr));
    }
    callback(references);
    _completer.complete();
  }

  Future<void> _update(Pointer ref, int match, int replace) async {
    if (!initialized || ref == nullptr) return;
    await _completer.future;
    return _lock.synchronized(() async {
      for (var i = 0; i < kReferenceBufferSize; i++) {
        final slot = _referenceBuffer + i;
        if (slot.value == match) {
          slot.value = replace;
          break;
        }
      }
    });
  }

  Future<void> add(Pointer reference) =>
      _update(reference, 0, reference.address);
  Future<void> remove(Pointer reference) =>
      _update(reference, reference.address, 0);
}
