import 'package:flutter/foundation.dart';

import '../features/agent_runtime_catalog.dart' show runtimeInfos;

@immutable
class ServerRuntimeCatalogEntry {
  const ServerRuntimeCatalogEntry({
    required this.id,
    required this.deprecated,
    required this.experimental,
    required this.oarOnly,
  });
  final String id;
  final bool? deprecated;
  final bool experimental, oarOnly;
}

@immutable
class ServerRuntimeCatalog {
  const ServerRuntimeCatalog(this.runtimes);
  final List<ServerRuntimeCatalogEntry> runtimes;

  static ServerRuntimeCatalog? parse(Object? body) {
    final rows = body is Map ? body['runtimes'] : null;
    if (rows is! List) return null;
    return ServerRuntimeCatalog([
      for (final row in rows.whereType<Map>())
        if (row['id'] is String)
          ServerRuntimeCatalogEntry(
            id: row['id'] as String,
            deprecated: row['deprecated'] is bool
                ? row['deprecated'] as bool
                : null,
            experimental: row['experimental'] == true,
            oarOnly: row['oarOnly'] == true,
          ),
    ]);
  }
}

bool isRuntimeDeprecatedOnServer(
  String runtimeId,
  ServerRuntimeCatalog? catalog,
) {
  final entry = catalog?.runtimes
      .where((runtime) => runtime.id == runtimeId)
      .firstOrNull;
  if (entry?.deprecated case final deprecated?) return deprecated;
  return runtimeInfos.where((r) => r.id == runtimeId).firstOrNull?.deprecated ??
      false;
}
