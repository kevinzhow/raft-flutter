import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'avatar_image_cache.dart';

const double raftZoomableImageScale = 2.5;

const int raftImageBucketStep = 64;

// ignore: raft_lints/avoid_raw_image_decode -- The sized-image helper itself: the only place raw providers are built and wrapped so the decode size is the display size.
ImageProvider<Object> raftPublicNetworkImage(String url) => NetworkImage(url);

Future<bool> raftEvictMemoryImage(Uint8List bytes) =>
    // ignore: raft_lints/avoid_raw_image_decode -- The sized-image helper itself: the only place raw providers are built and wrapped so the decode size is the display size.
    MemoryImage(bytes).evict();

int raftPhysicalExtent(double logical, double devicePixelRatio) =>
    math.max(1, (logical * devicePixelRatio - 1e-6).ceil());

ImageProvider<Object> raftSizedImage(
  ImageProvider<Object> provider, {
  double? logicalWidth,
  double? logicalHeight,
  required double devicePixelRatio,
  BoxFit fit = BoxFit.cover,
  double zoom = 1,
  bool avatar = false,
  bool bucket = false,
}) {
  int? extent(double? logical) {
    if (logical == null || !logical.isFinite || logical <= 0) return null;
    final px = raftPhysicalExtent(logical * zoom, devicePixelRatio);
    if (avatar) return raftBucketExtent(px);
    return bucket
        ? (px + raftImageBucketStep - 1) ~/
              raftImageBucketStep *
              raftImageBucketStep
        : px;
  }

  final w = extent(logicalWidth), h = extent(logicalHeight);
  if (w == null && h == null) return provider;
  return RaftSizedImageProvider(
    provider,
    width: w,
    height: h,
    cover: fit == BoxFit.cover || fit == BoxFit.fill,
    hot: avatar,
  );
}

({int width, int height}) raftSizedImageTarget({
  required int intrinsicWidth,
  required int intrinsicHeight,
  int? width,
  int? height,
  required bool cover,
}) {
  double? sx = width == null ? null : width / intrinsicWidth;
  double? sy = height == null ? null : height / intrinsicHeight;
  final double scale;
  if (sx != null && sy != null) {
    scale = cover ? math.max(sx, sy) : math.min(sx, sy);
  } else {
    scale = (sx ?? sy)!;
  }
  if (scale >= 1) return (width: intrinsicWidth, height: intrinsicHeight);
  return (
    width: math.max(1, (intrinsicWidth * scale).ceil()),
    height: math.max(1, (intrinsicHeight * scale).ceil()),
  );
}

@immutable
class RaftSizedImageKey {
  const RaftSizedImageKey._(
    this._inner,
    this._width,
    this._height,
    this._cover,
  );
  final Object _inner;
  final int? _width, _height;
  final bool _cover;

  Object get source => _inner;

  @override
  bool operator ==(Object other) =>
      other is RaftSizedImageKey &&
      other._inner == _inner &&
      other._width == _width &&
      other._height == _height &&
      other._cover == _cover;
  @override
  int get hashCode => Object.hash(_inner, _width, _height, _cover);
}

@immutable
class RaftSizedImageProvider extends ImageProvider<RaftSizedImageKey> {
  const RaftSizedImageProvider(
    this.imageProvider, {
    this.width,
    this.height,
    this.cover = true,
    this.hot = false,
  }) : assert(width != null || height != null);
  final ImageProvider<Object> imageProvider;

  final int? width, height;
  final bool cover;

  final bool hot;

