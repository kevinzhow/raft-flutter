import 'package:flutter/foundation.dart';
import 'package:raft_ui/raft_ui.dart' show RaftRailSide;
import 'package:shared_preferences/shared_preferences.dart';

import 'device_preferences.dart';

class RailSideStore extends ChangeNotifier {
  RailSideStore() : side = parse(_stored());

  static const preferenceKey = 'raft.railSide';

  static RaftRailSide parse(String? raw) =>
      raw == 'end' ? RaftRailSide.end : RaftRailSide.start;

  static String? _stored() {
    try {
      return DevicePreferences.current?.getString(preferenceKey);
    } catch (_) {
      return null;
    }
  }

  RaftRailSide side;

  void update(RaftRailSide next) {
    if (next == side) return;
    side = next;
    notifyListeners();
    final loaded = DevicePreferences.current;
    Future<void> write(SharedPreferences p) async {
      try {
        next == RaftRailSide.start
            ? await p.remove(preferenceKey)
            : await p.setString(preferenceKey, next.name);
      } catch (_) {}
    }

    if (loaded != null) {
      write(loaded);
    } else {
      SharedPreferences.getInstance().then(write, onError: (_) {});
    }
  }
}

bool railSideFollowsChoice() =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;
