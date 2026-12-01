import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

Future<void> clearArtifactWebData() => artifactWebDataClearer();

@visibleForTesting
Future<void> Function() artifactWebDataClearer =
    debugPlatformArtifactWebDataClearer;

@visibleForTesting
Future<void> debugPlatformArtifactWebDataClearer() => _clearPlatformWebData();

Future<void> _clearPlatformWebData() async {
  if (WebViewPlatform.instance == null) return;
  try {
    await WebViewCookieManager().clearCookies();
  } on Object catch (error) {
    debugPrint('[artifact-web-data] cookies not cleared: ${error.runtimeType}');
  }
  try {
    final controller = WebViewController();
    await controller.clearLocalStorage();
    await controller.clearCache();
  } on Object catch (error) {
    debugPrint('[artifact-web-data] storage not cleared: ${error.runtimeType}');
  }
}
