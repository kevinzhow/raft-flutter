import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:raft_ui/raft_ui.dart';

import '../platform/attachment_http.dart';
import '../platform/content_links.dart';

const chineseCommunityQrConfigUrl =
    'https://static.raft.build/community/chinese-qr.json';

const chineseCommunityQrFallbackPath = '/community/chinese-qr.json';
const chineseCommunityPagePath = '/community/chinese';

bool showChineseCommunityEntry(BuildContext context) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'zh';

RaftMenuEntry communityHelpEntry(
  BuildContext context, {
  required String apiOrigin,
  required bool joining,
  required VoidCallback join,
}) {
  final chinese = showChineseCommunityEntry(context);
  return RaftMenuEntry(
    label: raftText(
      context,
      joining
          ? 'Joining community…'
          : chinese
          ? 'Join Chinese community'
          : 'Join community',
    ),
    glyph: RaftGlyph.usersRound,
    onPressed: joining
        ? null
        : chinese
        ? () => unawaited(showChineseCommunityPage(context, apiOrigin))
        : join,
  );
}

@immutable
class ChineseCommunityQrConfig {
  const ChineseCommunityQrConfig({
    required this.imageUrl,
    this.updatedAt,
    this.expiresAt,
    this.fallbackContact,
  });
  final String imageUrl;
  final String? updatedAt, expiresAt, fallbackContact;
}

ChineseCommunityQrConfig? normalizeChineseCommunityQrConfig(Object? value) {
  if (value is! Map) return null;
  String? text(String key) {
    final v = value[key];
    return v is String && v.trim().isNotEmpty ? v.trim() : null;
  }

  final image = text('imageUrl');
  if (image == null) return null;
  return ChineseCommunityQrConfig(
    imageUrl: image,
    updatedAt: text('updatedAt'),
    expiresAt: text('expiresAt'),
    fallbackContact: text('fallbackContact'),
  );
}

ChineseCommunityQrConfig? resolveChineseCommunityQrConfig(
  Object? value,
  Uri configUrl, {
  bool remote = true,
}) {
  final config = normalizeChineseCommunityQrConfig(value);
  if (config == null) return null;
  final Uri image;
  try {
    image = configUrl.resolve(config.imageUrl);
  } on FormatException {
    return null;
  }
  if ((remote && configUrl.scheme != 'https') ||
      image.origin != configUrl.origin ||
      !image.path.startsWith('/community/') ||
      image.userInfo.isNotEmpty ||
      image.hasQuery ||
      image.hasFragment) {
    return null;
  }
  return ChineseCommunityQrConfig(
    imageUrl: image.toString(),
    updatedAt: config.updatedAt,
    expiresAt: config.expiresAt,
    fallbackContact: config.fallbackContact,
  );
}

bool isChineseCommunityQrExpired(String? expiresAt, {DateTime? now}) {
  if (expiresAt == null) return false;
  final expires = DateTime.tryParse(expiresAt);
  if (expires == null) return false;
  return expires.isBefore(now ?? DateTime.now());
}

typedef ChineseCommunityFetch = Future<Object?> Function(String url);

Future<Object?> _fetchJson(String url) async {
  final response = await AttachmentHttp.shared.get<Object?>(
    url,
    options: Options(
      responseType: ResponseType.json,
      headers: const {'Cache-Control': 'no-store'},
    ),
  );
  return response.data;
}

Future<void> showChineseCommunityPage(BuildContext context, String apiOrigin) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: chineseCommunityPagePath),
        builder: (_) => ChineseCommunityPage.forOrigin(apiOrigin),
      ),
    );

class ChineseCommunityPage extends StatefulWidget {
  const ChineseCommunityPage({
    super.key,
    this.configUrl = chineseCommunityQrConfigUrl,
    required this.fallbackConfigUrl,
    this.fetch = _fetchJson,
    this.now,
    this.imageBuilder,
    this.onClose,
  });

  ChineseCommunityPage.forOrigin(String origin, {super.key, this.onClose})
    : fallbackConfigUrl = ContentLinks.originFor(origin)
          .resolve(chineseCommunityQrFallbackPath)
          .toString(),
      configUrl = chineseCommunityQrConfigUrl,
      fetch = _fetchJson,
      now = null,
      imageBuilder = null;

  final String configUrl;