  @override
  Future<RaftSizedImageKey> obtainKey(ImageConfiguration configuration) {
    Completer<RaftSizedImageKey>? completer;
    SynchronousFuture<RaftSizedImageKey>? result;
    imageProvider.obtainKey(configuration).then((Object key) {
      final k = RaftSizedImageKey._(key, width, height, cover);
      if (completer == null) {
        result = SynchronousFuture<RaftSizedImageKey>(k);
      } else {
        completer.complete(k);
      }
    });
    if (result != null) return result!;
    completer = Completer<RaftSizedImageKey>();
    return completer.future;
  }

  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    RaftSizedImageKey key,
    ImageErrorListener handleError,
  ) {
    super.resolveStreamForKey(configuration, stream, key, handleError);
    if (hot) RaftHotImages.instance.touch(key);
    final inner = imageProvider;
    if (inner is RaftAvatarImageProvider) inner.service.noteUse(inner.url);
  }

  @override
  ImageStreamCompleter loadImage(
    RaftSizedImageKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> decodeSized(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) {
      assert(
        getTargetSize == null,
        'RaftSizedImageProvider cannot wrap a provider that sets getTargetSize.',
      );
      return decode(
        buffer,
        getTargetSize: (intrinsicWidth, intrinsicHeight) {
          final t = raftSizedImageTarget(
            intrinsicWidth: intrinsicWidth,
            intrinsicHeight: intrinsicHeight,
            width: width,
            height: height,
            cover: cover,
          );
          return ui.TargetImageSize(width: t.width, height: t.height);
        },
      );
    }

    if (hot) {
      final held = RaftHotImages.instance.completerFor(key);
      if (held != null) return held;
    }
    final completer = imageProvider.loadImage(key._inner, decodeSized);
    if (hot) {
      final w = width ?? height!, h = height ?? width!;
      RaftHotImages.instance.hold(key, completer, w * h * 4);
    }
    if (!kReleaseMode) {
      completer.debugLabel =
          '${completer.debugLabel} - Sized(${width}x$height)';
    }
    completer.addEphemeralErrorListener((Object exception, StackTrace? stack) {
      // ignore: raft_lints/avoid_unreviewed_idle_work -- One-shot image cache eviction after a load error.
      scheduleMicrotask(() {
        PaintingBinding.instance.imageCache.evict(key);
        RaftHotImages.instance.release(key);
      });
    });
    return completer;
  }

  @override
  bool operator ==(Object other) =>
      other is RaftSizedImageProvider &&
      other.imageProvider == imageProvider &&
      other.width == width &&
      other.height == height &&
      other.cover == cover &&
      other.hot == hot;
  @override
  int get hashCode => Object.hash(imageProvider, width, height, cover, hot);
  @override
  String toString() =>
      'RaftSizedImageProvider($imageProvider, ${width}x$height, '
      '${cover ? 'cover' : 'fit'})';
}

class RaftSizedImage extends StatefulWidget {
  const RaftSizedImage({
    super.key,
    required this.image,
    this.width,
    this.height,
    this.fit,
    this.zoom = 1,
    this.evictOnDispose = false,
    this.avatar = false,
    this.bucket = false,
    this.alignment = Alignment.center,
    this.filterQuality = FilterQuality.medium,
    this.gaplessPlayback = false,
    this.excludeFromSemantics = false,
    this.semanticLabel,
    this.frameBuilder,
    this.errorBuilder,
  });

  RaftSizedImage.avatar(
    String url, {
    Key? key,
    double? width,
    double? height,
    BoxFit? fit,
    Alignment alignment = Alignment.center,
    FilterQuality filterQuality = FilterQuality.medium,
    bool gaplessPlayback = true,
    bool excludeFromSemantics = false,
    String? semanticLabel,
    ImageFrameBuilder? frameBuilder,
    ImageErrorWidgetBuilder? errorBuilder,
  }) : this(
         key: key,
         image: RaftAvatarImageProvider(url),
         width: width,
         height: height,
         fit: fit,
         avatar: true,
         alignment: alignment,
         filterQuality: filterQuality,
         gaplessPlayback: gaplessPlayback,
         excludeFromSemantics: excludeFromSemantics,
         semanticLabel: semanticLabel,
         frameBuilder: frameBuilder,
         errorBuilder: errorBuilder,
       );

  RaftSizedImage.network(
    String url, {
    Key? key,
    double? width,
    double? height,
    BoxFit? fit,
    double zoom = 1,
    bool bucket = false,
    Alignment alignment = Alignment.center,
    FilterQuality filterQuality = FilterQuality.medium,
    bool gaplessPlayback = false,
    bool excludeFromSemantics = false,
    String? semanticLabel,
    ImageFrameBuilder? frameBuilder,
    ImageErrorWidgetBuilder? errorBuilder,
  }) : this(
         key: key,
         // ignore: raft_lints/avoid_raw_image_decode -- The sized-image helper itself: the only place raw providers are built and wrapped so the decode size is the display size.
         image: NetworkImage(url),
         width: width,
         height: height,
         fit: fit,
         zoom: zoom,
         bucket: bucket,
         alignment: alignment,
         filterQuality: filterQuality,
         gaplessPlayback: gaplessPlayback,
         excludeFromSemantics: excludeFromSemantics,
         semanticLabel: semanticLabel,
         frameBuilder: frameBuilder,
         errorBuilder: errorBuilder,
       );

