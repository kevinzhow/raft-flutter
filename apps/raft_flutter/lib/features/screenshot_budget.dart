import 'dart:typed_data';
import 'dart:math' as math;

const screenshotPixelBudget = 16000000;

const screenshotMaxCssHeight = 4096.0;

double? planScreenshotPixelRatio(
  double cssWidth,
  double cssHeight,
  double preferred, {
  int budget = screenshotPixelBudget,
  double maxCssHeight = screenshotMaxCssHeight,
}) {
  if (cssHeight > maxCssHeight) return null;
  for (final ratio in [
    preferred,
    ...[3.0, 2.0, 1.0].where((r) => r < preferred),
  ]) {
    final width = (cssWidth * ratio).ceil(),
        height = (cssHeight * ratio).ceil();
    if (width > 0 && height > 0 && width * height <= budget) return ratio;
  }
  return null;
}

typedef ScreenshotBand = ({double top, double height, double pixelRatio});

List<ScreenshotBand> planScreenshotBands({
  required double width,
  required List<double> rowHeights,
  required double preferredRatio,
}) {
  if (rowHeights.isEmpty || width <= 0) return const [];
  final total = rowHeights.fold(0.0, (height, row) => height + row);
  final singleRatio = planScreenshotPixelRatio(width, total, preferredRatio);
  if (singleRatio != null) {
    return [(top: 0, height: total, pixelRatio: singleRatio)];
  }
  final pageRatio = planScreenshotPixelRatio(width, 1, preferredRatio);
  if (pageRatio == null) return const [];
  final limit = math.min(
    screenshotMaxCssHeight,
    (screenshotPixelBudget ~/ (width * pageRatio).ceil()) / pageRatio,
  );
  final pages = <ScreenshotBand>[];
  var top = 0.0, held = 0.0;
  void flush() {
    if (held <= 0) return;
    pages.add((top: top, height: held, pixelRatio: pageRatio));
    top += held;
    held = 0;
  }

  for (final row in rowHeights) {
    if (row + held > limit) flush();
    var left = row;
    while (left > limit) {
      held = limit;
      flush();
      left -= limit;
    }
    held += left;
    if (row > limit) flush();
  }
  flush();
  return pages;
}

enum ScreenshotInvalidReason { notPng, emptyBlob, undecodable, zeroSize }

class ScreenshotInvalidOutputError implements Exception {
  const ScreenshotInvalidOutputError(this.reason);
  final ScreenshotInvalidReason reason;
  @override
  String toString() => 'Rendered image is unusable (${reason.name})';
}

const _pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

void validateScreenshotPng(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw const ScreenshotInvalidOutputError(ScreenshotInvalidReason.emptyBlob);
  }
  if (bytes.length < 8 ||
      !List.generate(8, (i) => bytes[i] == _pngSignature[i]).every((v) => v)) {
    throw const ScreenshotInvalidOutputError(ScreenshotInvalidReason.notPng);
  }
  if (bytes.length < 24) {
    throw const ScreenshotInvalidOutputError(
      ScreenshotInvalidReason.undecodable,
    );
  }
  final header = ByteData.sublistView(bytes);
  if (header.getUint32(16) == 0 || header.getUint32(20) == 0) {
    throw const ScreenshotInvalidOutputError(ScreenshotInvalidReason.zeroSize);
  }
}
