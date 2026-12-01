import 'dart:convert';
import 'dart:ffi';

import 'package:media_kit/ffi/src/allocation.dart';

final class Utf8 extends Opaque {}

String? _htmlCharsetChar(int b) {
  if (b < 32 || b > 255) return null;
  if (b >= 127 && b <= 160 && !const {129, 141, 143, 144, 157}.contains(b)) {
    return ' ';
  }
  return String.fromCharCode(b);
}

extension Utf8Pointer on Pointer<Utf8> {
  int get length {
    _ensureNotNullptr('length');
    return _length(cast<Uint8>());
  }

  String toDartString({int? length}) {
    _ensureNotNullptr('toDartString');
    final codeUnits = cast<Uint8>();
    if (length != null) {
      RangeError.checkNotNegative(length, 'length');
    } else {
      length = _length(codeUnits);
    }
    final bytes = codeUnits.asTypedList(length);
    final result = utf8.decode(bytes, allowMalformed: true);
    try {
      if (result.contains('\uFFFD')) {
        final chars = result.split('');
        for (var i = 0; i < length; i++) {
          if (chars[i] == '\uFFFD') {
            chars[i] = _htmlCharsetChar(bytes[i]) ?? chars[i];
          }
        }
        return chars.join();
      }
    } catch (_) {}
    return result;
  }

  static int _length(Pointer<Uint8> codeUnits) {
    var len = 0;
    while (codeUnits[len] != 0) {
      len++;
    }
    return len;
  }

  void _ensureNotNullptr(String op) {
    if (this == nullptr) {
      throw UnsupportedError("Operation '$op' not allowed on a 'nullptr'.");
    }
  }
}

extension StringUtf8Pointer on String {
  Pointer<Utf8> toNativeUtf8({Allocator allocator = malloc}) {
    final units = utf8.encode(this);
    final result = allocator<Uint8>(units.length + 1);
    result.asTypedList(units.length + 1)
      ..setAll(0, units)
      ..[units.length] = 0;
    return result.cast();
  }
}
