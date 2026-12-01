import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
// ignore: implementation_imports
import 'package:flutter_local_notifications_linux/src/model/hint.dart';
import 'package:path/path.dart' as p;

const linuxApplicationIdSuffix = String.fromEnvironment(
  'RAFT_LINUX_APPLICATION_ID_SUFFIX',
);

const linuxIsolatedBuild = linuxApplicationIdSuffix != '';

const linuxApplicationId = 'app.raft.raft_flutter$linuxApplicationIdSuffix';

const linuxAppImageDesktopId = '$linuxApplicationId-appimage';

const linuxIconRelative = 'icons/hicolor/256x256/apps/$linuxApplicationId.png';

bool runningFromAppImage(Map<String, String> environment) =>
    (environment['APPIMAGE'] ?? '').isNotEmpty;

String? linuxDataHome(Map<String, String> environment) {
  final configured = environment['XDG_DATA_HOME'] ?? '';
  if (configured.isNotEmpty && p.isAbsolute(configured)) return configured;
  final home = environment['HOME'] ?? '';
  return home.isEmpty || !p.isAbsolute(home)
      ? null
      : p.join(home, '.local', 'share');
}

String? linuxAppIconPath({
  Map<String, String>? environment,
  String? executable,
  bool Function(String path)? exists,
}) {
  final env = environment ?? Platform.environment;
  final present = exists ?? (path) => File(path).existsSync();
  if (runningFromAppImage(env)) {
    final data = linuxDataHome(env);
    if (data != null) {
      final installed = p.join(data, linuxIconRelative);
      if (present(installed)) return installed;
    }
  }
  return bundledLinuxIconPath(executable: executable, exists: exists);
}

String? bundledLinuxIconPath({
  String? executable,
  bool Function(String path)? exists,
}) {
  final bundled = p.join(
    p.dirname(executable ?? Platform.resolvedExecutable),
    'data',
    linuxIconRelative,
  );
  return (exists ?? (path) => File(path).existsSync())(bundled)
      ? bundled
      : null;
}

String linuxDesktopEntryId({
  Map<String, String>? environment,
  bool Function(String path)? exists,
}) {
  final env = environment ?? Platform.environment;
  if (!runningFromAppImage(env)) return linuxApplicationId;
  final data = linuxDataHome(env);
  final present = exists ?? (path) => File(path).existsSync();
  return data != null &&
          present(
            p.join(data, 'applications', '$linuxAppImageDesktopId.desktop'),
          )
      ? linuxAppImageDesktopId
      : linuxApplicationId;
}

LinuxNotificationDetails linuxMessageNotificationDetails({
  String? iconPath,
  String? desktopEntry,
}) => LinuxNotificationDetails(
  icon: iconPath == null ? null : FilePathLinuxIcon(iconPath),
  category: LinuxNotificationCategory.imReceived,
  urgency: LinuxNotificationUrgency.normal,
  customHints: [
    if (desktopEntry != null)
      LinuxNotificationCustomHint<String>(
        name: 'desktop-entry',
        value: LinuxHintStringValue(desktopEntry),
      ),
  ],
);
