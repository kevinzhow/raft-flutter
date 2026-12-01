import 'package:collection/collection.dart';

class VideoParams {
  final String? pixelformat,
      hwPixelformat,
      colormatrix,
      colorlevels,
      primaries,
      gamma,
      light,
      chromaLocation,
      stereoIn,
      alpha;
  final int? w, h, dw, dh, rotate, averageBpp;
  final double? aspect, par, sigPeak;

  const VideoParams({
    this.pixelformat,
    this.hwPixelformat,
    this.w,
    this.h,
    this.dw,
    this.dh,
    this.aspect,
    this.par,
    this.colormatrix,
    this.colorlevels,
    this.primaries,
    this.gamma,
    this.sigPeak,
    this.light,
    this.chromaLocation,
    this.rotate,
    this.stereoIn,
    this.averageBpp,
    this.alpha,
  });

  List<Object?> get _props => [
    pixelformat,
    hwPixelformat,
    w,
    h,
    dw,
    dh,
    aspect,
    par,
    colormatrix,
    colorlevels,
    primaries,
    gamma,
    sigPeak,
    light,
    chromaLocation,
    rotate,
    stereoIn,
    averageBpp,
    alpha,
  ];

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VideoParams &&
          const ListEquality().equals(_props, other._props));

  @override
  int get hashCode => Object.hashAll(_props);

  @override
  String toString() =>
      'VideoParams(pixelformat: $pixelformat, hwPixelformat: $hwPixelformat, w: $w, h: $h, dw: $dw, dh: $dh, aspect: $aspect, par: $par, colormatrix: $colormatrix, colorlevels: $colorlevels, primaries: $primaries, gamma: $gamma, sigPeak: $sigPeak, light: $light, chromaLocation: $chromaLocation, rotate: $rotate, stereoIn: $stereoIn, averageBpp: $averageBpp, alpha: $alpha)';
}
