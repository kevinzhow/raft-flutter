import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'layout_hold.dart';

import 'package:raft_ui/raft_ui.dart';

import '../data/raft_location.dart';
import '../data/workspace_controller.dart';
import '../data/attachment_image_repository.dart';
import '../platform/attachment_files.dart';
import '../platform/native_sharing.dart';
import '../platform/video_frame_probe.dart';
import 'artifacts/artifact_attachment_slot.dart';
import 'attachment_card_summary.dart';
import 'attachment_comment_ref.dart' show AttachmentPendingOpen;
import 'attachment_preview_dialog.dart';
import 'attachment_html_preview.dart';
import 'attachment_image_loader.dart';
import 'attachment_transfers.dart';
import 'attachment_preview_gate.dart';
import 'attachment_shape.dart';
import 'inline_attachment_media.dart';
import 'media_browser.dart';
import 'media_items.dart';

bool _isSvgMime(String mime) =>
    mime.toLowerCase().split(';').first.trim() == 'image/svg+xml';

bool attachmentIsInlineImage(Map<String, dynamic> metadata) {
  final mime = '${metadata['mimeType'] ?? 'application/octet-stream'}';
  final type = mime.toLowerCase().split(';').first.trim();
  if (!type.startsWith('image/')) return false;
  bool url(String key) {
    final value = metadata[key];
    return value is String &&
        (value.startsWith('https://') || value.startsWith('http://'));
  }

  if (_isSvgMime(type)) return url('thumbnailUrl') || url('rasterPreviewUrl');
  if (_heicMimes.contains(type)) {
    return url('thumbnailUrl') || url('rasterPreviewUrl');
  }
  return true;
}

const _heicMimes = {
  'image/heic',
  'image/heif',
  'image/heic-sequence',
  'image/heif-sequence',
};

DialogRoute<void> attachmentDownloadProgressRoute({
  required BuildContext context,
  required String name,
  required ValueListenable<double?> progress,
  required VoidCallback onCancel,
}) => DialogRoute<void>(
  context: context,
  barrierDismissible: false,
  builder: (context) => RaftAlertDialog(
    title: Text('Downloading $name'),
    content: ValueListenableBuilder<double?>(
      valueListenable: progress,
      builder: (_, value, _) =>
          RaftProgressBar(value: value == null ? null : value * 100),
    ),
    actions: [
      RaftButton.text(onPressed: onCancel, child: const Text('Cancel')),
    ],
  ),
);

