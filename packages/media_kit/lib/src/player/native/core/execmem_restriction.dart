// ignore_for_file: constant_identifier_names

import 'dart:ffi';
import 'dart:io';

final bool isExecmemRestricted = _checkIfExecmemRestricted();

bool _checkIfExecmemRestricted() {
  if (Platform.isLinux || Platform.isAndroid) {
    try {
      final libs = DynamicLibrary.process();
      final mmap = libs.lookupFunction<MmapFunctionNative, MmapFunctionDart>(
        'mmap',
        isLeaf: true,
      );
      final munmap = libs
          .lookupFunction<MunmapFunctionNative, MunmapFunctionDart>(
            'munmap',
            isLeaf: true,
          );
      final mapping = mmap(
        nullptr,
        4096,
        PROT_READ | PROT_EXEC,
        MAP_PRIVATE | MAP_ANONYMOUS,
        -1,
        0,
      );
      if (mapping.address == MAP_FAILED) {
        return true;
      }
      munmap(mapping, 4096);
    } catch (_) {}
  }
  return false;
}

const PROT_READ = 0x1;
const PROT_WRITE = 0x2;
const PROT_EXEC = 0x4;

const MAP_FAILED = -1;
const MAP_PRIVATE = 0x2;
const MAP_ANONYMOUS = 0x20;

typedef MmapFunctionNative = Pointer<Void> Function(
  Pointer<Void>,
  Size,
  Int32,
  Int32,
  Int32,
  Long,
);
typedef MmapFunctionDart = Pointer<Void> Function(
  Pointer<Void>,
  int,
  int,
  int,
  int,
  int,
);

typedef MunmapFunctionNative = Int32 Function(Pointer<Void>, Size);
typedef MunmapFunctionDart = int Function(Pointer<Void>, int);
