import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show PlatformWebViewController;
import 'package:webview_flutter_android/webview_flutter_android.dart';
// ignore: implementation_imports
import 'package:webview_flutter_android/src/android_webkit.g.dart'
    as android_webview;

import 'attachment_html_webview_data.dart';
import 'attachment_html_desktop.dart';
import 'attachment_html_geometry.dart';
import 'attachment_html_webview_events.dart';

export 'attachment_html_webview_events.dart';

bool get attachmentHtmlWebViewSupported =>
    attachmentHtmlDesktopSupported || WebViewPlatform.instance != null;

class AttachmentHtmlWebView extends StatefulWidget {
  const AttachmentHtmlWebView({
    super.key,
    required this.uri,
    required this.events,
    this.dataFor,
  });
  final Uri uri;

  final AttachmentHtmlWebData Function(WebViewController)? dataFor;
  final AttachmentHtmlWebViewEvents events;
  @override
  State<AttachmentHtmlWebView> createState() => _AttachmentHtmlWebViewState();
}

class _AttachmentHtmlWebViewState extends State<AttachmentHtmlWebView> {
  late final desktop = attachmentHtmlDesktopSupported;
  late final WebViewController controller;
  static final blank = Uri.parse('about:blank').toString();
  late final AttachmentHtmlWebData data;
  late final AttachmentHtmlGeometryController geometry;
  bool loadedReported = false, closed = false;

  @override
  void initState() {
    super.initState();
    if (desktop) return;
    controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onNavigationRequest: (request) {
            if (closed) {
              return request.url == blank
                  ? NavigationDecision.navigate
                  : NavigationDecision.prevent;
            }
            if (!request.isMainFrame) return NavigationDecision.prevent;
            if (request.url == widget.uri.toString() ||
                widget.events.onNavigation(request.url)) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onProgress: (percent) {
            if (!closed && !loadedReported) {
              widget.events.onProgress?.call(percent);
            }
          },
          onPageFinished: (_) {
            if (closed || loadedReported) return;
            loadedReported = true;
            widget.events.onGeometryReady?.call(geometry);
            widget.events.onLoaded();
          },
          onHttpError: (error) {
            if (!closed && error.request?.uri == widget.uri) {
              widget.events.onFailed(
                'the server answered ${error.response?.statusCode ?? 'with an error'}',
              );
            }
          },
          onWebResourceError: (error) {
            if (!closed && (error.isForMainFrame ?? false)) {
              widget.events.onFailed(error.description);
            }
          },
        ),
      );
    if (defaultTargetPlatform != TargetPlatform.macOS) {
      unawaited(
        controller
            // ds-allow: the document's own canvas; the web iframe is bg-white
            .setBackgroundColor(Colors.white)
            .catchError((Object _) {}),
      );
    }
    if (controller.platform case final AndroidWebViewController android) {
      unawaited(android.setAllowFileAccess(false));
      unawaited(android.setAllowContentAccess(false));
    }
    geometry = AttachmentHtmlGeometryController(
      uri: widget.uri,
      evaluate: controller.runJavaScriptReturningResult,
      currentUri: () async => Uri.tryParse(await controller.currentUrl() ?? ''),
      allowed: () => !closed && loadedReported,
    );
    data =
        widget.dataFor?.call(controller) ?? attachmentHtmlWebData(controller);
    unawaited(start());
  }

  Future<void> start() async {
    try {
      await data.lockDown();
    } catch (_) {
      if (!closed) widget.events.onFailed('the preview could not be isolated');
      return;
    }
    if (!closed) await controller.loadRequest(widget.uri);
  }

  @override
  void dispose() {
    if (desktop) {
      super.dispose();
      return;
    }
    closed = true;
    geometry.dispose();
    unawaited(
      controller
          .loadRequest(Uri.parse(blank))
          .then((_) => data.purge(), onError: (_) => data.purge()),
    );
    destroyAndroidWebView(controller.platform);
    super.dispose();
  }

  static const destroyDelay = Duration(milliseconds: 750);

  @visibleForTesting
  static void destroyAndroidWebView(
    PlatformWebViewController platform, {
    Duration delay = destroyDelay,
    Future<void> Function(int identifier)? destroy,
  }) {
    if (platform is! AndroidWebViewController) return;
    final id = platform.webViewIdentifier;
    Timer(delay, () {
      Future<void> run() async {
        if (destroy != null) return destroy(id);
        final view = android_webview.PigeonInstanceManager.instance
            .getInstanceWithWeakReference<android_webview.WebView>(id);
        await view?.destroy();
        if (!kReleaseMode) {
          debugPrint('[raft-memory] WebView $id destroyed: ${view != null}');
        }
      }

      unawaited(
        run().catchError((Object error) {
          if (!kReleaseMode) {
            debugPrint('[raft-memory] WebView $id destroy failed: $error');
          }
        }),
      );
    });
  }

  @override
  Widget build(BuildContext context) => desktop
      ? DesktopAttachmentHtmlWebView(
          key: ValueKey(widget.uri),
          uri: widget.uri,
          events: widget.events,
        )
      : WebViewWidget(controller: controller);
}
