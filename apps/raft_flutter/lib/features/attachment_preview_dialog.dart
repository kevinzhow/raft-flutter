import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:raft_client/raft_client.dart' show RaftApiException;
import 'package:raft_ui/raft_ui.dart';

import '../data/attachment_image_store.dart';
import '../data/user_error.dart';
import '../data/workspace_controller.dart';
import '../platform/media_failure.dart';
import '../platform/linux_dependencies.dart';
import 'linux_dependency_notice.dart';
import 'media_failure_text.dart';
import '../platform/attachment_files.dart';
import '../platform/local_document.dart';
import '../platform/attachment_http.dart';
import '../platform/attachment_player.dart';
import '../platform/attachment_player_factory.dart';
import '../platform/attachment_player_sessions.dart';
import '../platform/attachment_preview_files.dart';
import '../platform/attachment_stream.dart';
import '../platform/mp4_hdr_probe.dart';
import '../platform/native_sharing.dart';
import '../platform/system_bars.dart';
import '../data/attachment_transfer.dart';
import 'attachment_comments_view.dart';
import 'attachment_video_comments.dart';
import 'attachment_transfer_view.dart';

const _videoExts = ['.mp4', '.webm', '.mov'];
const _videoMimes = {'video/mp4', 'video/webm', 'video/quicktime'};
const _audioExts = [
  '.mp3',
  '.wav',
  '.m4a',
  '.aac',
  '.ogg',
  '.oga',
  '.opus',
  '.weba',
  '.flac',
];
const _audioMimes = {
  'audio/mpeg',
  'audio/mp3',
  'audio/wav',
  'audio/x-wav',
  'audio/wave',
  'audio/aac',
  'audio/mp4',
  'audio/x-m4a',
  'audio/ogg',
  'audio/opus',
  'audio/webm',
  'audio/flac',
  'audio/x-flac',
};
const _diffExts = ['.diff', '.patch'];
const _diffMimes = {'text/x-diff', 'text/x-patch', 'application/x-patch'};
const _legacyExcelExts = ['.xls', '.xlt', '.xla', '.xlm', '.xlc', '.xlw'];
const _csvMimes = {'text/csv', 'application/csv', 'application/vnd.ms-excel'};
const _xlsxMime =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const _markdownMimes = {'text/markdown', 'text/x-markdown'};
const _textDocumentMimes = {
  'application/json',
  'application/xml',
  'application/yaml',
  'application/x-yaml',
  'application/toml',
  'application/x-sh',
};
const _textDocumentExts = [
  '.txt',
  '.text',
  '.log',
  '.ini',
  '.conf',
  '.cfg',
  '.properties',
  '.toml',
  '.yaml',
  '.yml',
  '.json',
  '.xml',
  '.sql',
  '.gradle',
  '.sh',
  '.bash',
  '.zsh',
  '.kt',
  '.kts',
  '.java',
  '.swift',
  '.ets',
  '.ts',
  '.tsx',
  '.js',
  '.jsx',
  '.mjs',
  '.py',
  '.rb',
  '.go',
  '.rs',
  '.c',
  '.h',
  '.cpp',
  '.hpp',
];
const _documentDataKinds = {'text', 'markdown', 'csv', 'xlsx'};
const _previewUnavailableError =
    'Preview unavailable. Download the original file.';
const _mediaPlayError =
    'The media could not be played. Download the original file.';

String? attachmentPreviewKind(Map<String, dynamic> metadata) {
  final name = '${metadata['filename'] ?? ''}'.toLowerCase();
  final mime = '${metadata['mimeType'] ?? ''}'
      .toLowerCase()
      .split(';')
      .first
      .trim();
  bool ext(List<String> values) => values.any(name.endsWith);
  if (name.endsWith('.pdf') || mime == 'application/pdf') return 'pdf';
  if (ext(_videoExts) || _videoMimes.contains(mime)) return 'video';
  if (ext(_audioExts) || _audioMimes.contains(mime)) return 'audio';
  if (ext(_diffExts) || _diffMimes.contains(mime)) return null;
  if (ext(const ['.html', '.htm']) || mime == 'text/html') return null;
  if (!ext(_legacyExcelExts) &&
      (name.endsWith('.csv') || _csvMimes.contains(mime))) {
    return 'document';
  }
  if (name.endsWith('.xlsx') || mime == _xlsxMime) return 'document';
  if (ext(const ['.md', '.markdown']) || _markdownMimes.contains(mime)) {
    return 'document';
  }
  if ((mime.startsWith('text/') && mime != 'text/csv' && mime != 'text/html') ||
      _textDocumentMimes.contains(mime) ||
      ext(_textDocumentExts)) {
    return 'document';
  }
  return null;
}

