import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_image_repository.dart';
import '../data/workspace_controller.dart';
import 'attachment_image_zoom.dart';
import 'attachment_transfer_view.dart';
import 'media_items.dart';

class AttachmentLightboxGallery {
  const AttachmentLightboxGallery({
    required this.index,
    required this.thumbnails,
    required this.onSelect,
    this.items,
  });
  final int index;
  final List<ImageProvider?> thumbnails;
  final ValueChanged<int> onSelect;

  final List<MediaItem>? items;
  int get count => thumbnails.length;
}

class AttachmentImageLightbox extends StatelessWidget {
  const AttachmentImageLightbox({
    super.key,
    required this.title,
    required this.zoom,
    required this.onClose,
    required this.child,
    this.subtitle,
    this.kind,
    this.actions = const [],
    this.mediaActions = const [],
    this.shortcuts = const {},
    this.gallery,
    this.page = false,
    this.chrome,
    this.caption,
    this.dismissEnabled = true,
    this.onDismissDrag,
  });
  final String title;
  final String? subtitle;

  final MediaKind? kind;
  final TransformationController zoom;
  final VoidCallback onClose;
  final Widget child;

  final List<Widget> actions;

  final List<RaftMediaAction> mediaActions;
  final Map<ShortcutActivator, VoidCallback> shortcuts;
  final AttachmentLightboxGallery? gallery;
  final bool page;

  final ValueListenable<bool>? chrome;
  final String? caption;
  final bool dismissEnabled;

  final ValueChanged<bool>? onDismissDrag;

  @override
  Widget build(BuildContext context) {
    final g = gallery != null && gallery!.count > 1 ? gallery : null;
    final strip = g == null
        ? null
        : RaftMediaStrip(
            compact: page,
            index: g.index,
            onSelect: g.onSelect,
            items: [
              for (var i = 0; i < g.count; i++)
                RaftMediaStripItem(
                  thumbnail: g.thumbnails[i],
                  video: g.items?[i].isVideo ?? false,
                  duration: g.items?[i].duration,
                  label: raftFormat(
                    context,
                    (g.items?[i].isVideo ?? false)
                        ? 'Video {index} of {count}'
                        : 'Image {index} of {count}',
                    {'index': i + 1, 'count': g.count},
                  ),
                ),
            ],
          );
    final counter = g == null
        ? null
        : RaftLightboxCounter(index: g.index, count: g.count);
    if (page) {
      return RaftMediaImmersiveShell(
        title: title,
        subtitle: subtitle,
        chrome: chrome ?? const _Always(),
        onClose: onClose,
        counter: counter,
        actions: mediaActions,
        strip: strip,
        caption: caption,
        shortcuts: shortcuts,
        dismissEnabled: dismissEnabled,
        onDismissDrag: onDismissDrag,
        child: child,
      );
    }
    return RaftAttachmentLightbox(
      title: title,
      subtitle: subtitle,
      leading: kind == null
          ? null
          : RaftIcon(
              kind == MediaKind.video ? RaftGlyph.video : RaftGlyph.image,
              size: 16,
            ),
      titleBold: true,
      shortcuts: shortcuts,
      onResetZoom: () => zoom.value = Matrix4.identity(),
      onClose: onClose,
      meta: counter,
      actions: actions,
      overlayInset: strip == null ? 0 : raftMediaDesktopStripBand,
      overlay: strip,
      child: child,
    );
  }
}

class _Always extends ValueListenable<bool> {
  const _Always();
  @override
  bool get value => true;
  @override
  void addListener(VoidCallback listener) {}
  @override
  void removeListener(VoidCallback listener) {}
}

class AttachmentLightboxImage extends StatefulWidget {
  const AttachmentLightboxImage({
    super.key,
    required this.imageKey,
    required this.zoom,
    this.acquire,
    this.image,
    required this.placeholder,
    required this.previewFailed,
    this.title = '',
    this.transferTotalHint,
    this.imageSize,
    this.onReady,
    this.settledBefore = false,
    this.heroTag,
    this.onTap,
    this.onZoomGesture,
    this.closeOnTapOutside = true,
  });

  final Object? heroTag;

  final VoidCallback? onTap;

  final VoidCallback? onZoomGesture;

  final bool closeOnTapOutside;

  final bool settledBefore;

  final VoidCallback? onReady;

  final String title;
  final Key imageKey;
  final TransformationController zoom;

  final WorkspaceAttachmentImageLease Function()? acquire;

  final ImageProvider? image;
  final ImageProvider? placeholder;
  final bool previewFailed;

  final int? transferTotalHint;

  final Size? imageSize;
  @override
  State<AttachmentLightboxImage> createState() =>
      AttachmentLightboxImageState();
}

