import 'dart:convert';

import 'device_preferences.dart';

class CreateAgentLastConfig {
  const CreateAgentLastConfig({required this.machineId, required this.runtime});
  final String machineId, runtime;

  static const keyPrefix = 'raft:create-agent:last-config:v1:';
  static const _maxValueLength = 512;

  static String storageKey(String serverId) =>
      '$keyPrefix${Uri.encodeComponent(serverId)}';

  static bool _valid(Object? value) =>
      value is String && value.length <= _maxValueLength && value.isNotEmpty;

  static CreateAgentLastConfig? parse(Object? value) {
    if (value is! Map) return null;
    final machineId = value['machineId'], runtime = value['runtime'];
    if (!_valid(machineId) || !_valid(runtime)) return null;
    return CreateAgentLastConfig(
      machineId: machineId as String,
      runtime: runtime as String,
    );
  }

  Map<String, Object> toJson() => {'machineId': machineId, 'runtime': runtime};

  static CreateAgentLastConfig? read(String? serverId) {
    if (serverId == null || serverId.isEmpty) return null;
    try {
      final raw = DevicePreferences.current?.getString(storageKey(serverId));
      return raw == null ? null : parse(jsonDecode(raw));
    } catch (_) {
      return null;
    }
  }

  void write(String? serverId) {
    if (serverId == null || serverId.isEmpty) return;
    if (parse(toJson()) == null) return;
    try {
      DevicePreferences.current?.setString(
        storageKey(serverId),
        jsonEncode(toJson()),
      );
    } catch (_) {}
  }
}
