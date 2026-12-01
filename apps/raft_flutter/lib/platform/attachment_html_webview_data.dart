import 'dart:async';

import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
// ignore: implementation_imports
import 'package:webview_flutter_android/src/android_webkit.g.dart'
    show PigeonInstanceManager, WebView;
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

abstract class AttachmentHtmlWebData {
  Future<void> lockDown();

  Future<void> purge();
}

AttachmentHtmlWebData attachmentHtmlWebData(WebViewController controller) =>
    switch (controller.platform) {
      final AndroidWebViewController android => _AndroidWebData(android),
      final WebKitWebViewController webKit => _DarwinWebData(
        webKit,
        WebKitWebViewCookieManager(
          const PlatformWebViewCookieManagerCreationParams(),
        ),
      ),
      _ => const _NoWebData(),
    };

class _NoWebData implements AttachmentHtmlWebData {
  const _NoWebData();
  @override
  Future<void> lockDown() async {}
  @override
  Future<void> purge() async {}
}

class _AndroidWebData implements AttachmentHtmlWebData {
  _AndroidWebData(this.controller);
  final AndroidWebViewController controller;
  static const channel = MethodChannel('app.raft/html-preview-privacy');

  @override
  Future<void> lockDown() async {
    await channel.invokeMethod<void>('lockDown');
    await AndroidWebViewCookieManager(
      const PlatformWebViewCookieManagerCreationParams(),
    ).setAcceptThirdPartyCookies(controller, false);
    final webView = PigeonInstanceManager.instance
        .getInstanceWithWeakReference<WebView>(controller.webViewIdentifier);
    await webView?.settings.setDomStorageEnabled(false);
    await controller.clearCache();
  }

  @override
  Future<void> purge() async {
    try {
      await controller.clearCache();
    } catch (_) {}
    await channel.invokeMethod<void>('purge');
  }
}

class _DarwinWebData implements AttachmentHtmlWebData {
  _DarwinWebData(this.controller, this.cookies);
  final WebKitWebViewController controller;
  final WebKitWebViewCookieManager cookies;

  Future<void> clear() async {
    await cookies.clearCookies();
    await controller.clearLocalStorage();
    await controller.clearCache();
  }

  @override
  Future<void> lockDown() => clear();

  @override
  Future<void> purge() async {
    try {
      await clear();
    } catch (_) {}
  }
}
