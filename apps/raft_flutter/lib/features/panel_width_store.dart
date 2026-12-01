import '../data/device_preferences.dart';

class PanelWidthStore {
  const PanelWidthStore(this.key, this.min, this.max, this.fallback);
  final String key;
  final double min, max, fallback;

  double get value {
    final stored = DevicePreferences.current?.get(key);
    final width = stored is num ? stored.toDouble() : null;
    return width != null && width >= min && width <= max ? width : fallback;
  }

  void save(double width) {
    if (width < min || width > max) return;
    DevicePreferences.current?.setDouble(key, width);
  }
}

const profilePanelWidth = PanelWidthStore(
  'raft.layout.profileWidth',
  300,
  8192,
  380,
);

const workspaceTreeWidth = PanelWidthStore(
  'raft.layout.workspaceTreeWidth',
  160,
  600,
  256,
);
