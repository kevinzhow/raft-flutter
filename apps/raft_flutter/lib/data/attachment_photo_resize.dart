import 'dart:async';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as image;

import 'workspace_uploads.dart';

const _minBytes = 3 * 1024 * 1024;
const _maxBytes = 64 * 1024 * 1024;
const _maxLongEdge = 2560;
// Limit the decoded raster as well as the compressed input. For photos above
// that limit, fallback uploads the original instead of allocating the raster.
const _maxPixels = 24 * 1000 * 1000;
const _queueTimeout = Duration(seconds: 60);
const _resizeTimeout = Duration(seconds: 15);

final _prepared = Expando<Future<Uint8List?>>();
Future<void> _queue = Future.value();

/// A transfer retry keeps the same payload and request identity. An abandoned
/// decode keeps its slot until it exits so a timeout never piles up decoders.
Future<Uint8List?>? prepareAttachmentPhoto(UploadDraft draft, String mimeType) {
  if (draft.sizeBytes < _minBytes ||
      draft.sizeBytes > _maxBytes ||
      (mimeType != 'image/jpeg' && mimeType != 'image/webp')) {
    return null;
  }
  final cached = _prepared[draft];
  if (cached != null) return cached;
  final result = Completer<Uint8List?>();
  // Cancellation may run synchronously during registration.
  _prepared[draft] = result.future;
  _enqueue(draft, mimeType, result);
  return result.future;
}

void _enqueue(
  UploadDraft draft,
  String mimeType,
  Completer<Uint8List?> result,
) {
  late final Timer waiting;
  Timer? working;
  void finish(Uint8List? value) {
    if (result.isCompleted) return;
    waiting.cancel();
    working?.cancel();
    result.complete(value);
  }

  waiting = Timer(_queueTimeout, () => finish(null));
  draft.cancel.whenCancelled(() {
    // A completed preparation has already fixed the payload for retries.
    if (result.isCompleted) return;
    if (identical(_prepared[draft], result.future)) _prepared[draft] = null;
    finish(null);
  });
  _queue = _queue.then((_) async {
    waiting.cancel();
    if (result.isCompleted) return;
    working = Timer(_resizeTimeout, () => finish(null));
    try {
      final bytes = await _read(draft);
      if (result.isCompleted || bytes == null) return;
      final prepared = await _encodeAwayFromUi(bytes, mimeType);
      finish(prepared);
    } catch (_) {
      // A read or codec failure falls back to the original payload.
    } finally {
      finish(null);
    }
  });
}

Future<Uint8List?> _read(UploadDraft draft) async {
  final local = draft.local;
  if (local == null) return draft.bytes;
  final output = BytesBuilder(copy: false);
  await for (final bytes in local.openRead()) {
    if (output.length + bytes.length > _maxBytes) return null;
    output.add(bytes);
  }
  return output.length == local.sizeBytes ? output.takeBytes() : null;
}

// Pass only the bytes and MIME into the worker, never the draft's open files
// or cancellation handle.
Future<Uint8List?> _encodeAwayFromUi(Uint8List bytes, String mimeType) =>
    Isolate.run(() => _resize(bytes, mimeType), debugName: 'attachment-photo');

Uint8List? _resize(Uint8List bytes, String mimeType) {
  final webp = mimeType == 'image/webp';
  final image.Decoder decoder = webp
      ? image.WebPDecoder()
      : image.JpegDecoder();
  final info = decoder.startDecode(bytes);
  if (info == null ||
      info.width <= 0 ||
      info.height <= 0 ||
      info.width * info.height > _maxPixels ||
      info is image.WebPInfo && info.hasAnimation) {
    return null;
  }
  final decoded = decoder.decodeFrame(0);
  if (decoded == null || decoded.width <= 0 || decoded.height <= 0) return null;
  final oriented = image.bakeOrientation(decoded);
  final largest = oriented.width > oriented.height
      ? oriented.width
      : oriented.height;
  final scale = _maxLongEdge / largest;
  final scaled = largest <= _maxLongEdge
      ? oriented
      : image.copyResize(
          oriented,
          width: (oriented.width * scale).round().clamp(1, _maxLongEdge),
          height: (oriented.height * scale).round().clamp(1, _maxLongEdge),
          interpolation: image.Interpolation.average,
        );
  scaled.exif = image.ExifData();
  final encoded = webp
      ? image.encodeWebP(scaled, lossless: false, quality: 85)
      : image.encodeJpg(scaled, quality: 85);
  return encoded.isNotEmpty && encoded.length * 10 < bytes.length * 7
      ? encoded
      : null;
}