class AttachmentView extends StatefulWidget {
  const AttachmentView({
    super.key,
    required this.controller,
    required this.metadata,
    this.files,
    this.messageId,
    this.exportMode = false,
    this.onExportReady,
    this.imageExtent,
    this.imageFit = BoxFit.contain,
    this.galleryItems,
    this.sharing,
    this.mediaMessage,
    this.frameProbe,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> metadata;
  final AttachmentFiles? files;
  final String? messageId;
  final bool exportMode;
  final VoidCallback? onExportReady;
  final Size? imageExtent;
  final BoxFit imageFit;

  final List<Map<String, dynamic>>? galleryItems;

  final NativeSharing? sharing;

  final MediaMessageInfo Function()? mediaMessage;

  final VideoFrameProbe? frameProbe;
  @override
  State<AttachmentView> createState() => _AttachmentViewState();
}

class _AttachmentViewState extends State<AttachmentView> {
  late AttachmentFiles files;
  int bindingRevision = 0;
  late String metadataFingerprint;
  late final NativeSharing sharing = widget.sharing ?? NativeSharing();
  CancelToken imageCancel = CancelToken();
  late AttachmentTransfers transfers;

  AttachmentCardSummary? cardSummary;

  ImageProvider? imageProvider;
  final imagePresentation = ValueNotifier<int>(0);
  WorkspaceAttachmentImageLease? imageLease;

  // ignore: raft_lints/avoid_imperative_notice_state -- Image load error: cleared when an image load starts, on a ready image adoption and on rebind.
  String? error;
  bool loading = false, invalidated = false;
  bool get saving => transfers.saving;

  bool get downloadFailed => transfers.downloadFailed;

  bool fadeIn = false;
  bool begun = false;

  bool heroActive = false;

  final videoPoster = ValueNotifier<ImageProvider?>(null);
  double devicePixelRatio = 1;
  bool exportReadyReported = false, opening = false;
  ModalRoute<void>? previewRoute;
  late int generation;
  late String? principal, server, projectedServer, role;
  late String boundChannel;
  WorkspaceController get w => widget.controller;
  String get name => '${widget.metadata['filename'] ?? 'Attachment'}';
  String get mime =>
      '${widget.metadata['mimeType'] ?? 'application/octet-stream'}';
  bool get isImage => attachmentIsInlineImage(widget.metadata);
  bool get isSvg => _isSvgMime(mime);

  bool get authorized =>
      mounted &&
      !invalidated &&
      generation == w.client.generation &&
      principal == w.client.user?.id &&
      server == w.client.serverId &&
      projectedServer == w.server?.id &&
      role == w.server?.string('role') &&
      !w.sessionScope.revokedChannels.contains(boundChannel);

  @override
  void initState() {
    super.initState();
    files = widget.files ?? AttachmentFiles();
    metadataFingerprint = fingerprint();
    captureAuthority();
    transfers = newTransfers();
    startCardSummary();
    w.addListener(scopeChanged);
    AttachmentPendingOpen.instance.addListener(pendingOpen);
    WidgetsBinding.instance.addPostFrameCallback((_) => pendingOpen());
    if (isImage && attachmentDeclaredShape(widget.metadata) == null) {
      w.attachmentMedia.playerSessions.shapeChanges.addListener(shapeLearnt);
      unawaited(
        readStoredShape(
          w,
          widget.metadata,
          kind: 'image-shape',
          channelId: ownerChannel,
          authorized: () => authorized,
        ),
      );
    }
  }

  void pendingOpen() {
    final id = widget.metadata['id'];
    if (!mounted ||
        id is! String ||
        widget.exportMode ||
        widget.messageId == null ||
        attachmentPreviewKind(widget.metadata) != 'video' ||
        !authorized) {
      return;
    }
    if (AttachmentPendingOpen.instance.take(id)) unawaited(open());
  }

  void shapeLearnt() {
    if (mounted) setState(() {});
  }

  void learnImageShape(AttachmentImageLease lease) {
    if (attachmentDeclaredShape(widget.metadata) != null) return;
    final decoded = lease.decoded;
    if (decoded == null || decoded.width <= 0 || decoded.height <= 0) return;
    final shape = VideoShape(width: decoded.width, height: decoded.height);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      learnShape(
        w,
        widget.metadata,
        shape,
        kind: 'image-shape',
        channelId: ownerChannel,
      );
    });
  }

  AttachmentTransfers newTransfers() => AttachmentTransfers(
    controller: w,
    files: files,
    sharing: sharing,
    metadata: widget.metadata,
    ownerChannel: ownerChannel,
    isImage: isImage,
    progressRoute: attachmentDownloadProgressRoute,
    context: () => mounted ? context : null,
    scope: () {
      final revision = bindingRevision;
      return (
        alive: () => mounted && revision == bindingRevision,
        current: () => revision == bindingRevision && authorized,
      );
    },
    onChanged: () {
      if (mounted) setState(() {});
    },
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1;
    tickerEnabled = TickerMode.valuesOf(context).enabled;
    if (begun) {
      retentionChanged();
      return;
    }
    begun = true;
    beginImage();
  }

  static const hiddenImageDelay = Duration(seconds: 5);
  bool tickerEnabled = true;

  bool memoryReleased = false;
  Timer? hiddenTimer;

  void retentionChanged() {
    if (!mounted || widget.exportMode) return;
    if (tickerEnabled) {
      hiddenTimer?.cancel();
      hiddenTimer = null;
      if (memoryReleased) {
        memoryReleased = false;
        beginImage();
      }
      return;
    }
    if (memoryReleased || imageLease == null || imageProvider == null) return;
    hiddenTimer ??= Timer(hiddenImageDelay, () {
      hiddenTimer = null;
      if (!tickerEnabled) releaseImageForMemory();
    });
  }

  void releaseImageForMemory() {
    final lease = imageLease;
    if (!mounted ||
        lease == null ||
        imageProvider == null ||
        loading ||
        previewRoute != null) {
      return;
    }
    memoryReleased = true;
    imageLease = null;
    lease.release();
    setState(() => imageProvider = null);
  }

