import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class PublicPanelBounds {
  static const sidebarMin = 180.0, sidebarMax = 320.0, sidebarDefault = 240.0;
  static const threadMin = 360.0, threadDefault = 400.0;

  static double threadMax(double viewportWidth) =>
      math.max(400, (viewportWidth * .6).floorToDouble());
}

class PublicPanelWidths extends ChangeNotifier {
  PublicPanelWidths({double viewport = 1280})
    : _threadMax = PublicPanelBounds.threadMax(viewport);

  static const channelSidebarKey = 'slock:publicServer:channelSidebarWidth';
  static const settingsSidebarKey = 'slock:publicServer:settingsSidebarWidth';
  static const threadKey = 'slock:publicServer:threadPanelWidth';

  double channelSidebar = PublicPanelBounds.sidebarDefault;
  double settingsSidebar = PublicPanelBounds.sidebarDefault;
  double thread = PublicPanelBounds.threadDefault;
  double _threadMax;
  bool _disposed = false;

  double get threadMax => _threadMax;

  Future<void> load() async {
    final List<double?> values;
    try {
      final prefs = await SharedPreferences.getInstance();
      values = [
        prefs.getDouble(channelSidebarKey),
        prefs.getDouble(settingsSidebarKey),
        prefs.getDouble(threadKey),
      ];
    } catch (_) {
      return;
    }
    if (_disposed) return;
    bool within(double? v, double min, double max) =>
        v != null && v >= min && v <= max;
    const min = PublicPanelBounds.sidebarMin,
        max = PublicPanelBounds.sidebarMax;
    if (within(values[0], min, max)) channelSidebar = values[0]!;
    if (within(values[1], min, max)) settingsSidebar = values[1]!;
    if (within(values[2], PublicPanelBounds.threadMin, _threadMax)) {
      thread = values[2]!;
    }
    notifyListeners();
  }

  void beginThreadResize(double viewportWidth) {
    _threadMax = PublicPanelBounds.threadMax(viewportWidth);
    thread = thread.clamp(PublicPanelBounds.threadMin, _threadMax);
  }

  void setChannelSidebar(double value) => _set(
    value,
    PublicPanelBounds.sidebarMin,
    PublicPanelBounds.sidebarMax,
    channelSidebar,
    (v) => channelSidebar = v,
  );

  void setSettingsSidebar(double value) => _set(
    value,
    PublicPanelBounds.sidebarMin,
    PublicPanelBounds.sidebarMax,
    settingsSidebar,
    (v) => settingsSidebar = v,
  );

  void setThread(double value) => _set(
    value,
    PublicPanelBounds.threadMin,
    _threadMax,
    thread,
    (v) => thread = v,
  );

  void _set(
    double value,
    double min,
    double max,
    double current,
    void Function(double) assign,
  ) {
    final next = value.clamp(min, max);
    if (next == current) return;
    assign(next);
    notifyListeners();
  }

  Future<void> persist(String key) async {
    final value = switch (key) {
      channelSidebarKey => channelSidebar,
      settingsSidebarKey => settingsSidebar,
      _ => thread,
    };
    try {
      await (await SharedPreferences.getInstance()).setDouble(key, value);
    } catch (_) {}
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
