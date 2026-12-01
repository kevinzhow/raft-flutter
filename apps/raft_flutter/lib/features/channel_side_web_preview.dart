import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewPlatform;

import '../data/raft_permalink.dart';
import '../data/workspace_controller.dart';
import '../platform/content_links.dart';
import '../platform/macos_voice_over.dart';
import 'artifacts/artifact_frame_bridge.dart';
import 'channel_side_flags.dart';

const webPreviewPhoneWidth = 390.0;

enum WebPreviewWidth { desktop, phone }

class WebPreviewPage {
  const WebPreviewPage({required this.url, required this.conversationId});

  final String url;

  final String conversationId;

  @override
  bool operator ==(Object other) =>
      other is WebPreviewPage &&
      other.url == url &&
      other.conversationId == conversationId;

  @override
  int get hashCode => Object.hash(url, conversationId);
}

Uri? webPreviewUrl(String? href) {
  if (href == null || href.isEmpty) return null;
  final uri = Uri.tryParse(href);
  if (uri == null || uri.host.isEmpty) return null;
  return uri.scheme == 'http' || uri.scheme == 'https' ? uri : null;
}

Set<String> raftAppHostnames(WorkspaceController w) => {
  ContentLinks.originFor(w.client.origin).host,
  ...defaultRaftPermalinkHostnames,
};

Uri? webPreviewTarget(String? href, Iterable<String> raftHostnames) {
  final url = webPreviewUrl(href);
  if (url == null || url.userInfo.isNotEmpty) return null;
  if (raftHostnames.contains(url.host)) return null;
  return url;
}

bool canFrameWebPreview(String url) => webPreviewUrl(url)?.scheme == 'https';

({String host, String rest}) webPreviewAddressParts(String url) {
  final uri = webPreviewUrl(url);
  if (uri == null) return (host: url, rest: '');
  final name = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
  final path = uri.path == '/' ? '' : uri.path;
  return (
    host: uri.hasPort ? '$name:${uri.port}' : name,
    rest:
        '$path${uri.hasQuery ? '?${uri.query}' : ''}'
        '${uri.hasFragment ? '#${uri.fragment}' : ''}',
  );
}

class WebPreviewPlatform {
  const WebPreviewPlatform({
    this.operatingSystem,
    this.voiceOver,
    this.webViewAvailable,
  });

  final String? operatingSystem;
  final ValueListenable<bool>? voiceOver;

  final bool? webViewAvailable;

  String get os => operatingSystem ?? Platform.operatingSystem;
  ValueListenable<bool> get voiceOverState =>
      voiceOver ?? MacosVoiceOver.instance;

  bool get hasWebView =>
      artifactFrameSupportFor(os) == ArtifactFrameSupport.webView &&
      (webViewAvailable ?? WebViewPlatform.instance != null);

  bool get frames =>
      artifactFrameSupportFor(os, voiceOver: voiceOverState.value) ==
          ArtifactFrameSupport.webView &&
      (webViewAvailable ?? WebViewPlatform.instance != null);
}

class WebPreviewStore extends ChangeNotifier {
  WebPreviewStore._();

  static final _owners = Expando<WebPreviewStore>();

  static WebPreviewStore of(WorkspaceController w) {
    final existing = _owners[w];
    if (existing != null) return existing;
    final created = _owners[w] = WebPreviewStore._();
    w.services.disposeWithSession(created.dispose);
    return created;
  }

  WebPreviewPlatform platform = const WebPreviewPlatform();

  WebPreviewPage? _page;
  int _openedAt = 0;
  WebPreviewWidth _width = WebPreviewWidth.desktop;
  int _reloads = 0;

  WebPreviewPage? get page => _page;

  WebPreviewPage? pageFor(String? conversationId) =>
      conversationId != null && _page?.conversationId == conversationId
      ? _page
      : null;

  int get openedAt => _openedAt;
  WebPreviewWidth get width => _width;

  int get reloads => _reloads;

  void open(WebPreviewPage page) {
    final parsed = webPreviewUrl(page.url);
    if (parsed == null) return;
    _page = WebPreviewPage(
      url: parsed.toString(),
      conversationId: page.conversationId,
    );
    _openedAt = DateTime.now().millisecondsSinceEpoch;
    _reloads = 0;
    notifyListeners();
  }

  void close() {
    if (_page == null) return;
    _page = null;
    notifyListeners();
  }

  void setWidth(WebPreviewWidth width) {
    if (_width == width) return;
    _width = width;
    notifyListeners();
  }

  void reload() {
    _reloads++;
    notifyListeners();
  }
}

String? webPreviewConversationHost(
  WorkspaceController w,
  String conversationId,
) {
  final channelId = w.channel?.id;
  if (channelId == conversationId) return channelId;
  final thread = w.threadIdentity;
  final presentation = w.messageDomain.presentation;
  if (channelId == null ||
      thread == null ||
      thread.taskId != null ||
      w.section != 'chat' ||
      thread.parentChannelId != channelId ||
      w.threadChannelId != conversationId ||
      !presentation.mainPresented ||
      !presentation.threadPresented) {
    return null;
  }
  return channelId;
}

bool openWebPreviewBeside(
  WorkspaceController w,
  String url, {
  required String conversationId,
}) {
  final store = WebPreviewStore.of(w);
  final target = webPreviewTarget(url, raftAppHostnames(w));
  if (target == null || !canFrameWebPreview(target.toString())) return false;
  if (!ChannelSideFlags.of(w).webPreview || !store.platform.frames) {
    return false;
  }
  final host = webPreviewConversationHost(w, conversationId);
  if (host == null) return false;
  store.open(WebPreviewPage(url: target.toString(), conversationId: host));
  return true;
}
