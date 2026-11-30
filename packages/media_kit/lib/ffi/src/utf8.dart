import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:media_kit/ffi/src/allocation.dart';

final class Utf8 extends Opaque {}

String? _htmlCharsetChar(int b) {
  if (b < 32 || b > 255) return null;
  if (b >= 127 &&
      b <= 160 &&
      b != 129 &&
      b != 141 &&
      b != 143 &&
      b != 144 &&
      b != 157) {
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
        final characters = result.split('');
        for (int i = 0; i < length; i++) {
          if (characters[i] == '\uFFFD') {
            final replacement = _htmlCharsetChar(bytes[i]);
            if (replacement != null) characters[i] = replacement;
          }
        }
        return characters.join('');
      }
    } catch (_) {}
    return result;
  }

  static int _length(Pointer<Uint8> codeUnits) {
    var length = 0;
    while (codeUnits[length] != 0) {
      length++;
    }
    return length;
  }

  void _ensureNotNullptr(String operation) {
    if (this == nullptr) {
      throw UnsupportedError(
        "Operation '$operation' not allowed on a 'nullptr'.",
      );
    }
  }
}

extension StringUtf8Pointer on String {
  Pointer<Utf8> toNativeUtf8({Allocator allocator = malloc}) {
    final units = utf8.encode(this);
    final Pointer<Uint8> result = allocator<Uint8>(units.length + 1);
    final Uint8List nativeString = result.asTypedList(units.length + 1);
    nativeString.setAll(0, units);
    nativeString[units.length] = 0;
    return result.cast();
  }
}
