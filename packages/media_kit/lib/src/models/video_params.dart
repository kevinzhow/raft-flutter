class VideoParams {
  final String? pixelformat;

  final String? hwPixelformat;

  final int? w;

  final int? h;

  final int? dw;

  final int? dh;

  final double? aspect;

  final double? par;

  final String? colormatrix;

  final String? colorlevels;

  final String? primaries;

  final String? gamma;

  final double? sigPeak;

  final String? light;

  final String? chromaLocation;

  final int? rotate;

  final String? stereoIn;

  final int? averageBpp;

  final String? alpha;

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

  @override
  operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is VideoParams &&
        other.pixelformat == pixelformat &&
        other.hwPixelformat == hwPixelformat &&
        other.w == w &&
        other.h == h &&
        other.dw == dw &&
        other.dh == dh &&
        other.aspect == aspect &&
        other.par == par &&
        other.colormatrix == colormatrix &&
        other.colorlevels == colorlevels &&
        other.primaries == primaries &&
        other.gamma == gamma &&
        other.sigPeak == sigPeak &&
        other.light == light &&
        other.chromaLocation == chromaLocation &&
        other.rotate == rotate &&
        other.stereoIn == stereoIn &&
        other.averageBpp == averageBpp &&
        other.alpha == alpha;
  }

  @override
  int get hashCode =>
      pixelformat.hashCode ^
      hwPixelformat.hashCode ^
      w.hashCode ^
      h.hashCode ^
      dw.hashCode ^
      dh.hashCode ^
      aspect.hashCode ^
      par.hashCode ^
      colormatrix.hashCode ^
      colorlevels.hashCode ^
      primaries.hashCode ^
      gamma.hashCode ^
      sigPeak.hashCode ^
      light.hashCode ^
      chromaLocation.hashCode ^
      rotate.hashCode ^
      stereoIn.hashCode ^
      averageBpp.hashCode ^
      alpha.hashCode;

  @override
  String toString() =>
      'VideoParams('
      'pixelformat: $pixelformat, '
      'hwPixelformat: $hwPixelformat, '
      'w: $w, '
      'h: $h, '
      'dw: $dw, '
      'dh: $dh, '
      'aspect: $aspect, '
      'par: $par, '
      'colormatrix: $colormatrix, '
      'colorlevels: $colorlevels, '
      'primaries: $primaries, '
      'gamma: $gamma, '
      'sigPeak: $sigPeak, '
      'light: $light, '
      'chromaLocation: $chromaLocation, '
      'rotate: $rotate, '
      'stereoIn: $stereoIn, '
      'averageBpp: $averageBpp, '
      'alpha: $alpha'
      ')';
}
