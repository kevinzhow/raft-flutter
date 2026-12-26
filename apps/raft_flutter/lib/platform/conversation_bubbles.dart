import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'bubble_avatar.dart' show BubbleArt;
import 'desktop_object_windows.dart';

/// Who wrote the message a conversation notification shows.
typedef BubbleSender = ({String id, String type, String name});

/// The one conversation an open bubble shows. The workspace shows it as a
/// desktop object window does: no sidebar, tabs or Back, and what is not of
/// this conversation goes to the whole app.
class BubbleWindow implements DesktopObjectWindow {
  BubbleWindow(this.object, this._bubbles);
  @override
  final ObjectWindowRoute object;
  final ConversationBubbles _bubbles;

  /// The whole app opens on [location]; Android closes the bubble.
  @override
  Future<bool> openInMain(Uri location) async {
    _bubbles.leaveFor = location;
    return _bubbles.openApp();
  }

  @override
  Future<void> navigateMain(Uri location) => openInMain(location);

  @override
  Future<void> close() => SystemNavigator.pop();
}

/// Android conversation bubbles (`app.raft/bubbles`, NativeBubbleBridge.kt).
///
/// A message notification that Android may show as a bubble is posted through
/// [show]; the person opening one puts this very app into the bubble's window
/// (BubbleActivity.kt), reported by [opened] and [closed]. Off or unsupported,
/// nothing here runs. See docs/background-inbox.md.
class ConversationBubbles extends ChangeNotifier {
  ConversationBubbles({MethodChannel? channel, bool? supported})
    : _channel = channel ?? const MethodChannel('app.raft/bubbles'),
      onAndroid = supported ?? (!kIsWeb && Platform.isAndroid);

  /// The process-wide instance; tests replace it.
  static ConversationBubbles instance = ConversationBubbles();

  final MethodChannel _channel;
  final bool onAndroid;
  Future<void>? _started;

  /// The conversation whose bubble is open now.
  String? get conversation => _open?.conversation;
  ({String conversation, String payload})? get open => _open;
  ({String conversation, String payload})? _open;

  /// What the app shows while the bubble is open; the coordinator sets it once
  /// the workspace is there.
  BubbleWindow? window;

  /// Where the person went from the bubble: the app opens there.
  Uri? leaveFor;

  /// Finds the pictures of a conversation's bubble.
  Future<BubbleArt?> Function(String payload, BubbleSender sender)? art;

  void Function(String payload)? onOpened;
  void Function()? onClosed;

  /// Starts listening, and reads the bubble that started this process.
  Future<void> init() => _started ??= _start();
  Future<void> _start() async {
    if (!onAndroid) return;
    _channel.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'opened':
          _opened(call.arguments);
        case 'closed':
          _closed();
      }
    });
    _opened(await _ask<Map<Object?, Object?>>('current'));
  }

  void _opened(Object? value) {
    if (value is! Map) return;
    final conversation = value['conversation'], payload = value['payload'];
    if (conversation is! String || payload is! String) return;
    _open = (conversation: conversation, payload: payload);
    onOpened?.call(payload);
    notifyListeners();
  }

  void _closed() {
    if (_open == null) return;
    _open = null;
    window = null;
    onClosed?.call();
    notifyListeners();
  }

  /// This phone has bubbles at all.
  Future<bool> supported() async =>
      onAndroid && (await _ask<bool>('supported') ?? false);

  /// The person lets Raft bubble (all conversations, or the ones they pick).
  Future<bool> allowed() async =>
      onAndroid && (await _ask<bool>('allowed') ?? false);

  Future<bool> openSettings() async =>
      onAndroid && (await _ask<bool>('openSettings') ?? false);

  /// Leaves the bubble for the whole app.
  Future<bool> openApp() async =>
      onAndroid && (await _ask<bool>('openApp') ?? false);

  /// Drops the conversations Android knows: they belong to the account that
  /// is leaving.
  Future<void> forget() async {
    if (onAndroid) await _ask<Object?>('forget');
  }

  /// Leaves only [server]'s conversations under the launcher's icon: Raft
  /// opens no other server's.
  Future<void> showOnly(String server) async {
    if (onAndroid) await _ask<Object?>('showOnly', {'server': server});
  }

  /// Posts a notification that can bubble; false when this phone refused.
  Future<bool> show(Map<String, Object?> notification) async =>
      onAndroid && (await _ask<bool>('show', notification) ?? false);

  Future<T?> _ask<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}