  String fingerprint({bool withMessage = true}) => jsonEncode([
    withMessage ? widget.messageId : null,
    widget.exportMode,
    for (final key in [
      'id',
      'channelId',
      'mimeType',
      'sizeBytes',
      'width',
      'height',
      'contentVersion',
      'contentHash',
      'updatedAt',
    ])
      widget.metadata[key],
  ]);

  void captureAuthority() {
    generation = w.client.generation;
    principal = w.client.user?.id;
    server = w.client.serverId;
    projectedServer = w.server?.id;
    role = w.server?.string('role');
    boundChannel = ownerChannel;
  }

  String? get thumbnailUrl {
    final value = widget.metadata['thumbnailUrl'];
    return value is String &&
            (value.startsWith('https://') || value.startsWith('http://'))
        ? value
        : null;
  }

  Size get previewBox {
    final extent = widget.imageExtent;
    if (extent != null && extent.width > 0 && extent.height > 0) return extent;
    final shape = attachmentShape(w, widget.metadata);
    final width = shape?.width.toDouble();
    final height = shape?.height.toDouble();
    const maxWidth = AttachmentPrimitive.singleImageMaxWidth,
        maxHeight = AttachmentPrimitive.singleImageMaxHeight;
    if (width == null ||
        height == null ||
        !(width > 0 && height > 0 && width.isFinite && height.isFinite)) {
      return const Size(maxWidth, maxHeight);
    }
    final scale = math.min(1.0, math.min(maxWidth / width, maxHeight / height));
    return Size(width * scale, height * scale);
  }

  String get ownerChannel =>
      '${widget.metadata['channelId'] ?? (w.messageDomain.presentsReply(widget.messageId) ? w.threadChannelId : w.channel?.id) ?? ''}';

  AttachmentImageKey keyFor({required bool preview}) {
    final box = previewBox;
    return AttachmentImageKey.fromMetadata(
      scope: w.attachmentImageScope,
      channelId: ownerChannel,
      metadata: widget.metadata,
      rendition: (preview || isSvg) && thumbnailUrl != null
          ? 'thumbnail'
          : 'original',
      target: preview
          ? AttachmentDecodeTarget.box(
              box.width,
              box.height,
              devicePixelRatio: devicePixelRatio,
              cover: widget.imageFit == BoxFit.cover,
            )
          : null,
    );
  }

  AttachmentImageKey get imageKey => keyFor(preview: true);
  AttachmentImageKey get fullImageKey => keyFor(preview: false);

  AttachmentImageLoader loaderFor(AttachmentImageKey key) =>
      attachmentImageLoader(
        controller: w,
        files: files,
        metadata: widget.metadata,
        key: key,
      );

  bool adoptReadyImage() {
    if (!authorized) return false;
    final WorkspaceAttachmentImageLease? lease;
    try {
      lease = w.attachmentMedia.peekImage(
        imageKey,
        authorized: () => authorized,
      );
    } catch (_) {
      return false;
    }
    final provider = lease?.lease.value;
    if (lease == null) return false;
    if (provider == null) {
      lease.release();
      return false;
    }
    imageLease?.release();
    imageLease = lease;
    imageProvider = provider;
    error = null;
    learnImageShape(lease.lease);
    return true;
  }

  void beginImage() {
    if (isImage &&
        (widget.metadata['sizeBytes'] as num? ?? 0) <= 50 * 1024 * 1024) {
      if (adoptReadyImage()) {
        imagePresentation.value++;
        exportReady();
        return;
      }
      loadImage();
    } else {
      exportReady();
    }
  }