class AttachmentLightboxImageState extends State<AttachmentLightboxImage> {
  WorkspaceAttachmentImageLease? lease;
  AttachmentTransferView? transfer;
  ImageProvider? full;
  Object? failure;
  bool get failed => failure != null;
  bool get _canRetry => failure is! AttachmentImageDecodeFailed;
  bool get _downloadFailed =>
      failure is! AttachmentImageBudgetExceeded &&
      failure is! AttachmentImageDecodeFailed &&
      failure is! AttachmentImageDecodeUnavailable;

  String get _failureMessage => switch (failure) {
    AttachmentImageBudgetExceeded() => 'Not enough memory to preview this image. Download it to open in another app.',
    AttachmentImageDecodeFailed() =>
      'Cannot decode this image. Download it to open in another app.',
    AttachmentImageDecodeUnavailable() => 'Cannot prepare this image preview right now. Try again or download it to open in another app.',
    _ => 'Failed to load image',
  };

  static const progressDelay = Duration(milliseconds: 300);
  bool progressShown = false;
  Timer? _progressTimer;

  Future<void> settled = Future<void>.value();

  @override
  void initState() {
    super.initState();
    full = widget.image;
    if (widget.acquire != null) {
      settled = load();
      unawaited(settled);
    } else {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onReady?.call(),
      );
    }
  }

  Future<void> load() async {
    final WorkspaceAttachmentImageLease next;
    try {
      next = widget.acquire!();
    } catch (error) {
      failure = error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    lease = next;
    transfer = AttachmentTransferView(next.lease.progress);
    final ready = next.lease.value;
    if (ready == null && !widget.settledBefore) _startProgressDelay();
    if (ready != null) {
      full = ready;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onReady?.call();
      });
      return;
    }
    try {
      final provider = await next.lease.ready;
      _stopProgressDelay();
      if (mounted && identical(lease, next)) setState(() => full = provider);
    } catch (error) {
      _stopProgressDelay();
      if (mounted && identical(lease, next)) setState(() => failure = error);
    }
    if (mounted && identical(lease, next)) widget.onReady?.call();
  }

  void _startProgressDelay() {
    _progressTimer?.cancel();
    progressShown = false;
    _progressTimer = Timer(progressDelay, () {
      _progressTimer = null;
      if (mounted) setState(() => progressShown = true);
    });
  }

  void _stopProgressDelay() {
    _progressTimer?.cancel();
    _progressTimer = null;
    progressShown = false;
  }

  void retry() {
    lease?.release(discard: true);
    lease = null;
    transfer = null;
    setState(() => failure = null);
    settled = load();
    unawaited(settled);
  }

  @override
  void dispose() {
    _unwatchDecodedSize();
    _progressTimer?.cancel();
    lease?.release(discard: true);
    lease = null;
    super.dispose();
  }

  final surfaceKey = GlobalKey<ImageZoomSurfaceState>();

  Widget hero(Widget picture, ImageProvider? shuttle) => widget.heroTag == null
      ? picture
      : RaftMediaHero(
          tag: widget.heroTag!,
          image: shuttle,
          fit: BoxFit.contain,
          child: picture,
        );

  Size? get stageNatural {
    final decodedSize = decoded;
    if (decodedSize != null) return decodedSize;
    final declared = widget.imageSize;
    final thumb = placeholderSize;
    if (declared == null) return null;
    if (thumb == null) return declared;
    return _sameShape(declared, thumb) ? declared : null;
  }

  double get stageAspect {
    final thumb = placeholderSize;
    return thumb == null ? 4 / 3 : thumb.width / thumb.height;
  }

  static bool _sameShape(Size a, Size b) =>
      (a.width / a.height) / (b.width / b.height) - 1 < _shapeTolerance &&
      (b.width / b.height) / (a.width / a.height) - 1 < _shapeTolerance;

  static const _shapeTolerance = 0.04;

  Widget stage(BuildContext context, ImageProvider? thumbnail) {
    final original = full;
    final provider = original != null && _decodedWatch.settled
        ? original
        : (thumbnail ?? original);
    final natural = stageNatural;
    final aspect = stageAspect;
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = RaftLightboxStageInset.of(context);
        final fitted = fittedImageSize(
          constraints.biggest,
          natural,
          verticalInset: inset,
          fillAspect: aspect,
        );
        final picture = provider == null
            ? _addressPlaceholder(context)
            : hero(
                // ignore: raft_lints/avoid_raw_image_decode -- Lightbox stage images are leases decoded at screen size x zoom cap by the repository; the viewer keeps that bounded path.
                Image(
                  image: provider,
                  key: widget.imageKey,
                  fit: BoxFit.contain,
                  gaplessPlayback: true,
                  errorBuilder: !identical(provider, full)
                      ? null
                      : (context, _, _) => RaftLightboxFailure(
                          title: widget.title,
                          message: 'Failed to load image',
                        ),
                ),
                thumbnail ?? provider,
              );
        return Stack(
          fit: StackFit.expand,
          children: [
            ImageZoomSurface(
              key: surfaceKey,
              controller: widget.zoom,
              natural: natural,
              fillAspect: aspect,
              verticalInset: inset,
              onTapOutside: widget.closeOnTapOutside
                  ? () => unawaited(Navigator.maybePop(context))
                  : null,
              onTap: widget.onTap,
              onZoomGesture: widget.onZoomGesture,
              child: picture,
            ),
            if (full == null)
              Center(
                child: SizedBox(
                  width: fitted.width,
                  height: fitted.height,
                  child: _transferOverlay(context, thumbnail),
                ),
              ),
            if (full == null)
              Positioned.fill(
                child: IgnorePointer(
                  child: _withAddressPhase(
                    context,
                    () => _waitingForAddress
                        ? const RaftLightboxLoading()
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  bool get _waitingForAddress =>
      full == null &&
      !failed &&
      widget.placeholder == null &&
      (lease?.lease.waitingForAddress ?? false);

  Widget _withAddressPhase(BuildContext context, Widget Function() builder) {
    final progress = lease?.lease.progress;
    if (progress == null) {
      return builder();
    }
    return ValueListenableBuilder<AttachmentTransferProgress?>(
      valueListenable: progress,
      builder: (context, _, child) => builder(),
    );
  }

  Widget _addressPlaceholder(BuildContext context) => _withAddressPhase(
    context,
    () => _waitingForAddress
        ? const SizedBox.shrink()
        : const RaftTransferPlaceholder(onDark: true),
  );

  Widget _transferOverlay(BuildContext context, ImageProvider? thumbnail) =>
      _withAddressPhase(
        context,
        () => _waitingForAddress
            ? const SizedBox.shrink()
            : _transferOverlayBody(context, thumbnail),
      );

  Widget _transferOverlayBody(BuildContext context, ImageProvider? thumbnail) =>
      Stack(
        fit: StackFit.expand,
        children: [
          if (failed) ...[
            RaftImageTransferOverlay.failed(inset: 10, onRetry: retry),
            if (widget.acquire != null && _canRetry)
              Center(
                child: RaftTextButton(
                  key: const ValueKey('lightbox-retry'),
                  label: raftText(context, 'Retry'),
                  glyph: RaftGlyph.refreshCw,
                  onPressed: retry,
                ),
              ),
          ] else if (transfer != null && progressShown)
            RaftImageTransferOverlay(
              progress: transfer!,
              fallbackTotal: widget.transferTotalHint,
              labelPrefix: thumbnail == null
                  ? null
                  : raftText(context, 'Original image'),
              inset: 10,
            ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final thumbnail = widget.placeholder;
    if (full == null && failed && (thumbnail == null || !_downloadFailed)) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RaftLightboxFailure(title: widget.title, message: _failureMessage),
            if (widget.acquire != null && _canRetry)
              RaftTextButton(
                key: const ValueKey('lightbox-retry'),
                label: raftText(context, 'Retry'),
                glyph: RaftGlyph.refreshCw,
                onPressed: retry,
              ),
          ],
        ),
      );
    }
    _watchDecodedSize();
    return stage(context, thumbnail);
  }

  final _decodedWatch = _BitmapSizeWatch();
  final _placeholderWatch = _BitmapSizeWatch();

  Size? get decoded => _decodedWatch.size;

  Size? get placeholderSize => _placeholderWatch.size;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _watchPlaceholderSize();
    _watchDecodedSize();
  }

  @override
  void didUpdateWidget(AttachmentLightboxImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchPlaceholderSize();
    _watchDecodedSize();
  }

  void _resized() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    } else {
      setState(() {});
    }
  }

  void _watchDecodedSize() => _decodedWatch.watch(
    full,
    createLocalImageConfiguration(context),
    _resized,
  );

  void _watchPlaceholderSize() => _placeholderWatch.watch(
    widget.placeholder,
    createLocalImageConfiguration(context),
    _resized,
  );

  void _unwatchDecodedSize() {
    _decodedWatch.dispose();
    _placeholderWatch.dispose();
  }
}

class _BitmapSizeWatch {
  ImageStream? _stream;
  ImageStreamListener? _listener;
  Size? size;

  bool get settled => size != null || failed;
  bool failed = false;

  void watch(
    ImageProvider? provider,
    ImageConfiguration configuration,
    VoidCallback changed,
  ) {
    if (provider == null) {
      dispose();
      size = null;
      failed = false;
      return;
    }
    final stream = provider.resolve(configuration);
    if (_stream?.key == stream.key) return;
    dispose();
    failed = false;
    size = null;
    final listener = ImageStreamListener(
      (info, synchronous) {
        final image = info.image;
        final next = Size(image.width.toDouble(), image.height.toDouble());
        info.dispose();
        if (size == next) return;
        size = next;
        if (!synchronous) changed();
      },
      onError: (Object _, StackTrace? _) {
        failed = true;
        changed();
      },
    );
    stream.addListener(listener);
    _stream = stream;
    _listener = listener;
  }

  void dispose() {
    final listener = _listener;
    if (listener != null) _stream?.removeListener(listener);
    _stream = null;
    _listener = null;
  }
}
