import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:raft_ui/raft_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../platform/system_bars.dart';
import '../platform/artifact_download_bridge.dart';
import '../platform/attachment_files.dart';
import 'artifact_download_controller.dart';
import 'artifact_link.dart';
import 'human_login.dart';
import 'human_login_scope.dart';
import 'human_login_sheet.dart';
import 'private_app_invite.dart';

Future<void> openArtifactLink(
  BuildContext context,
  Uri uri, {
  ArtifactWebViewBuilder? webViewBuilder,
  Future<bool> Function(Uri)? openExternal,
}) {
  final page = RaftAdaptiveWorkspace.compactOf(context);
  final api = HumanLoginScope.maybeOf(context);
  Widget viewer(BuildContext context) => ArtifactViewer(
    uri: uri,
    api: api,
    page: page,
    webViewBuilder: webViewBuilder,
    openExternal: openExternal,
    onClose: () => Navigator.of(context).pop(),
  );
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push<void>(
    page
        ? RaftPreviewPageRoute<void>(
            settings: const RouteSettings(name: '/artifact'),
            builder: (context) {
              final surface = RaftTokens.of(context).panel;
              // ds-allow: Native route owns keyboard insets and system bars; raft_ui owns the header.
              return Scaffold(
                backgroundColor: surface,
                body: RaftSystemBarSurface(
                  statusBarFallback: surface,
                  child: viewer(context),
                ),
              );
            },
          )
        : RaftFullBleedDialogRoute<void>(context: context, builder: viewer),
  );
}

typedef ArtifactWebViewBuilder = Widget Function(
  BuildContext context,
  WebViewController controller,
);

Widget _platformWebView(BuildContext context, WebViewController controller) =>
    WebViewWidget(controller: controller);

class ArtifactViewer extends StatefulWidget {
  const ArtifactViewer({
    super.key,
    required this.uri,
    required this.api,
    required this.onClose,
    this.page = false,
    this.webViewBuilder,
    this.openExternal,
    this.configure,
    this.bindDownloads,
    this.downloadFiles,
  });
  final Uri uri;

  final HumanLoginApi? api;
  final VoidCallback onClose;

  final bool page;
  final ArtifactWebViewBuilder? webViewBuilder;
  final Future<bool> Function(Uri)? openExternal;

  final void Function(WebViewController controller)? configure;
  final ArtifactDownloadBinder? bindDownloads;
  final AttachmentFiles Function(Dio)? downloadFiles;

  @override
  State<ArtifactViewer> createState() => _ArtifactViewerState();
}

class _ArtifactViewerState extends State<ArtifactViewer> {
  late final WebViewController controller;
  late final ArtifactDownloadController downloads;
  ArtifactDownloadBinding? downloadBinding;
  late Uri current = widget.uri;

  Uri? lastPage;
  int progress = 0;
  // ignore: raft_lints/avoid_imperative_notice_state -- Cleared by Retry and by the next page that loads.
  String? loadError;
  bool takingOver = false, closed = false;
  bool canGoBack = false, goingBack = false;
  int historyRevision = 0;

  final trusted = <Uri>[...ArtifactLinks.origins()];
  static const privacyChannel = MethodChannel('app.raft/html-preview-privacy');

