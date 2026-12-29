import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:raft_client/raft_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/device_preferences.dart';

/// What the persistent notification says about the live connection.
enum StayOnlineState {
  connected('Connected'),
  reconnecting('Reconnecting'),

  /// No server is open, so there is no connection to receive anything over.
  offline('Not connected');

  const StayOnlineState(this.label);
  final String label;
}

/// Settings › Notifications › "Stay online in the background" (Android).
///
/// While the switch is on and an account is signed in, a foreground service
/// (`app.raft/stay-online`, StayOnlineService.kt) keeps the process and this
/// isolate running after the app leaves the screen, so the live socket goes on
/// receiving `notification:push`. The service holds no connection: this class
/// tells it what the connection really is. See docs/background-inbox.md.
class StayOnline extends ChangeNotifier with WidgetsBindingObserver {
  StayOnline({MethodChannel? channel, bool? supported})
    : _channel = channel ?? const MethodChannel('app.raft/stay-online'),
      supported = supported ?? (!kIsWeb && Platform.isAndroid);

  /// The process-wide instance; tests replace it.
  static StayOnline instance = StayOnline();

  /// This device's choice; absent means off.
  static const preferenceKey = 'raft.stay-online.v1';

  static const title = 'Stay online in the background';
  static const _channelDescription =
      'Shows whether Rafft is connected while it stays online in the background.';

  final MethodChannel _channel;
  final bool supported;

  bool _enabled = false;
  bool get enabled => _enabled;

  /// The phone ended Raft while it stayed online (its own app manager, not a
  /// crash or an update); it will again unless the person allows Raft there.
  bool _stoppedBySystem = false;
  bool get stoppedBySystem => _stoppedBySystem;

  /// The person has read it. It comes back only after another such stop.
  void acknowledgeStop() {
    if (!_stoppedBySystem) return;
    _stoppedBySystem = false;
    notifyListeners();
    unawaited(_send('acknowledgeStop'));
  }

  /// Words of the notification in the app's display language.
  String Function(String source) localize = (source) => source;

  RaftClient? _account;
  StreamSubscription<RaftEvent>? _events;
  bool _serverOpen = false;

  /// The label last sent while the service was asked to run; null when not.
  String? _shown;
  bool _attached = false;

  /// Reads the choice and starts following the app lifecycle.
  Future<void> init() async {
    if (!supported || _attached) return;
    _attached = true;
    WidgetsBinding.instance.addObserver(this);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'turnedOff') await setEnabled(false);
    });
    final preferences =
        DevicePreferences.current ?? await DevicePreferences.load();
    _enabled = preferences?.getBool(preferenceKey) ?? false;
    notifyListeners();
    sync();
    try {
      _stoppedBySystem =
          await _channel.invokeMethod<bool>('stoppedBySystem') ?? false;
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
    if (_stoppedBySystem) notifyListeners();
  }

  /// Stores the choice, then starts or stops the service. Throws, with nothing
  /// changed, when the choice cannot be stored.
  Future<void> setEnabled(bool value) async {
    if (!supported || value == _enabled) return;
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setBool(preferenceKey, value)) {
      throw StateError('Preference write failed.');
    }
    _enabled = value;
    notifyListeners();
    acknowledgeStop();
    sync();
  }

  /// The signed-in account; null on sign-out.
  void bindAccount(RaftClient? client) {
    if (!supported) return;
    if (!identical(client, _account)) {
      unawaited(_events?.cancel());
      _account = client;
      _events = client?.events.listen((_) => sync());
    }
    sync();
  }

  /// Whether a server is open: only then is there a connection that brings
  /// this account's notifications.
  void bindServer(bool open) {
    if (!supported) return;
    _serverOpen = open;
    sync();
  }

  StayOnlineState get state => !_serverOpen
      ? StayOnlineState.offline
      : _account?.connected == true
      ? StayOnlineState.connected
      : StayOnlineState.reconnecting;

  bool get _wanted {
    final account = _account;
    return _enabled &&
        account != null &&
        account.user != null &&
        !account.accountDeletion.active;
  }

  bool get _visible => switch (WidgetsBinding.instance.lifecycleState) {
    null || AppLifecycleState.resumed || AppLifecycleState.inactive => true,
    _ => false,
  };

  /// Brings the service in line with the switch, the account and the
  /// connection. Cheap when nothing changed: it sends nothing.
  void sync({bool refresh = false}) {
    if (!supported) return;
    if (!_wanted) {
      if (_shown == null) return;
      _shown = null;
      unawaited(_send('stop'));
      return;
    }
    final label = localize(state.label);
    if (label == _shown && !refresh) return;
    // Android starts a foreground service only for a visible app. Out of sight
    // this can only change what a running one shows; the next resume starts it.
    final started = _shown != null;
    if (!_visible && !started) return;
    _shown = label;
    unawaited(
      _send(_visible ? 'start' : 'update', {
        'title': label,
        'turnOff': localize('Turn off'),
        'channelName': localize(title),
        'channelDescription': localize(_channelDescription),
      }),
    );
  }

  Future<void> _send(String method, [Object? arguments]) async {
    try {
      await _channel.invokeMethod<Object?>(method, arguments);
    } on PlatformException {
      // The service is optional; the app works without it.
    } on MissingPluginException {
      // A host without the native bridge.
    }
  }

  /// Every return to the app starts the service again: the system may have
  /// refused or stopped it, or the notification permission is new.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) sync(refresh: true);
  }

  @override
  void dispose() {
    if (_attached) {
      WidgetsBinding.instance.removeObserver(this);
      _channel.setMethodCallHandler(null);
    }
    unawaited(_events?.cancel());
    super.dispose();
  }
}
