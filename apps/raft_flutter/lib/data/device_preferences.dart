import 'dart:convert';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:raft_ui/raft_ui.dart' show RaftAppearance;
import 'package:shared_preferences/shared_preferences.dart';

class DevicePreferences {
  DevicePreferences._();
  static SharedPreferences? _current;

  static SharedPreferences? get current => _current;

  static Future<SharedPreferences?> load() async {
    try {
      return _current = await SharedPreferences.getInstance();
    } catch (_) {
      return _current;
    }
  }

  static void adopt(SharedPreferences preferences) => _current = preferences;

  static void reset() => _current = null;
}

class FeatureFlagMemory {
  FeatureFlagMemory._();
  static String _key(Iterable<Object?> scope) =>
      'raft:feature-flags:${jsonEncode(scope.toList())}';

  static bool? read(Iterable<Object?> scope, String flag) {
    final raw = DevicePreferences.current?.getString(_key(scope));
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw);
      final flagValue = value is Map ? value[flag] : null;
      return flagValue is bool ? flagValue : null;
    } catch (_) {
      return null;
    }
  }

  static void write(Iterable<Object?> scope, Map<String, bool> flags) {
    final preferences = DevicePreferences.current;
    if (preferences == null) return;
    final key = _key(scope);
    var merged = <String, bool>{};
    try {
      final old = preferences.getString(key);
      final value = old == null ? null : jsonDecode(old);
      if (value is Map) {
        merged = {
          for (final e in value.entries)
            if (e.key is String && e.value is bool) e.key as String: e.value,
        };
      }
    } catch (_) {}
    merged.addAll(flags);
    preferences.setString(key, jsonEncode(merged));
  }
}

const retiredAppearanceThemeKey = 'raft.light';

ThemeMode? storedThemeMode(String? value) => switch (value) {
  'light' || 'brutal' || 'elegantLight' => ThemeMode.light,
  'dark' || 'elegantDark' => ThemeMode.dark,
  'system' => ThemeMode.system,
  _ => null,
};

RaftAppearance storedAppearance([SharedPreferences? preferences]) {
  final p = preferences ?? DevicePreferences.current;
  String? read(String key) {
    try {
      return p?.getString(key);
    } catch (_) {
      return null;
    }
  }

  const defaults = RaftAppearance();
  return RaftAppearance(
    mode: storedThemeMode(read('raft.mode')) ?? defaults.mode,
  );
}

const appearanceThemeKey = 'raft.theme';

Future<void> saveAppearance(
  SharedPreferences preferences,
  RaftAppearance appearance,
) async {
  await preferences.setString('raft.mode', appearance.mode.name);
  await preferences.remove(appearanceThemeKey);
  await preferences.remove(retiredAppearanceThemeKey);
}

Future<void> retireStoredAppearanceTheme(SharedPreferences preferences) async {
  try {
    if (preferences.containsKey(retiredAppearanceThemeKey)) {
      await preferences.remove(retiredAppearanceThemeKey);
    }
  } catch (_) {}
}