typedef HdrDetector = Future<bool> Function(Uri url);

class HdrHandoff {
  const HdrHandoff(this.milliseconds, this.start);
  final int milliseconds;
  final Duration start;
}

@visibleForTesting
HdrHandoff? debugLastHdrHandoff;

ModalRoute<void> attachmentPreviewRoute(
  BuildContext context,
  bool page,
  WidgetBuilder builder,
) => page
    ? RaftPreviewPageRoute<void>(
        settings: const RouteSettings(name: '/attachment-preview'),
        builder: (context) {
          final surface = RaftTokens.of(context).panel;
          // ds-allow: Native route owns keyboard insets and system bars; raft_ui owns preview content.
          return Scaffold(
            backgroundColor: surface,
            body: RaftSystemBarSurface(
              statusBarFallback: surface,
              child: builder(context),
            ),
          );
        },
      )
    : RaftFullBleedDialogRoute<void>(context: context, builder: builder);

class AttachmentPreviewDialog extends StatefulWidget {
  const AttachmentPreviewDialog({
    super.key,
    required this.controller,
    required this.metadata,
    this.channelId,
    this.hostMessageId,
    required this.authorized,
    required this.onClose,
    required this.onDownload,
    this.onShare,
    this.onNetworkSettings,
    this.files,
    this.pdf,
    this.playerFactory,
    this.hdrDetector,
    this.opener,
    this.page = false,
  });
  final WorkspaceController controller;
  final Map<String, dynamic> metadata;
  final String? channelId;
  final String? hostMessageId;
  final bool Function() authorized;
  final VoidCallback onClose;
  final Future<void> Function() onDownload;

  final Future<void> Function()? onShare;

  final VoidCallback? onNetworkSettings;
  final AttachmentPreviewFiles? files;
  final NativePdfRenderer? pdf;
  final AttachmentPlayer Function()? playerFactory;

  final HdrDetector? hdrDetector;

  final Future<void> Function(String path, String mimeType)? opener;
  final bool page;
  @override
  State<AttachmentPreviewDialog> createState() =>
      _AttachmentPreviewDialogState();
}