  @override
  void initState() {
    super.initState();
    downloads = ArtifactDownloadController(
      origin: widget.uri,
      files: widget.downloadFiles,
    )..addListener(downloadChanged);
    controller = WebViewController();
    final navigationReady = Future.wait([
      controller.setJavaScriptMode(JavaScriptMode.unrestricted),
      controller.setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: onNavigationRequest,
          onUrlChange: (change) {
            final url = change.url;
            if (url != null && mounted) onUrl(Uri.tryParse(url));
          },
          onProgress: (percent) {
            if (mounted) setState(() => progress = percent);
          },
          onPageFinished: (url) {
            final uri = Uri.tryParse(url);
            if (!mounted || uri == null) return;
            if (isTakeover(uri)) return;
            setState(() {
              lastPage = uri;
              current = uri;
              loadError = null;
              progress = 100;
            });
            unawaited(refreshHistory());
          },
          onWebResourceError: (error) {
            if (mounted && (error.isForMainFrame ?? false)) {
              setState(() => loadError = error.description);
            }
          },
        ),
      ),
    ]);
    widget.configure?.call(controller);
    unawaited(start(navigationReady));
  }

  void downloadChanged() {
    if (mounted && !closed) setState(() {});
  }

  Future<void> start(Future<void> navigationReady) async {
    await navigationReady;
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        await privacyChannel.invokeMethod<void>('enableCookies');
      } on MissingPluginException {
        // No Android host (tests): nothing to enable.
      } on PlatformException {
        // Cookies stay as they are; the page may ask for sign-in again.
      }
    }
    if (!mounted || closed) return;
    try {
      final binding =
          await (widget.bindDownloads ?? ArtifactDownloadBridge.connect)(
            controller,
            widget.uri,
            downloads.receive,
          );
      if (!mounted || closed) {
        await binding?.dispose();
        return;
      }
      downloadBinding = binding;
    } on MissingPluginException {
      // Non-Android hosts do not provide this Android-only download bridge.
    } on PlatformException {
      downloads.receive(
        const ArtifactDownloadRequest(
          url: '',
          filename: '',
          mimeType: '',
          rejected: true,
        ),
      );
    }
    if (mounted && !closed) await controller.loadRequest(widget.uri);
  }

  bool isTakeover(Uri uri) {
    final api = widget.api;
    if (api == null ||
        !api.loginWebOrigins.any(
          (origin) => isHumanLoginSetupUri(uri, origin),
        )) {
      return false;
    }
    try {
      final callback = Uri.tryParse(
        HumanLoginRequest.fromSetupUri(uri).returnUrl,
      );
      return callback != null && isArtifactCallback(callback);
    } on FormatException {
      return false;
    }
  }

  bool isArtifactCallback(Uri uri) =>
      isSafeOAuthReturnUrl(uri.toString()) &&
      ArtifactLinks.matches(uri, origins: [widget.uri]);

  bool trustedOrigin(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'https' && scheme != 'http') return false;
    return trusted.any(
      (origin) =>
          origin.scheme.toLowerCase() == scheme &&
          origin.host.toLowerCase() == uri.host.toLowerCase() &&
          _port(origin) == _port(uri),
    );
  }

  static int _port(Uri uri) => uri.hasPort
      ? uri.port
      : uri.scheme.toLowerCase() == 'https'
      ? 443
      : 80;

  FutureOr<NavigationDecision> onNavigationRequest(NavigationRequest request) {
    final uri = Uri.tryParse(request.url);
    if (uri == null) return NavigationDecision.prevent;
    if (closed) {
      return request.url == 'about:blank'
          ? NavigationDecision.navigate
          : NavigationDecision.prevent;
    }
    if (!request.isMainFrame) return NavigationDecision.navigate;
    if (uri.toString() == widget.uri.toString() || trustedOrigin(uri)) {
      return NavigationDecision.navigate;
    }
    if (isTakeover(uri)) {
      unawaited(takeOver(uri));
      return NavigationDecision.prevent;
    }
    if (uri.scheme == 'https' || uri.scheme == 'http') {
      unawaited(launch(uri));
    }
    return NavigationDecision.prevent;
  }

  void onUrl(Uri? uri) {
    if (uri == null || !isTakeover(uri) || takingOver) return;
    unawaited(takeOver(uri));
  }

  Future<bool> launch(Uri uri) => widget.openExternal != null
      ? widget.openExternal!(uri)
      : launchUrl(uri, mode: LaunchMode.externalApplication);

  Future<void> takeOver(Uri setup) async {
    final api = widget.api;
    if (api == null || takingOver) return;
    takingOver = true;
    try {
      final request = HumanLoginRequest.fromSetupUri(setup);
      final openInApp = PrivateAppInviteScope.opener(context);
      Uri? leaveFor;
      final location = await showHumanLoginSheet(
        context,
        api: api,
        request: request,
        openInApp: openInApp == null ? null : (to) async => leaveFor = to,
      );
      if (!mounted) return;
      final members = leaveFor;
      if (members != null && openInApp != null) {
        widget.onClose();
        await openInApp(members);
        return;
      }
      if (location == null) {
        await returnToSignIn();
      } else if (!isArtifactCallback(location)) {
        setState(() => loadError = 'The sign-in callback could not be loaded.');
        await returnToSignIn();
      } else {
        trusted.add(Uri.parse(location.origin));
        setState(() => loadError = null);
        await controller.loadRequest(location);
      }
    } finally {
      takingOver = false;
    }
  }

  Future<void> returnToSignIn() async {
    final back = lastPage;
    if (back == null) return;
    final shown = Uri.tryParse(await controller.currentUrl() ?? '');
    if (shown == null || shown.toString() != back.toString()) {
      await controller.loadRequest(back);
    }
  }

  Future<void> openInBrowser() async {
    final url = current;
    if (url.scheme != 'https' && url.scheme != 'http') return;
    await launch(url);
  }

  Future<void> retry() async {
    setState(() {
      loadError = null;
      progress = 0;
    });
    await controller.loadRequest(lastPage ?? widget.uri);
  }

  Future<void> refreshHistory() async {
    final revision = ++historyRevision;
    final bool available;
    try {
      available = current != widget.uri && await controller.canGoBack();
    } on PlatformException {
      return;
    }
    if (!mounted || closed || revision != historyRevision) return;
    if (canGoBack != available) setState(() => canGoBack = available);
  }

  Future<void> back() async {
    if (closed || goingBack) return;
    goingBack = true;
    try {
      final shown =
          Uri.tryParse(await controller.currentUrl() ?? '') ?? current;
      if (shown != widget.uri && await controller.canGoBack()) {
        if (!mounted || closed) return;
        await controller.goBack();
        await refreshHistory();
      } else if (mounted && !closed) {
        close();
      }
    } finally {
      goingBack = false;
    }
  }

  void close() {
    if (closed) return;
    closed = true;
    downloads.retire();
    unawaited(downloadBinding?.dispose());
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    String tr(String s) => raftText(context, s);
    final t = RaftTokens.of(context);
    final actions = [
      if (!widget.page && canGoBack)
        RaftButton(
          key: const ValueKey('artifact-viewer-back'),
          glyph: RaftGlyph.chevronLeft,
          tooltip: tr('Back'),
          semanticLabel: tr('Back'),
          tone: RaftButtonRecipeVariant.ghost,
          size: RaftButtonRecipeSize.iconLg,
          onPressed: back,
        ),
      RaftLightboxIconAction(
        key: const ValueKey('artifact-viewer-open-browser'),
        glyph: RaftGlyph.externalLink,
        label: tr('Open in browser'),
        onPressed: openInBrowser,
      ),
    ];
    final title = current.host.isEmpty ? widget.uri.host : current.host;
    final header = widget.page
        ? RaftPanelHeaderBar(
            title: title,
            onBack: back,
            backKey: const ValueKey('artifact-viewer-close'),
            backTooltip: 'Close',
            actions: actions,
          )
        : RaftLightboxHeader(
            title: title,
            borderWidth: 1,
            onClose: close,
            closeLabel: 'Close',
            actions: actions,
          );
    final webView = (widget.webViewBuilder ?? _platformWebView)(
      context,
      controller,
    );
    final body = Stack(
      children: [
        Positioned.fill(child: webView),
        if (loadError != null)
          Positioned.fill(
            child: ColoredBox(
              color: t.panel,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(RaftSpace.x6),
                  child: Column(
                    key: const ValueKey('artifact-viewer-error'),
                    mainAxisSize: MainAxisSize.min,
                    spacing: RaftSpace.x3,
                    children: [
                      Text(
                        tr('This page could not be loaded.'),
                        textAlign: TextAlign.center,
                        style: RaftTypography.heading(t, size: 16, line: 22),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: RaftSpace.x3,
                        children: [
                          RaftButton(
                            label: tr('Retry'),
                            tone: RaftButtonRecipeVariant.outline,
                            size: RaftButtonRecipeSize.md,
                            onPressed: retry,
                          ),
                          RaftButton(
                            label: tr('Open in browser'),
                            tone: RaftButtonRecipeVariant.accent,
                            size: RaftButtonRecipeSize.md,
                            onPressed: openInBrowser,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (progress < 100 && loadError == null)
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: RaftProgressBar(
              key: const ValueKey('artifact-viewer-progress'),
              value: progress.toDouble(),
              size: RaftProgressRecipeSize.sm,
            ),
          ),
      ],
    );
    final content = Column(
      children: [
        header,
        if (downloads.status != ArtifactDownloadStatus.idle)
          RaftBanner(
            key: const ValueKey('artifact-download-status'),
            title: downloads.filename.isEmpty ? null : downloads.filename,
            status: downloads.status == ArtifactDownloadStatus.failed
                ? RaftBannerRecipeStatus.destructive
                : RaftBannerRecipeStatus.info,
            description: tr(switch (downloads.status) {
              ArtifactDownloadStatus.saving => 'Saving…',
              ArtifactDownloadStatus.cancelling => 'Cancelling…',
              ArtifactDownloadStatus.saved => 'Saved.',
              ArtifactDownloadStatus.cancelled => 'Download cancelled.',
              _ when downloads.unsupportedOrigin => 'This download is not available in the app. Open it in your browser.',
              _ => 'Download failed. Try again.',
            }),
            footer: downloads.status == ArtifactDownloadStatus.saving
                ? RaftTransferBar(value: downloads.progress.fraction)
                : null,
            action: Wrap(
              spacing: RaftSpace.x2,
              children: [
                if (downloads.busy)
                  RaftButton(
                    label: tr('Cancel'),
                    tone: RaftButtonRecipeVariant.ghost,
                    size: RaftButtonRecipeSize.sm,
                    onPressed:
                        downloads.status == ArtifactDownloadStatus.cancelling
                        ? null
                        : downloads.cancel,
                  )
                else ...[
                  if (downloads.retryable)
                    RaftButton(
                      label: tr('Retry'),
                      tone: RaftButtonRecipeVariant.outline,
                      size: RaftButtonRecipeSize.sm,
                      onPressed: downloads.retry,
                    ),
                  if (downloads.unsupportedOrigin)
                    RaftButton(
                      label: tr('Open in browser'),
                      tone: RaftButtonRecipeVariant.outline,
                      size: RaftButtonRecipeSize.sm,
                      onPressed: openInBrowser,
                    ),
                  RaftButton(
                    label: tr('Close'),
                    tone: RaftButtonRecipeVariant.ghost,
                    size: RaftButtonRecipeSize.sm,
                    onPressed: downloads.dismiss,
                  ),
                ],
              ],
            ),
          ),
        Expanded(child: body),
      ],
    );
    final scoped = CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: ColoredBox(
          key: const ValueKey('artifact-viewer'),
          color: t.panel,
          child: content,
        ),
      ),
    );
    final safe = SafeArea(bottom: false, child: scoped);
    return widget.page
        ? PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) unawaited(back());
            },
            child: safe,
          )
        // ds-allow: full-bleed viewer shell, the same Dialog.fullscreen the attachment preview shell uses (raft_ui)
        : Dialog.fullscreen(backgroundColor: t.panel, child: safe);
  }

  @override
  void dispose() {
    closed = true;
    downloads.removeListener(downloadChanged);
    downloads.dispose();
    unawaited(downloadBinding?.dispose());
    unawaited(
      controller
          .loadRequest(Uri.parse('about:blank'))
          .then<void>((_) {}, onError: (Object _) {}),
    );
    super.dispose();
  }
}
