import 'package:raft_ui/raft_ui.dart' show RaftLayoutMetrics;
import 'package:shared_preferences/shared_preferences.dart';

import 'device_preferences.dart';

abstract final class TaskViewModePreference {
  static const preferenceKey = 'raft.tasks.viewMode';

  static String? parse(Object? raw) =>
      raw == 'board' || raw == 'list' ? raw as String : null;

  static String? read() {
    try {
      return parse(DevicePreferences.current?.getString(preferenceKey));
    } catch (_) {
      return null;
    }
  }

  static String initial(double width) =>
      read() ??
      (width >= RaftLayoutMetrics.desktopBreakpoint ? 'board' : 'list');

  static void write(String mode) {
    if (parse(mode) == null) return;
    final loaded = DevicePreferences.current;
    Future<void> store(SharedPreferences p) async {
      try {
        await p.setString(preferenceKey, mode);
      } catch (_) {}
    }

    if (loaded != null) {
      store(loaded);
    } else {
      SharedPreferences.getInstance().then(store, onError: (_) {});
    }
  }
}

String initialTaskView(double width) => TaskViewModePreference.initial(width);

void rememberTaskView(String mode) => TaskViewModePreference.write(mode);