class _AttachmentPreviewDialogState extends State<AttachmentPreviewDialog>
    with WidgetsBindingObserver {
  final cancel = CancelToken();
  SharedFileLease? lease;
  LinuxDependencyMissing? dependency;

  PlayerHold? hold, hdrHold;

  AttachmentPlayer? ownPlayer;
  AttachmentPlayer? player;
  StreamSubscription<AttachmentPlayback>? playbackEvents;
  AttachmentPlayback playback = const AttachmentPlayback();
  Map<String, dynamic>? document;
  Uint8List? pageBytes;
  int page = 0, pageCount = 0, request = 0;
  bool loading = true, truncated = false, invalidated = false;

  bool localFetch = false, opening = false;
  LocalDocument? local;
  String? unavailable;
  VoidCallback? unavailableRetry;
  String? localReason;

  bool fetchFailed = false;
  // ignore: raft_lints/avoid_imperative_notice_state -- Preview failure panel: reset by retry() and rebinding; terminal for playback/PDF errors (the panel replaces the player) and dies with the dialog or authority loss.
  String? error;

  MediaFailure? mediaFailure;

  final transfer = AttachmentTransfer();
  late final transferView = AttachmentTransferView(transfer);
  Future<void>? cleanup;

  final commentSession = RaftAttachmentCommentState();
  VideoCommentAnchors? videoComments;
  String get kind => attachmentPreviewKind(widget.metadata) ?? 'unsupported';
  String get _filename => '${widget.metadata['filename'] ?? ''}';
  String get _attachmentId => '${widget.metadata['id']}';
  String? get _ownerChannelId =>
      widget.channelId ?? widget.metadata['channelId'] as String?;
  int? get _sizeBytes => (widget.metadata['sizeBytes'] as num?)?.toInt();
  bool get current =>
      mounted && !invalidated && !cancel.isCancelled && widget.authorized();

  void _evictPageBytes() {
    if (pageBytes != null) unawaited(raftEvictMemoryImage(pageBytes!));
  }

  void _detachRoute(ModalRoute<dynamic>? r) {
    r?.animation?.removeListener(routeMoved);
    r?.navigator?.userGestureInProgressNotifier.removeListener(routeMoved);
  }

  Future<void> _openAudioPlayer(File file) async {
    final own =
        (widget.playerFactory ?? () => createAttachmentPlayer(video: false))();
    ownPlayer = own;
    bindPlayer(own);
    await own.open(AttachmentSource.file(file));
  }

  PlayerHold _acquireVideoSession({
    bool hdr = false,
    Duration start = Duration.zero,
  }) {
    final owner = _ownerChannelId;
    final key = attachmentMediaKey(widget.metadata);
    return widget.controller.attachmentMedia.playerSessions.acquire(
      hdr ? '$key|hdr' : key,
      scope: widget.controller.attachmentImageScope,
      channelId: owner,
      viewer: true,
      create:
          widget.playerFactory ??
          () => createAttachmentPlayer(video: true, hdr: hdr),
      source: () => attachmentStreamSource(
        widget.controller,
        _attachmentId,
        channelId: owner,
        start: start,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.controller.addListener(scopeChanged);
    if (kind == 'video') {
      videoComments = VideoCommentAnchors(
        session: commentSession,
        attachmentId: widget.metadata['id'] as String?,
        player: () => player,
      );
    }
    load();
  }

  void scopeChanged() {
    if (!widget.authorized()) {
      invalidated = true;
      _evictPageBytes();
      setState(() {
        document = null;
        pageBytes = null;
      });
      cancel.cancel();
      if (player != null) unawaited(player!.pause().catchError((_) {}));
      unawaited(releaseInputs());
      widget.onClose();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && player != null) {
      unawaited(action((p) => p.pause()));
    }
  }

  void retry() {
    if (!current) return;
    transfer.value = null;
    setState(() {
      loading = true;
      error = null;
      mediaFailure = null;
      dependency = null;
      fetchFailed = false;
      unavailable = null;
      unavailableRetry = null;
    });
    load(localAgain: localReason);
  }

  Future<void> retryPlayback() async {
    if (!current) return;
    if (kind == 'audio' && lease != null) {
      setState(() {
        error = null;
        mediaFailure = null;
      });
      final old = ownPlayer;
      ownPlayer = null;
      unawaited(old?.dispose());
      try {
        await _openAudioPlayer(lease!.file);
      } catch (caught) {
        if (current) {
          setState(() {
            error = _previewUnavailableError;
            mediaFailure = failureOfError(caught);
          });
        }
      }
      return;
    }
    if (kind == 'video') {
      await endHdr(rebind: false);
      final held = hold;
      hold = null;
      player = null;
      held?.session.failed = true;
      held?.release();
    }
    retry();
  }

  Future<void> load({String? localAgain}) async {
    final ticket = ++request;
    try {
      if (!current) return;
      if (LinuxDependencies.instance.supported &&
          (kind == 'audio' || kind == 'video' || kind == 'pdf')) {
        await LinuxDependencies.instance.ensure(
          kind == 'pdf' ? LinuxDependency.poppler : LinuxDependency.mpv,
        );
        if (!current || ticket != request) return;
      }
      if (kind == 'document' && localAgain != null) {
        await showLocally(ticket, localAgain);
      } else if (kind == 'document') {
        final stored = await readStoredDocument();
        if (!current || ticket != request) return;
        if (stored != null) {
          setState(() {
            document = stored.$1;
            truncated = stored.$2;
          });
          return;
        }
        final value = await widget.controller.query(
          '/attachments/${widget.metadata['id']}/preview',
        );
        if (!current || ticket != request) return;
        if (value is Map && value['status'] == 'unsupported') {
          final reason = value['reason'];
          final code =
              reason is String && RegExp(r'^[a-z_]{1,64}$').hasMatch(reason)
              ? reason
              : 'unknown';
          logUserError(
            FormatException('Preview status=unsupported reason=$code'),
            where: 'attachment preview ${widget.metadata['id']}',
          );
          await showLocally(ticket, code);
          return;
        }
        if (value is! Map ||
            value['status'] != 'ok' ||
            value['data'] is! Map ||
            !_documentDataKinds.contains(value['data']['kind'])) {
          throw const FormatException('The file cannot be previewed.');
        }
        setState(() {
          document = Map<String, dynamic>.from(value['data']);
          truncated = value['truncated'] == true;
        });
        unawaited(storeDocument(document!, truncated));
      } else if (kind == 'video') {
        final acquired = _acquireVideoSession();
        hold = acquired;
        bindPlayer(acquired.player);
        await acquired.ready;
        if (!current || ticket != request) return;
        unawaited(considerHdr(acquired));
      } else if (kind == 'pdf' || kind == 'audio') {
        final prepared = await fetchOriginal();
        if (!current || ticket != request || prepared == null) {
          await prepared?.dispose();
          return;
        }
        lease = prepared;
        if (kind == 'pdf') {
          await loadPage(0);
        } else {
          await _openAudioPlayer(prepared.file);
        }
      } else {
        throw const FormatException('The file cannot be previewed.');
      }
    } catch (failure) {
      if (failure is LinuxDependencyMissing) {
        if (current && ticket == request) {
          setState(() {
            dependency = failure;
            fetchFailed = false;
          });
        }
        return;
      }
      if (current && ticket == request && localFetch && lease == null) {
        logUserError(failure, where: 'attachment preview $_attachmentId');
        setState(() {
          unavailable = fetchFailureText(failure);
          unavailableRetry = retry;
        });
      } else if (current && ticket == request) {
        setState(() {
          error = userErrorText(
            failure,
            fallback: _previewUnavailableError,
            where: 'attachment preview $_attachmentId',
          );
          if (kind == 'video' || (kind == 'audio' && lease != null)) {
            mediaFailure = failureOfError(failure);
          }
          fetchFailed =
              (kind == 'pdf' || kind == 'audio') &&
              lease == null &&
              document == null;
        });
      }
    } finally {
      if (current && ticket == request) {
        setState(() {
          loading = false;
          localFetch = false;
        });
      }
    }
  }

  Future<SharedFileLease?> fetchOriginal() async {
    final owner = _ownerChannelId;
    final media = widget.controller.attachmentMedia;
    final files = widget.files ?? AttachmentPreviewFiles();
    return files.loadCached(
      cache: media.diskCache,
      key: media.cacheKey(widget.metadata, 'file', channelId: owner ?? ''),
      resolveUrl: () => media.url(_attachmentId, channelId: owner),
      refreshUrl: () {
        media.invalidateUrl(_attachmentId);
        return media.url(_attachmentId, channelId: owner, refresh: true);
      },
      filename: '${widget.metadata['filename'] ?? 'attachment'}',
      expectedBytes: _sizeBytes,
      cancel: cancel,
      authorized: () => current,
      onProgress: transfer.report,
    );
  }

  static String refusalMessage(Object? reason) => switch (reason) {
    'too_large' => 'This file exceeds the server preview size limit. Download the original file to view it.',
    'unreadable' => 'The file could not be read and may be damaged. Download the original file to view it.',
    'unsupported' => 'This file format is not supported for preview. Download the original file to view it.',
    _ => _previewUnavailableError,
  };

  static String fetchFailureText(Object error) {
    int? status;
    var offline = false;
    if (error is DioException) {
      status = error.response?.statusCode;
      offline = status == null && error.type != DioExceptionType.cancel;
    } else if (error is RaftApiException) {
      status = error.status;
    } else if (error is SocketException || error is TimeoutException) {
      offline = true;
    }
    if (status == 404) return 'This file is no longer available.';
    if (status == 401 || status == 403 || status == 410) {
      return 'This link has expired or access was denied. Try again.';
    }
    if (offline) {
      return 'Cannot reach the server. Check your connection and try again.';
    }
    return 'The file could not be downloaded. Try again.';
  }

  bool get canOpenWithSystem =>
      (widget.opener != null ||
          Platform.isLinux ||
          Platform.isMacOS ||
          Platform.isWindows) &&
      !tooLargeToFetch;

  bool get tooLargeToFetch {
    final size = _sizeBytes;
    return size != null && size > AttachmentPreviewFiles.maxBytes;
  }

  Future<void> showLocally(int ticket, String reason) async {
    localReason = reason;
    final localKind = localDocumentKind(widget.metadata);
    if (localKind == null || reason == 'unreadable' || tooLargeToFetch) {
      setState(() {
        unavailable = tooLargeToFetch
            ? 'This file is too large to open here. Download it instead.'
            : refusalMessage(reason);
        unavailableRetry = null;
      });
      return;
    }
    setState(() => localFetch = true);
    final prepared = await fetchOriginal();
    if (!current || ticket != request || prepared == null) {
      await prepared?.dispose();
      return;
    }
    lease = prepared;
    try {
      final read = await readLocalDocument(prepared.file, localKind);
      if (!current || ticket != request) return;
      setState(() {
        document = read.data;
        truncated = false;
        local = read.truncated ? read : null;
      });
      if (!read.truncated) unawaited(storeDocument(read.data, false));
    } on LocalDocumentUnreadable {
      if (!current || ticket != request) return;
      setState(() => unavailable = refusalMessage('unreadable'));
    }
  }

  Future<void> openWithSystem() async {
    if (opening || !current) return;
    final holding = lease != null;
    setState(() {
      opening = true;
      localFetch = !holding;
      unavailableRetry = null;
    });
    try {
      var file = lease?.file;
      if (file == null) {
        final prepared = await fetchOriginal();
        if (!current || prepared == null) {
          await prepared?.dispose();
          return;
        }
        lease = prepared;
        file = prepared.file;
      }
      final mime =
          '${widget.metadata['mimeType'] ?? 'application/octet-stream'}';
      await (widget.opener ?? AttachmentFiles().open)(file.path, mime);
    } catch (failure) {
      if (current) {
        final noApp =
            failure is FileSystemException || failure is PlatformException;
        setState(() {
          unavailable = noApp
              ? 'No application can open this file.'
              : fetchFailureText(failure);
          unavailableRetry = noApp ? null : openWithSystem;
        });
        logUserError(
          failure,
          where: 'attachment open ${widget.metadata['id']}',
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          opening = false;
          localFetch = false;
        });
      }
    }
  }

  Future<(Map<String, dynamic>, bool)?> readStoredDocument() async {
    final cache = widget.controller.attachmentMedia.diskCache;
    if (cache == null) return null;
    try {
      final bytes = await cache.readPreview(documentKey);
      if (bytes == null) return null;
      final value = jsonDecode(utf8.decode(bytes));
      if (value is Map &&
          value['data'] is Map &&
          _documentDataKinds.contains(value['data']['kind'])) {
        return (
          Map<String, dynamic>.from(value['data'] as Map),
          value['truncated'] == true,
        );
      }
      await cache.remove(documentKey); // Unreadable: fetched again.
    } catch (_) {}
    return null;
  }

  Future<void> storeDocument(Map<String, dynamic> data, bool truncated) async {
    final cache = widget.controller.attachmentMedia.diskCache;
    if (cache == null) return;
    try {
      await cache.writePreview(
        documentKey,
        Uint8List.fromList(
          utf8.encode(jsonEncode({'data': data, 'truncated': truncated})),
        ),
      );
    } catch (_) {}
  }

  AttachmentImageStoreKey get documentKey => widget.controller.attachmentMedia
      .cacheKey(widget.metadata, 'preview', channelId: _ownerChannelId ?? '');

  void bindPlayer(AttachmentPlayer next) {
    final old = playbackEvents;
    playbackEvents = null;
    unawaited(old?.cancel());
    player = next;
    playback = next.playback;
    playbackEvents = next.changes.listen((value) {
      if (!current || !identical(player, next)) return;
      videoComments?.playbackChanged(value);
      setState(() {
        playback = value;
        if (value.error) {
          error = _mediaPlayError;
          mediaFailure = value.failure ?? mediaFailure;
          unawaited(next.pause().catchError((_) {}));
        }
      });
    });
    if (mounted) setState(() {});
    videoComments?.consumePendingSeek();
  }

  bool get platformViewsAvailable =>
      widget.hdrDetector != null ||
      (widget.playerFactory == null &&
          attachmentBackendFor(defaultTargetPlatform) ==
              AttachmentBackend.system);

  Future<bool> detectHdr() async {
    final key = attachmentMediaKey(widget.metadata);
    final verdicts =
        widget.controller.attachmentMedia.playerSessions.hdrVerdicts;
    final known = verdicts[key];
    if (known != null) return known;
    final url = AttachmentFiles.attachmentUri(
      await widget.controller.attachmentMedia.url(
        _attachmentId,
        channelId: _ownerChannelId,
        coalesce: true,
      ),
    );
    final detector = widget.hdrDetector;
    final verdict = detector != null
        ? await detector(url)
        : (await probeMp4Color(
                AttachmentHttp.shared,
                url,
                cancel: cancel,
              ))?.hdr ??
              false;
    if (verdicts.length > 64) verdicts.remove(verdicts.keys.first);
    return verdicts[key] = verdict;
  }

  Future<void> considerHdr(PlayerHold shared) async {
    if (!platformViewsAvailable || hdrHold != null) return;
    var pausedPlaying = false;
    Future<void> resumeShared() async {
      if (!pausedPlaying || shared.orphaned) return;
      pausedPlaying = false;
      try {
        if (!shared.player.playback.playing) await shared.player.toggle();
      } on Object {
        // best effort: the shared player may already be gone
      }
    }

    try {
      if (!await detectHdr() || !current || hdrHold != null || exiting) return;
      final started = Stopwatch()..start();
      final base = shared.player.playback;
      await shared.player.pause();
      pausedPlaying = base.playing;
      final native = _acquireVideoSession(hdr: true, start: base.position);
      hdrHold = native;
      await native.ready;
      if (!current || exiting || !identical(hdrHold, native)) {
        if (identical(hdrHold, native)) hdrHold = null;
        native.release();
        await resumeShared();
        return;
      }
      await native.player.volume(base.volume);
      if (base.playing) await native.player.toggle();
      debugLastHdrHandoff = HdrHandoff(
        started.elapsedMilliseconds,
        base.position,
      );
      debugPrint(
        'raft.media: hdr handoff ${started.elapsedMilliseconds} ms at ${base.position.inMilliseconds} ms',
      );
      bindPlayer(native.player);
    } on Object {
      if (hdrHold != null && !identical(player, hdrHold!.player)) {
        hdrHold?.release();
        hdrHold = null;
      }
      if (hdrHold == null) await resumeShared();
    }
  }

  bool swappingBack = false;

  Future<void> endHdr({bool rebind = true}) async {
    final native = hdrHold, shared = hold;
    if (native == null) return;
    hdrHold = null;
    final last = native.player.playback;
    if (rebind && mounted) setState(() => swappingBack = true);
    native.release();
    if (shared != null && !shared.orphaned) {
      try {
        await shared.player.seek(last.position);
        await shared.player.volume(last.volume);
        if (last.playing) await shared.player.toggle();
      } on Object {
        // best effort
      }
    }
    if (rebind && shared != null && !shared.orphaned && mounted) {
      bindPlayer(shared.player);
      setState(() => swappingBack = false);
    }
  }

  ModalRoute<dynamic>? route;
  bool entered = false, exiting = false;

  void routeMoved() {
    final r = route;
    if (r == null) return;
    final animation = r.animation;
    final gesture = r.navigator?.userGestureInProgress ?? false;
    final nowExiting =
        animation?.status == AnimationStatus.reverse || gesture || !r.isActive;
    final nowEntered = animation == null || animation.isCompleted;
    if (nowExiting == exiting && nowEntered == entered) return;
    setState(() {
      exiting = nowExiting;
      entered = nowEntered;
    });
    if (nowExiting && hdrHold != null) unawaited(endHdr());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next = ModalRoute.of(context);
    if (identical(next, route)) return;
    _detachRoute(route);
    route = next;
    next?.animation?.addListener(routeMoved);
    next?.navigator?.userGestureInProgressNotifier.addListener(routeMoved);
    entered = next?.animation == null || next!.animation!.isCompleted;
  }

  Widget videoSurface(AttachmentPlayer p) {
    if (!swappingBack && (!p.usesPlatformView || (entered && !exiting))) {
      return p.video();
    }
    // ds-allow: video stage is black by design (Web VideoPreviewBody)
    return const ColoredBox(color: Color(0xFF000000));
  }

  Future<void> loadPage(int next) async {
    if (!current || lease == null) return;
    setState(() => loading = true);
    try {
      final value = await (widget.pdf ?? NativePdfRenderer()).render(
        lease!.file,
        next,
        cancel: cancel,
        authorized: () => current,
      );
      if (!current) return;
      _evictPageBytes();
      setState(() {
        page = next;
        pageBytes = value.bytes;
        pageCount = value.pageCount;
      });
    } catch (_) {
      if (current) {
        setState(
          () => error =
              'The PDF could not be opened. Download the original file.',
        );
      }
    } finally {
      if (current) setState(() => loading = false);
    }
  }

  Future<void> action(Future<void> Function(AttachmentPlayer) run) async {
    if (!current || player == null) return;
    try {
      await run(player!);
    } catch (caught) {
      if (current) {
        setState(() {
          error = _mediaPlayError;
          mediaFailure = player?.playback.failure ?? failureOfError(caught);
        });
      }
    }
  }

  @override
  void dispose() {
    invalidated = true;
    request++;
    cancel.cancel();
    transfer.dispose();
    widget.controller.removeListener(scopeChanged);
    videoComments?.dispose();
    commentSession.dispose();
    WidgetsBinding.instance.removeObserver(this);
    _evictPageBytes();
    pageBytes = null;
    unawaited(releaseInputs());
    super.dispose();
  }

  Future<void> releaseInputs() => cleanup ??= () async {
    final heldLease = lease;
    try {
      _detachRoute(route);
      await playbackEvents?.cancel();
      await endHdr(rebind: false);
      hold?.release();
      await ownPlayer?.dispose();
    } catch (_) {
    } finally {
      await heldLease?.dispose();
    }
  }();

  String? get copyText {
    final data = document;
    if (data == null) return null;
    return switch (data['kind']) {
      'text' => '${data['text'] ?? ''}',
      'markdown' => '${data['markdown'] ?? ''}',
      _ => null,
    };
  }

  bool get fetching =>
      (kind == 'pdf' || kind == 'audio' || localFetch) &&
      (loading || opening) &&
      lease == null &&
      document == null;

  String get transferMeta {
    final name = _filename;
    final size = _sizeBytes;
    final extension = name.contains('.')
        ? name.split('.').last.toUpperCase()
        : '${widget.metadata['mimeType'] ?? ''}';
    return size == null || size <= 0
        ? extension
        : '$extension · ${RaftAttachmentCard.formatSize(size)}';
  }

  Widget transferPanel(BuildContext context) => RaftFileTransferPanel(
    filename: _filename,
    meta: transferMeta,
    progress: transferView,
    fallbackTotal: _sizeBytes,
    failed: fetchFailed,
    onCancel: widget.onClose,
    onRetry: retry,
  );

  Widget errorPane(BuildContext context) {
    final failure = mediaFailure;
    final media = kind == 'video' || kind == 'audio';
    if (!media || failure == null) {
      return RaftLoadError(error!, onDark: kind == 'video');
    }
    final actions = MediaFailureActions.of(failure);
    return RaftLoadError(
      mediaFailureMessage(context, failure, video: kind == 'video'),
      onDark: kind == 'video',
      onRetry: actions.retry ? () => unawaited(retryPlayback()) : null,
      actions: [
        if (actions.networkSettings && widget.onNetworkSettings != null)
          RaftLoadErrorAction(
            key: const Key('viewer-network-settings'),
            label: 'Network Settings',
            glyph: RaftGlyph.network,
            onPressed: widget.onNetworkSettings,
          ),
        RaftLoadErrorAction(
          key: const Key('viewer-download'),
          label: 'Download Original',
          glyph: RaftGlyph.download,
          onPressed: current ? () => unawaited(widget.onDownload()) : null,
        ),
      ],
    );
  }

  Widget pager() {
    Widget navButton(RaftGlyph glyph, String tooltip, int? target) =>
        RaftIconButton(
          glyph: glyph,
          tooltip: tooltip,
          visualSize: 28,
          minimumTargetSize: 48,
          variant: RaftControlVariant.ghost,
          onPressed: target == null ? null : () => loadPage(target),
        );
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        navButton(
          RaftGlyph.chevronLeft,
          'Previous Page',
          !loading && page > 0 ? page - 1 : null,
        ),
        Text('${page + 1} / $pageCount'),
        navButton(
          RaftGlyph.chevronRight,
          'Next Page',
          !loading && page + 1 < pageCount ? page + 1 : null,
        ),
      ],
    );
  }

  Widget _previewBody(BuildContext context) {
    if (!current) return const SizedBox.shrink();
    if (dependency != null) {
      return LinuxDependencyNotice(
        feature: dependency!.feature,
        onRetry: retry,
        onDownload: () => unawaited(widget.onDownload()),
      );
    }
    if (fetching || fetchFailed) return Center(child: transferPanel(context));
    if (loading) {
      return Center(
        child: RaftSpinner(
          inverse: kind == 'video',
          size: kind == 'video' ? 32 : null,
        ),
      );
    }
    if (unavailable != null) {
      return RaftPreviewUnavailable(
        filename: _filename,
        meta: transferMeta,
        reason: unavailable!,
        busy: opening,
        onOpen: canOpenWithSystem && unavailableRetry == null
            ? openWithSystem
            : null,
        onRetry: unavailableRetry,
        onDownload: widget.onDownload,
      );
    }
    if (error != null) return errorPane(context);
    if (document != null) {
      return Column(
        children: [
          if (local != null)
            RaftPreviewNotice(
              message: raftFormat(
                context,
                'Large file: showing the first {count} lines.',
                {'count': local!.shown},
              ),
              onOpen: canOpenWithSystem ? openWithSystem : null,
              onDownload: widget.onDownload,
            ),
          Expanded(
            child: RaftDocumentPreview(data: document!, truncated: truncated),
          ),
        ],
      );
    }
    if (kind == 'pdf' && pageBytes != null) {
      return InteractiveViewer(
        child: RaftSizedImage.memory(
          pageBytes!,
          fit: BoxFit.contain,
          zoom: raftZoomableImageScale,
          evictOnDispose: true,
        ),
      );
    }
    if (kind == 'video' && player != null) {
      return videoComments!.overlay(
        context,
        playback,
        RaftVideoViewer(
          filename: _filename,
          video: videoSurface(player!),
          videoSize: playback.videoSize,
          playing: playback.playing,
          buffering: playback.buffering,
          position: playback.position,
          duration: playback.duration,
          volume: playback.volume,
          onTogglePlay: () => action((p) => p.toggle()),
          onSeek: (v) => action((p) => p.seek(v)),
          onVolume: (v) => action((p) => p.volume(v)),
          onDownload: current ? widget.onDownload : null,
        ),
      );
    }
    if (kind == 'audio' && player != null) {
      return RaftAudioPreview(
        filename: _filename,
        playing: playback.playing,
        position: playback.position,
        duration: playback.duration,
        volume: (playback.volume / 100).clamp(0.0, 1.0),
        onTogglePlay: () => action((p) => p.toggle()),
        onSeek: (v) => action((p) => p.seek(v)),
        onVolume: (v) => action((p) => p.volume(v * 100)),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) => RaftAttachmentPreviewShell(
    filename: _filename,
    page: widget.page,
    onClose: widget.onClose,
    onDownload: current ? widget.onDownload : null,
    onShare: current ? widget.onShare : null,
    copyText: copyText,
    canvas: document != null || kind == 'audio',
    dark: kind == 'video',
    commentSession: commentSession,
    commentsBuilder: current && kind != 'pdf' && widget.metadata['id'] is String
        ? (_, sheet) => AttachmentCommentsView(
            controller: widget.controller,
            attachmentId: widget.metadata['id'] as String,
            hostMessageId: widget.hostMessageId,
            filename: _filename,
            authorized: () => current,
            sheet: sheet,
          )
        : null,
    child: Column(
      children: [
        Expanded(child: _previewBody(context)),
        if (current && kind == 'pdf' && pageCount > 0) pager(),
      ],
    ),
  );
}