  @override
  void didUpdateWidget(AttachmentView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextFingerprint = fingerprint();
    if (oldWidget.controller == w &&
        oldWidget.files == widget.files &&
        nextFingerprint == metadataFingerprint) {
      return;
    }
    if (oldWidget.controller == w &&
        oldWidget.files == widget.files &&
        oldWidget.messageId == null &&
        widget.messageId != null &&
        oldWidget.exportMode == widget.exportMode &&
        fingerprint(withMessage: false) == metadataFingerprint) {
      metadataFingerprint = nextFingerprint;
      return;
    }
    oldWidget.controller.removeListener(scopeChanged);
    ++bindingRevision;
    imageCancel.cancel();
    transfers.abort();
    imageLease?.release();
    imageLease = null;
    if (previewRoute?.isActive == true) {
      previewRoute!.navigator?.removeRoute(previewRoute!);
    }
    previewRoute = null;
    imageCancel = CancelToken();
    files = widget.files ?? files;
    metadataFingerprint = nextFingerprint;
    imageProvider = null;
    error = null;
    memoryReleased = false;
    hiddenTimer?.cancel();
    hiddenTimer = null;
    loading = opening = invalidated = exportReadyReported = false;
    fadeIn = false;
    captureAuthority();
    transfers = newTransfers();
    startCardSummary();
    w.addListener(scopeChanged);
    beginImage();
  }

  void startCardSummary() {
    cardSummary?.dispose();
    final kind = attachmentPreviewKind(widget.metadata);
    final lowerName = name.toLowerCase();
    final type = mime.toLowerCase().split(';').first.trim();
    final diff =
        lowerName.endsWith('.diff') ||
        lowerName.endsWith('.patch') ||
        const [
          'text/x-diff',
          'text/x-patch',
          'application/x-patch',
        ].contains(type);
    cardSummary = diff || kind == 'document' || kind == 'pdf'
        ? AttachmentCardSummary.start(
            w,
            widget.metadata['id'] as String?,
            fetch: widget.messageId != null && !widget.exportMode,
          )
        : null;
  }

