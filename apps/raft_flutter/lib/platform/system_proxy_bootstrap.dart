import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:raft_client/system_proxy.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'proxy_settings_store.dart';
import 'system_proxy_channel.dart';

Future<void> startSystemProxy({
  SharedPreferences? preferences,
  Iterable<String> origins = const [],
  SystemProxy? proxy,
  SystemProxyResolver? resolver,
}) async {
  final service = proxy ?? SystemProxy.instance;
  service.useResolver(resolver ?? platformProxyResolver());
  service.installGlobally();
  try {
    service.configure(
      await ProxySettingsStore(preferences: preferences)
          .load()
          .timeout(const Duration(seconds: 3)),
    );
  } catch (_) {}
  await service.warm([
    for (final origin in origins)
      if (Uri.tryParse(origin) case final uri? when uri.host.isNotEmpty) uri,
  ]);
}

SystemProxyResolver platformProxyResolver() {
  if (kIsWeb) return const NoSystemProxyResolver();
  if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
    return ChannelProxyResolver();
  }
  if (Platform.isWindows) return WindowsProxyResolver();
  if (Platform.isLinux) return LinuxProxyResolver();
  return const NoSystemProxyResolver();
}
