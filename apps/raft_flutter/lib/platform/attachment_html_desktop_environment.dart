import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_inappwebview_platform_interface/flutter_inappwebview_platform_interface.dart';

class DesktopHtmlEnvironment {
  DesktopHtmlEnvironment({this.platform, this.directory}) {
    final browser = platform;
    if (browser == null) return;
    final previous = browser.onBrowserProcessExited;
    browser.onBrowserProcessExited = (detail) {
      if (!_browserExited.isCompleted) _browserExited.complete();
      previous?.call(detail);
    };
  }

  final PlatformWebViewEnvironment? platform;
  final Directory? directory;
  final _browserExited = Completer<void>();

  static Future<DesktopHtmlEnvironment> create(TargetPlatform target) async {
    if (target != TargetPlatform.windows) return DesktopHtmlEnvironment();
    final directory = await Directory.systemTemp.createTemp('raft-html-');
    PlatformWebViewEnvironment? environment;
    try {
      environment = await PlatformWebViewEnvironment.static().create(
        settings: WebViewEnvironmentSettings(
          userDataFolder: directory.path,
          allowSingleSignOnUsingOSPrimaryAccount: false,
          areBrowserExtensionsEnabled: false,
          isCustomCrashReportingEnabled: false,
        ),
      );
      if (!await environment.isInterfaceSupported(
        WebViewInterface.ICoreWebView2Environment10,
      )) {
        throw StateError('The renderer cannot isolate this preview.');
      }
      return DesktopHtmlEnvironment(
        platform: environment,
        directory: directory,
      );
    } catch (_) {
      await environment?.dispose();
      if (await directory.exists()) await directory.delete(recursive: true);
      rethrow;
    }
  }

  Future<void> dispose() async {
    if (platform != null) {
      await _browserExited.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () {},
      );
    }
    await platform?.dispose();
    final folder = directory;
    if (folder == null) return;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
        return;
      } on FileSystemException {
        if (attempt == 2) rethrow;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    }
  }
}