  final String fallbackConfigUrl;
  final ChineseCommunityFetch fetch;
  final DateTime Function()? now;
  final VoidCallback? onClose;

  final Widget Function(String url, VoidCallback onError)? imageBuilder;

  @override
  State<ChineseCommunityPage> createState() => _ChineseCommunityPageState();
}

enum _Source { primary, fallback }

class _ChineseCommunityPageState extends State<ChineseCommunityPage> {
  bool loading = true;
  ChineseCommunityQrConfig? config;
  _Source source = _Source.primary;
  String missingReason = 'config';
  String? failedImageUrl;
  int request = 0;

  @override
  void initState() {
    super.initState();
    unawaited(loadConfig());
  }

  Future<ChineseCommunityQrConfig?> read(
    String url, {
    bool remote = true,
  }) async {
    try {
      return resolveChineseCommunityQrConfig(
        await widget.fetch(url),
        Uri.parse(url),
        remote: remote,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> loadFallback([String reason = 'config']) async {
    final ticket = ++request;
    final fallback = await read(widget.fallbackConfigUrl, remote: false);
    if (!mounted || ticket != request) return;
    setState(() {
      loading = false;
      config = fallback;
      source = _Source.fallback;
      missingReason = reason;
      failedImageUrl = null;
    });
  }

  Future<void> loadConfig() async {
    final ticket = ++request;
    setState(() {
      loading = true;
      failedImageUrl = null;
    });
    final primary = await read(widget.configUrl);
    if (!mounted || ticket != request) return;
    if (primary != null) {
      setState(() {
        loading = false;
        config = primary;
        source = _Source.primary;
      });
      return;
    }
    await loadFallback();
  }

  void imageFailed() {
    final current = config;
    if (current == null || failedImageUrl == current.imageUrl) return;
    if (source == _Source.primary) {
      unawaited(loadFallback('image'));
    } else {
      setState(() => failedImageUrl = current.imageUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = config;
    final expired =
        current != null &&
        isChineseCommunityQrExpired(current.expiresAt, now: widget.now?.call());
    final imageFailedNow =
        current != null && failedImageUrl == current.imageUrl;
    final showImage = current != null && !expired && !imageFailedNow;
    final unavailable = current == null
        ? missingReason == 'image'
              ? 'The QR code cannot be loaded. Please refresh later or contact the Raft team.'
              : 'The QR code is not configured yet. Refresh later or contact the Raft team.'
        : expired
        ? 'This QR code has expired. Please refresh later or contact the Raft team.'
        : imageFailedNow
        ? 'The QR code cannot be loaded. Please refresh later or contact the Raft team.'
        : 'The QR code is not configured yet. Refresh later or contact the Raft team.';
    final image = showImage
        ? (widget.imageBuilder ?? _networkImage)(current.imageUrl, () {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) imageFailed();
            });
          })
        : null;
    void close() {
      final onClose = widget.onClose;
      if (onClose == null) {
        Navigator.of(context).maybePop();
      } else {
        onClose();
      }
    }

    return Title(
      title: raftText(context, 'Scan the QR code to join'),
      color: RaftTokens.of(context).panel,
      child: RaftDismissScope(
        onDismiss: close,
        child: RaftChineseCommunityPage(
          state: loading
              ? RaftChineseCommunityQr.loading
              : showImage
              ? RaftChineseCommunityQr.image
              : RaftChineseCommunityQr.unavailable,
          image: image,
          unavailable: unavailable,
          leading: RaftIconButton(
            key: const ValueKey('chinese-community-back'),
            glyph: RaftGlyph.arrowLeft,
            tooltip: raftText(context, 'Back'),
            visualSize: 32,
            minimumTargetSize: 48,
            variant: RaftControlVariant.ghost,
            onPressed: close,
          ),
        ),
      ),
    );
  }

  static Widget _networkImage(String url, VoidCallback onError) => Builder(
    builder: (context) =>
        // ignore: raft_lints/avoid_raw_image_decode -- A QR code from the community host: a bounded 288px picture decoded at its own size (cacheWidth).
        Image.network(
          url,
          width: double.infinity,
          height: double.infinity,
          cacheWidth: (288 * MediaQuery.devicePixelRatioOf(context)).ceil(),
          fit: BoxFit.contain,
          filterQuality: FilterQuality.none,
          errorBuilder: (_, _, _) {
            onError();
            return const SizedBox.shrink();
          },
        ),
  );
}
