import 'package:flutter/foundation.dart';
import 'package:flutter_dynamic_icon_plus/flutter_dynamic_icon_plus_platform_interface.dart';
import 'package:raft_ui/raft_ui.dart';

import 'launch_theme.dart';

class NativeAppIcon extends ChangeNotifier {
  NativeAppIcon({
    FlutterDynamicIconPlusPlatform? api,
    this.platformOverride,
    NativeLaunchTheme? launchTheme,
  }) : api = api ?? FlutterDynamicIconPlusPlatform.instance,
       launchTheme = launchTheme ?? NativeLaunchTheme.instance;

  static final instance = NativeAppIcon();
  final FlutterDynamicIconPlusPlatform api;
  final TargetPlatform? platformOverride;
  final NativeLaunchTheme launchTheme;
  TargetPlatform get platform => platformOverride ?? defaultTargetPlatform;
  bool get mobile =>
      !kIsWeb &&
      (platform == TargetPlatform.android || platform == TargetPlatform.iOS);
  bool supported = false, busy = false, loaded = false;
  RaftAppIconPalette selected = RaftAppIconPalette.yellow;
  // ignore: raft_lints/avoid_imperative_notice_state -- Clears on the next successful refresh or when a selection starts.
  String? error;
  int _rev = 0;

  String? _name(RaftAppIconPalette c) {
    final s = '${c.name[0].toUpperCase()}${c.name.substring(1)}';
    return platform == TargetPlatform.android
        ? 'app.raft.raft_flutter.Icon$s'
        : c == RaftAppIconPalette.yellow
        ? null
        : 'AppIcon$s';
  }

  Future<(bool, RaftAppIconPalette)> _read() async {
    if (!await api.supportsAlternateIcons) {
      return (false, RaftAppIconPalette.yellow);
    }
    final n = await api.alternateIconName;
    final c = RaftAppIconPalette.values.where((p) => _name(p) == n).firstOrNull;
    if (c == null) throw const FormatException('Unknown native icon');
    return (true, c);
  }

  void _adopt((bool, RaftAppIconPalette) v) {
    supported = v.$1;
    selected = v.$2;
    loaded = true;
  }

  Future<void> refresh() async {
    if (!mobile || busy) return;
    final r = ++_rev;
    try {
      final v = await _read();
      if (r != _rev) return;
      _adopt(v);
      error = null;
    } catch (_) {
      if (r != _rev) return;
      loaded = true;
      error = 'The icon setting could not be read. Try again.';
    }
    notifyListeners();
  }

  Future<void> select(RaftAppIconPalette choice) async {
    if (!mobile || !supported || busy || selected == choice) return;
    ++_rev;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await api.setAlternateIconName(iconName: _name(choice), isSilent: false);
      _adopt(await _read());
      if (selected != choice) {
        throw const FormatException('Icon readback mismatch');
      }
      await launchTheme.refresh();
    } catch (_) {
      try {
        _adopt(await _read());
      } catch (_) {}
      error = 'The icon could not be changed. Try again.';
    } finally {
      busy = false;
      notifyListeners();
    }
  }
}