  RaftSizedImage.memory(
    Uint8List bytes, {
    Key? key,
    double? width,
    double? height,
    BoxFit? fit,
    double zoom = 1,
    bool evictOnDispose = false,
    bool bucket = false,
    Alignment alignment = Alignment.center,
    FilterQuality filterQuality = FilterQuality.medium,
    bool gaplessPlayback = false,
    bool excludeFromSemantics = false,
    String? semanticLabel,
    ImageFrameBuilder? frameBuilder,
    ImageErrorWidgetBuilder? errorBuilder,
  }) : this(
         key: key,
         // ignore: raft_lints/avoid_raw_image_decode -- The sized-image helper itself: the only place raw providers are built and wrapped so the decode size is the display size.
         image: MemoryImage(bytes),
         width: width,
         height: height,
         fit: fit,
         zoom: zoom,
         evictOnDispose: evictOnDispose,
         bucket: bucket,
         alignment: alignment,
         filterQuality: filterQuality,
         gaplessPlayback: gaplessPlayback,
         excludeFromSemantics: excludeFromSemantics,
         semanticLabel: semanticLabel,
         frameBuilder: frameBuilder,
         errorBuilder: errorBuilder,
       );

  final ImageProvider<Object> image;
  final double? width, height;
  final BoxFit? fit;
  final double zoom;
  final bool evictOnDispose;

  final bool avatar;

  final bool bucket;
  final Alignment alignment;
  final FilterQuality filterQuality;
  final bool gaplessPlayback, excludeFromSemantics;
  final String? semanticLabel;
  final ImageFrameBuilder? frameBuilder;
  final ImageErrorWidgetBuilder? errorBuilder;

  @override
  State<RaftSizedImage> createState() => _RaftSizedImageState();
}

class _RaftSizedImageState extends State<RaftSizedImage> {
  final Set<ImageProvider<Object>> _built = {};

  RaftImageBytes? _watching;
  ImageProvider<Object>? _lastProvider;
  var _revision = 0;

  void _watch() {
    final image = widget.image;
    final service = widget.avatar && image is RaftAvatarImageProvider
        ? image.service
        : null;
    if (identical(service, _watching)) return;
    _watching?.removeChangeListener(_changed);
    _watching = service?..addChangeListener(_changed);
  }

  void _changed(String key) {
    final image = widget.image;
    final provider = _lastProvider;
    if (!mounted ||
        image is! RaftAvatarImageProvider ||
        image.stable != key ||
        provider == null) {
      return;
    }
    precacheImage(provider, context, onError: (_, _) {}).then((_) {
      if (mounted) setState(() => _revision++);
    });
  }

  @override
  void initState() {
    super.initState();
    _watch();
  }

  void _evictBuilt(ImageProvider<Object> source) {
    for (final p in _built) {
      unawaited(p.evict());
    }
    unawaited(source.evict());
    _built.clear();
  }

  @override
  void didUpdateWidget(RaftSizedImage old) {
    super.didUpdateWidget(old);
    _watch();
    if (old.evictOnDispose && old.image != widget.image) _evictBuilt(old.image);
  }

  @override
  void dispose() {
    _watching?.removeChangeListener(_changed);
    _watching = null;
    if (widget.evictOnDispose) _evictBuilt(widget.image);
    _built.clear();
    super.dispose();
  }

  Widget _build(BuildContext context, double? w, double? h) {
    final dpr =
        MediaQuery.maybeDevicePixelRatioOf(context) ??
        View.maybeOf(context)?.devicePixelRatio ??
        1.0;
    final fit = widget.fit ?? BoxFit.scaleDown;
    final provider = raftSizedImage(
      widget.image,
      logicalWidth: w,
      logicalHeight: h,
      devicePixelRatio: dpr,
      fit: fit,
      zoom: widget.zoom,
      avatar: widget.avatar,
      bucket: widget.bucket,
    );
    if (widget.evictOnDispose) _built.add(provider);
    _lastProvider = provider;
    // ignore: raft_lints/avoid_raw_image_decode -- The sized-image helper itself: the only place raw providers are built and wrapped so the decode size is the display size.
    return Image(
      key: _revision == 0 ? null : ValueKey(_revision),
      image: provider,
      width: widget.width,
      height: widget.height,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: widget.filterQuality,
      gaplessPlayback: widget.gaplessPlayback,
      excludeFromSemantics: widget.excludeFromSemantics,
      semanticLabel: widget.semanticLabel,
      frameBuilder: widget.frameBuilder,
      errorBuilder: widget.errorBuilder,
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.width, h = widget.height;
    bool fixed(double? v) => v != null && v.isFinite;
    if (fixed(w) && fixed(h)) return _build(context, w, h);
    return LayoutBuilder(
      builder: (context, constraints) => _build(
        context,
        fixed(w) ? w : constraints.maxWidth,
        fixed(h) ? h : constraints.maxHeight,
      ),
    );
  }
}