  void exportReady() {
    if (!widget.exportMode || exportReadyReported) return;
    final revision = bindingRevision;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (revision != bindingRevision || !authorized || exportReadyReported) {
        return;
      }
      exportReadyReported = true;
      widget.onExportReady?.call();
    });
  }

  void scopeChanged() {
    if (!authorized) {
      invalidated = true;
      imageCancel.cancel();
      transfers.abort();
      if (previewRoute?.isActive == true) {
        previewRoute!.navigator?.removeRoute(previewRoute!);
      }
      imageLease?.release();
      imageLease = null;
      if (imageProvider != null && mounted) {
        setState(() => imageProvider = null);
      }
    }
  }

  @override
  void dispose() {
    ++bindingRevision;
    cardSummary?.dispose();
    AttachmentPendingOpen.instance.removeListener(pendingOpen);
    hiddenTimer?.cancel();
    hiddenTimer = null;
    w.removeListener(scopeChanged);
    w.attachmentMedia.playerSessions.shapeChanges.removeListener(shapeLearnt);
    imageCancel.cancel();
    transfers.abort();
    imageLease?.release();
    imageLease = null;
    for (final route in [previewRoute]) {
      if (route?.isActive == true) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (route!.isActive) route.navigator?.removeRoute(route);
        });
      }
    }
    imageProvider = null;
    imagePresentation.dispose();
    videoPoster.dispose();
    super.dispose();
  }

  Future<void> loadImage() async {
    if (!authorized || loading) return;
    final revision = bindingRevision;
    bool current() => revision == bindingRevision && authorized;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      imageLease?.release();
      final key = imageKey;
      final lease = w.attachmentMedia.acquireImage(
        key,
        authorized: current,
        load: loaderFor(key),
        bestAvailable: true,
      );
      imageLease = lease;
      final provider = await lease.lease.ready;
      if (current() && identical(imageLease, lease)) {
        learnImageShape(lease.lease);
        setState(() {
          imageProvider = provider;
          fadeIn = !widget.exportMode && !lease.lease.fromStore;
        });
      }
    } catch (_) {
      if (current() && !imageCancel.isCancelled) {
        setState(() => error = 'The image could not be loaded.');
      }
    } finally {
      if (mounted && revision == bindingRevision) {
        setState(() => loading = false);
        imagePresentation.value++;
      }
      if (revision == bindingRevision &&
          (imageProvider != null || error != null)) {
        exportReady();
      }
      if (mounted && revision == bindingRevision) retentionChanged();
    }
  }

  Future<void> shareAttachment() => transfers.share();

  Future<void> download() => transfers.download();

  Future<void> open() async {
    if (!authorized || opening || previewRoute?.isActive == true) return;
    final revision = bindingRevision;
    opening = true;
    try {
      await openCurrent();
    } finally {
      if (revision == bindingRevision) opening = false;
    }
  }

  ModalRoute<void> createPreviewRoute(bool page, WidgetBuilder builder) =>
      _heldRoute(_previewRoute(page, builder));

  ModalRoute<void> createMediaRoute(
    WidgetBuilder builder, {
    bool staged = false,
  }) => _heldRoute(
    RaftMediaBrowserRoute<void>(
      settings: const RouteSettings(name: '/attachment-preview'),
      reducedMotion: MediaQuery.disableAnimationsOf(context),
      staged: staged,
      builder: builder,
    ),
  );

  ModalRoute<void> _heldRoute(ModalRoute<void> route) {
    LayoutHold.hold(route);
    return route;
  }

  ModalRoute<void> _previewRoute(bool page, WidgetBuilder builder) =>
      attachmentPreviewRoute(context, page, builder);

  Future<void> openCurrent() async {
    final revision = bindingRevision;
    bool current() => revision == bindingRevision && authorized;
    final page = RaftAdaptiveWorkspace.compactOf(context);
    final html =
        '${widget.metadata['mimeType'] ?? ''}'
                .toLowerCase()
                .split(';')
                .first
                .trim() ==
            'text/html' ||
        RegExp(r'\.html?$', caseSensitive: false).hasMatch(name);
    if (!isImage && (attachmentPreviewKind(widget.metadata) != null || html)) {
      final known = knownAttachmentPreviewGate(w);
      final gate = readAttachmentPreviewGate(w);
      if (known == false) {
        final decided = await gate;
        if (!current() || decided == AttachmentPreviewGate.unauthorized) {
          return;
        }
        if (decided == AttachmentPreviewGate.disabled) {
          await download();
          return;
        }
      }
      if (!mounted || !current()) return;
      if (attachmentPreviewKind(widget.metadata) == 'video') {
        await openBrowser(page: page, current: current);
        return;
      }
      late final ModalRoute<void> operationRoute;
      operationRoute = createPreviewRoute(page, (dialogContext) {
        void close() {
          if (dialogContext.mounted &&
              identical(previewRoute, operationRoute) &&
              operationRoute.isCurrent) {
            operationRoute.navigator?.pop();
          }
        }

        return html
            ? HtmlAttachmentPreviewDialog(
                page: page,
                controller: w,
                metadata: widget.metadata,
                hostMessageId: widget.messageId,
                authorized: current,
                onClose: close,
                onDownload: download,
                onShare: sharing.supported ? shareAttachment : null,
              )
            : AttachmentPreviewDialog(
                page: page,
                controller: w,
                metadata: widget.metadata,
                hostMessageId: widget.messageId,
                channelId: ownerChannel,
                authorized: current,
                onClose: close,
                onDownload: download,
                onShare: sharing.supported ? shareAttachment : null,
                onNetworkSettings: kIsWeb
                    ? null
                    : () {
                        close();
                        openNetworkSettings();
                      },
              );
      });
      previewRoute = operationRoute;
      if (known == null) {
        unawaited(
          gate.then((decided) {
            if (decided == AttachmentPreviewGate.enabled ||
                !identical(previewRoute, operationRoute) ||
                !operationRoute.isActive) {
              return;
            }
            operationRoute.navigator?.removeRoute(operationRoute);
            if (decided == AttachmentPreviewGate.disabled && current()) {
              unawaited(download());
            }
          }),
        );
      }
      await Navigator.of(context, rootNavigator: true).push(operationRoute);
      if (identical(previewRoute, operationRoute)) previewRoute = null;
      return;
    }
    if (!isImage) {
      await download();
      return;
    }
    if (!mounted || !current()) return;
    await openBrowser(page: page, current: current);
  }

  Future<void> openBrowser({
    required bool page,
    required bool Function() current,
  }) async {
    if (isImage && imageProvider == null && !loading) unawaited(loadImage());
    final siblings =
        widget.messageId != null && (widget.galleryItems?.length ?? 0) > 1
        ? widget.galleryItems!
        : [widget.metadata];
    final start = siblings.indexWhere((m) => m['id'] == widget.metadata['id']);
    final info = widget.mediaMessage?.call();
    final messageId = widget.messageId;
    final channelId = ownerChannel;
    final phone = RaftInteraction.of(context).touch;
    final hero = !MediaQuery.disableAnimationsOf(context);
    final opener = imageProvider ?? videoPoster.value;
    if (hero && opener != null) setState(() => heroActive = true);
    final autoplay =
        start >= 0 &&
        siblings[start]['id'] == widget.metadata['id'] &&
        attachmentPreviewKind(widget.metadata) == 'video' &&
        !isImage;
    late final ModalRoute<void> operationRoute;
    void close() {
      if (identical(previewRoute, operationRoute) && operationRoute.isCurrent) {
        operationRoute.navigator?.pop();
      }
    }

    operationRoute = createMediaRoute(
      staged: phone,
      (dialogContext) => ValueListenableBuilder<int>(
        valueListenable: imagePresentation,
        builder: (_, _, _) {
          if (!current()) return const SizedBox.shrink();
          return MediaBrowser(
            controller: w,
            files: files,
            sharing: sharing,
            items: [
              for (final m in siblings)
                attachmentIsInlineImage(m)
                    ? MediaItem.image(m)
                    : MediaItem.video(m),
            ],
            initialIndex: start < 0 ? 0 : start,
            messageId: messageId,
            message: info,
            authorized: current,
            page: phone,
            openerPlaceholder: opener,
            openerPreviewFailed: error != null,
            autoplay: autoplay,
            progressRoute: attachmentDownloadProgressRoute,
            onNetworkSettings: kIsWeb
                ? null
                : () {
                    close();
                    openNetworkSettings();
                  },
            onShowInMessage: messageId == null
                ? null
                : () {
                    close();
                    unawaited(w.jumpToMessage(channelId, messageId));
                  },
            onClose: close,
          );
        },
      ),
    );
    previewRoute = operationRoute;
    await Navigator.of(context, rootNavigator: true).push(operationRoute);
    await operationRoute.completed;
    if (mounted && heroActive) setState(() => heroActive = false);
    if (identical(previewRoute, operationRoute)) previewRoute = null;
    retentionChanged();
  }

  Size? get imageSize {
    final width = (widget.metadata['width'] as num?)?.toDouble();
    final height = (widget.metadata['height'] as num?)?.toDouble();
    return width != null &&
            height != null &&
            width > 0 &&
            height > 0 &&
            width.isFinite &&
            height.isFinite
        ? Size(width, height)
        : null;
  }

  ({String? summary, String meta, bool preview, AttachmentCardText? text})
  get webChip {
    final kind = attachmentPreviewKind(widget.metadata);
    final type = mime.toLowerCase().split(';').first.trim();
    final html =
        type == 'text/html' ||
        RegExp(r'\.html?$', caseSensitive: false).hasMatch(name);
    final rawMime = widget.metadata['mimeType'] as String?;
    final mimeLabel = rawMime == null || rawMime.isEmpty ? null : rawMime;
    if (kind == 'video') {
      return (
        summary: null,
        meta: raftText(context, 'Video preview'),
        preview: true,
        text: null,
      );
    }
    if (kind == 'audio') {
      return (
        summary: null,
        meta: raftText(context, 'Audio preview'),
        preview: true,
        text: null,
      );
    }
    final lowerName = name.toLowerCase();
    if (lowerName.endsWith('.diff') ||
        lowerName.endsWith('.patch') ||
        const [
          'text/x-diff',
          'text/x-patch',
          'application/x-patch',
        ].contains(type)) {
      final text = AttachmentCardText.diff(context, cardSummary?.value);
      return (
        summary: text.summary,
        meta: mimeLabel ?? raftText(context, 'patch'),
        preview: false,
        text: text,
      );
    }
    if (kind != null) {
      final text = AttachmentCardText.document(context, cardSummary?.value);
      return (
        summary: text.summary,
        meta: text.meta ?? mimeLabel ?? raftText(context, 'document'),
        preview: true,
        text: text,
      );
    }
    if (html) {
      return (
        summary: null,
        meta: raftText(context, 'HTML preview'),
        preview: true,
        text: null,
      );
    }
    return (
      summary: null,
      meta: mimeLabel ?? raftText(context, 'file'),
      preview: false,
      text: null,
    );
  }

  bool get isHtml =>
      '${widget.metadata['mimeType'] ?? ''}'
              .toLowerCase()
              .split(';')
              .first
              .trim() ==
          'text/html' ||
      RegExp(r'\.html?$', caseSensitive: false).hasMatch(name);

  void openNetworkSettings() {
    if (!authorized) return;
    w.closeThread(navigate: false);
    w.navigation.navigate(
      RaftLocation.at(
        serverSlug: w.location.serverSlug,
        route: RaftRoute.settings,
        settingsPath: const ['network'],
      ),
    );
    w.notifyListeners();
  }

  @override
  Widget build(BuildContext context) {
    return buildAttachment(context);
  }

  Widget buildAttachment(BuildContext context) {
    final kind = attachmentPreviewKind(widget.metadata);
    if (!widget.exportMode && !isImage && kind == 'video') {
      return InlineVideoAttachment(
        key: ValueKey('inline-video-${widget.metadata['id']}'),
        controller: w,
        files: files,
        metadata: widget.metadata,
        channelId: ownerChannel,
        authorized: () => authorized,
        pending: widget.messageId == null,
        onOpenPreview: open,
        onDownload: download,
        frameProbe: widget.frameProbe,
        heroActive: heroActive,
        posterListenable: videoPoster,
      );
    }
    if (!widget.exportMode && !isImage && kind == 'audio') {
      return InlineAudioAttachment(
        key: ValueKey('inline-audio-${widget.metadata['id']}'),
        controller: w,
        metadata: widget.metadata,
        channelId: ownerChannel,
        authorized: () => authorized,
        pending: widget.messageId == null,
        onDownload: download,
        onNetworkSettings: kIsWeb ? null : openNetworkSettings,
      );
    }
    return card(context);
  }

  Widget card(BuildContext context) {
    final summary = cardSummary;
    final card = summary == null
        ? rawCard(context)
        : ListenableBuilder(
            listenable: summary,
            builder: (context, _) => rawCard(context),
          );
    if (widget.exportMode || isImage || widget.messageId == null) return card;
    return ArtifactAttachmentSlot(
      controller: w,
      attachmentId: '${widget.metadata['id']}',
      filename: name,
      sizeBytes: (widget.metadata['sizeBytes'] as num?)?.toInt() ?? 0,
      onDownload: download,
      child: card,
    );
  }

  Widget rawCard(BuildContext context) {
    final chip = webChip;
    return RaftAttachmentCard(
      summary: chip.summary,
      commentCount: (widget.metadata['commentCount'] as num?)?.toInt() ?? 0,
      summaryAdditions: chip.text?.additions,
      summaryDeletions: chip.text?.deletions,
      metaLabel: chip.meta,
      previewAffordance: chip.preview,
      exportMode: widget.exportMode,
      filename: name,
      mimeType: mime,
      imageExtent: widget.imageExtent,
      imageWidth: (widget.metadata['width'] as num?)?.toDouble(),
      imageHeight: (widget.metadata['height'] as num?)?.toDouble(),
      sizeBytes: (widget.metadata['sizeBytes'] as num?)?.toInt(),
      busy: saving,
      previewPending: loading,
      error: error,
      onRetry: loadImage,
      downloadFailed: downloadFailed,
      onOpen: open,
      onCancel: saving ? transfers.cancel.cancel : null,
      preview: imageProvider == null ? null : previewImage(imageProvider!),
    );
  }

  Widget previewImage(ImageProvider provider) {
    // ignore: raft_lints/avoid_raw_image_decode -- The provider comes from an AttachmentImageRepository lease: already decoded at the target size and shared with the message bubble.
    Widget image({Animation<double>? opacity}) => Image(
      image: provider,
      opacity: opacity,
      fit: widget.imageFit,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => const RaftLoadError(
        'Preview unavailable. Download the original file.',
        expand: false,
      ),
    );
    return RaftMediaHero(
      tag: MediaBrowser.heroTagFor('${widget.metadata['id']}'),
      image: provider,
      radius: RaftShapes.attachment(RaftTokens.of(context)),
      fit: widget.imageFit,
      enabled: heroActive,
      child: fadeIn
          ? TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: AttachmentPrimitive.previewFade,
              builder: (_, opacity, _) =>
                  image(opacity: AlwaysStoppedAnimation(opacity)),
            )
          : image(),
    );
  }
}
