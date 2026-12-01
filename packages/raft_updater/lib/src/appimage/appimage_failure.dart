import 'package:flutter/foundation.dart';

enum AppImageUpdateFailureKind {
  network,
  http,
  noDeltaFile,
  releaseMismatch,
  rangesUnsupported,
  diskFull,
  notWritable,
  missingChecksum,
  missingSignature,
  badSignature,
  verification,
  replace,
  cancelled,
  unexpected,
}

@immutable
class AppImageUpdateFailure implements Exception {
  const AppImageUpdateFailure(this.kind, [this.detail = '']);
  final AppImageUpdateFailureKind kind;
  final String detail;
  @override
  String toString() =>
      'AppImageUpdateFailure(${kind.name}${detail.isEmpty ? '' : ': $detail'})';
}
